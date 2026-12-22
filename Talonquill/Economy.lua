-- Per-character ledger. All money values are copper, including unit quotes.
local _, ns = ...
local ledger, started
local quotes, requested, refreshQueued = {}, {}, false
local function public(v)
    return not (issecretvalue and issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
end

local function amount(v)
    return public(v) and type(v) == "number" and v >= 0 and v < 9007199254740992 and v == math.floor(v)
end

local function nonnegative(v)
    return amount(v) and v or 0
end

local function epoch()
    return GetServerTime and GetServerTime() or (time and time() or 0)
end

local function newBook()
    return { start = epoch(), elapsed = 0, step = 60, sources = {} }
end

local function validBook(b)
    return type(b) == "table" and type(b.sources) == "table" and amount(b.elapsed)
        and amount(b.step) and b.step >= 60 and amount(b.start)
end

local function cleanCounts(t)
    if type(t) ~= "table" then return {} end
    for key,v in pairs(t) do
        if type(key) ~= "string" or not amount(v) then t[key] = nil end
    end
    return t
end

-- Sanitize once per login, keeping intact sources even if another was damaged.
local function cleanBook(book)
    if not validBook(book) then return end
    for id, source in pairs(book.sources) do
        if type(id) ~= "string" or type(source) ~= "table" or not ns.SafeEnemyName(source.name)
            or type(source.preset) ~= "string" or source.preset:find("[%c|]") then
            book.sources[id] = nil
        else
            source.totals = cleanCounts(source.totals)
            if type(source.bins) ~= "table" then source.bins = {} end
            for index, counts in pairs(source.bins) do
                if not amount(index) or index < 1 or index > 24 then source.bins[index] = nil
                else source.bins[index] = cleanCounts(counts) end
            end
        end
    end
    return book
end

local function invalidate()
    if ns.ReportChanged then ns.ReportChanged() end
end

function ns.RefreshPrices()
    quotes, requested = {}, {}
    invalidate()
end

local function settle()
    if not ledger then return end
    local now = GetTime()
    local delta = math.max(0, math.floor(now - started))
    ledger.current.elapsed = ledger.current.elapsed + delta
    ledger.all.elapsed = ledger.all.elapsed + delta
    started = started + delta
end

-- PLAYER_ENTERING_WORLD supplies the two flags on clients that support them.
-- One open session survives /reload. A fresh login archives it exactly once.
local function begin(initial, reload)
    if ledger or not ns.db then return end
    local db = ns.db.loot
    if type(db) ~= "table" or db.schema ~= 1 then
        db = {schema = 1, all = newBook(), history = {}, sessions = 0, items = {}}
        ns.db.loot = db
    end
    if type(db.items) ~= "table" then db.items = {} end
    if type(db.history) ~= "table" then db.history = {} end
    for key, item in pairs(db.items) do
        if type(key) ~= "string" or type(item) ~= "table" or not amount(item.id) then db.items[key] = nil end
    end
    local history = {}
    for i=1,12 do
        local book = cleanBook(db.history[i])
        if book then history[#history+1] = book end
    end
    db.history = history
    db.all = cleanBook(db.all) or newBook()
    db.current = cleanBook(db.current)
    if not validBook(db.current) or (initial and not reload) then
        if validBook(db.current) and next(db.current.sources) then
            table.insert(db.history, 1, db.current)
            while #db.history > 12 do table.remove(db.history) end
        end
        db.sessions = nonnegative(db.sessions) + 1
        db.current = newBook()
    end
    ledger, started = db, GetTime()
    invalidate()
end

local function add(t, key, quantity)
    t[key] = nonnegative(t[key]) + quantity
end

-- Collapse older minute bins in pairs. The timeline stays bounded while the
-- individual source, copper and item totals stay exact at any age.
local function compress(book)
    while book.elapsed >= book.step * 24 do
        for _, source in pairs(book.sources) do
            local bins = {}
            for i, counts in pairs(source.bins) do
                local index = math.ceil(i/2)
                bins[index] = bins[index] or {}
                for id, v in pairs(counts) do add(bins[index], id, v) end
            end
            source.bins = bins
        end
        book.step = book.step * 2
    end
end

local function accumulate(book, preset, enemy, key, qty, coins)
    compress(book)
    local id = preset .. "\031" .. enemy
    local source = book.sources[id]
    if not source then
        source = {name = enemy, preset = preset, bins = {}, totals = {}}
        book.sources[id] = source
    end
    local index = math.floor(book.elapsed / book.step) + 1
    source.bins[index] = source.bins[index] or {}
    local value = key == "coin" and coins or qty
    add(source.bins[index], key, value)
    add(source.totals, key, value)
end

-- The suffix affects the price of random-enchant gear. The per-drop unique
-- identifier and the looter's level do not identify a new item type.
local function itemKey(id, link)
    local suffix = link and link:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)")
    return (suffix and tonumber(suffix) ~= 0) and (id .. ":" .. suffix) or tostring(id)
end

function ns.RecordLoot(enemy, id, link, qty, coins, guid, preset)
    if not ledger then begin(false, true) end
    if not ledger or not ns.SafeEnemyName(enemy) then return false end
    preset = preset or ns.activePreset
    if not public(preset) or type(preset) ~= "string" or preset:find("[%c|]") or #preset > 48 then return false end
    local key = "coin"
    if id ~= nil then
        if not amount(id) or id == 0 or not amount(qty) or qty < 1 then return false end
        if not public(link) or type(link) ~= "string" or #link > 1024
            or tonumber(link:match("item:(%d+)")) ~= id then link = nil end
        key = itemKey(id, link)
        local entry = ledger.items[key]
        if not entry or (link and not entry.link) then
            ledger.items[key] = {id = id, link = link}
            quotes[key] = nil
        end
    elseif not amount(coins) or coins < 1 then return false end
    settle()
    accumulate(ledger.current, preset, enemy, key, qty, coins)
    accumulate(ledger.all, preset, enemy, key, qty, coins)
    invalidate()
    return true
end

local function market()
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and (type(api.GetAuctionPriceByItemLink) == "function"
        or type(api.GetAuctionPriceByItemID) == "function") then return api end
end

-- Both Auctionator search updates and completed scans use this public hook.
-- Batch bursts, and let the report fetch quotes only while it is visible.
local subscribed, scanQueued
local function subscribe()
    local api = market()
    if not api or api == subscribed or type(api.RegisterForDBUpdate) ~= "function" then return end
    local registered = pcall(api.RegisterForDBUpdate, "Talonquill", function()
        if scanQueued then return end
        scanQueued = true
        C_Timer.After(0.5, function()
            scanQueued = false
            ns.RefreshPrices()
        end)
    end)
    if registered then subscribed = api end
end

local function price(f, arg)
    if type(f) ~= "function" or not arg then return end
    local ok, v = pcall(f, "Talonquill", arg)
    if ok and amount(v) and v > 0 then return v end
end

local function resolve(key, api)
    local saved = ledger.items[key]
    if type(saved) ~= "table" or not amount(saved.id) then return end
    local cached = quotes[key]
    if cached and cached.api == api then return cached end
    local id, link = saved.id, saved.link
    if type(link) ~= "string" or #link > 1024 or tonumber(link:match("item:(%d+)")) ~= id then link = nil end
    local name, icon, quality, vendor, bind
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    if get then
        local ok, n, _, q, _, _, _, _, _, _, texture, sell, _, _, binding = pcall(get, link or id)
        if ok then
            if public(n) and type(n) == "string" then name = n end
            if amount(q) then quality = q end
            if public(texture) and (type(texture) == "string" or type(texture) == "number") then icon = texture end
            if amount(sell) then vendor = sell end
            if amount(binding) then bind = binding end
        end
    end
    if not name and not requested[id] then
        requested[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    local ah
    local restricted = bind and bind ~= 0 and bind ~= 2 and bind ~= 3
    if api and not restricted then
        ah = price(api.GetAuctionPriceByItemLink, link)
        if not ah and not key:find(":", 1, true) then ah = price(api.GetAuctionPriceByItemID, id) end
    end
    name = name or (link and link:match("%[([^]|]+)%]")) or ("Item #" .. id)
    local result = { api=api, id=id, name=name, link=link, icon=icon, quality=quality, restricted=restricted,
        ah=ah, vendor=vendor, best=math.max(ah or 0, vendor or 0) }
    quotes[key] = result
    return result
end

function ns.HistoryCount()
    return ledger and #ledger.history or 0
end

local function selectBook(scope)
    if scope == "all" then return ledger.all end
    if type(scope) == "number" and validBook(ledger.history[scope]) then return ledger.history[scope] end
    return ledger.current
end

function ns.Elapsed(scope)
    if not ledger then return 0 end
    local book = selectBook(scope)
    local active = book == ledger.current or book == ledger.all
    return book.elapsed + (active and math.max(0, math.floor(GetTime()-started)) or 0)
end

local function ranked(a,b)
    if a.value == b.value then return a.key < b.key end
    return a.value > b.value
end

function ns.LootReport(scope, filter)
    if not ledger then return end
    settle()
    local book = selectBook(scope)
    compress(book)
    local api, byKey = market(), {}
    local data = {start=book.start, elapsed=book.elapsed, sessions=ledger.sessions, auctionator=api ~= nil,
        cash=0, quantity=0, ah=0, vendor=0, estimated=0, ahKnown=0, vendorKnown=0, missing=0,
        rows={}, sources={}, curve={}, step=book.step}
    if filter and not book.sources[filter] then filter = nil end
    data.filter = filter
    local points = math.max(1, math.min(24, math.floor(book.elapsed/book.step)+1))
    for i=1,points do data.curve[i] = {cash=0, estimated=0, quantity=0} end
    for sourceKey, source in pairs(book.sources) do
        if type(source) == "table" and type(source.totals) == "table" and type(source.bins) == "table" then
            local include = not filter or sourceKey == filter
            local entry = {key=sourceKey, name=source.name, preset=source.preset, quantity=0,
                cash=nonnegative(source.totals.coin), value=nonnegative(source.totals.coin)}
            data.sources[#data.sources+1] = entry
            if include then data.cash = data.cash + entry.cash end
            for key, count in pairs(source.totals) do
                local quote = key ~= "coin" and resolve(key,api)
                if quote and amount(count) then
                    entry.value = entry.value + quote.best * count
                    entry.quantity = entry.quantity + count
                    if include then
                        local row = byKey[key]
                        if not row then
                            row = {key=key, item=quote, quantity=0, sources={}}
                            data.rows[#data.rows+1] = row
                            byKey[key] = row
                        end
                        row.sources[#row.sources+1] = {name=source.name, preset=source.preset, quantity=count}
                        row.quantity = row.quantity + count
                    end
                end
            end
            if include then
                for index, counts in pairs(source.bins) do
                    local point = data.curve[index]
                    if point then
                        for key, n in pairs(counts) do
                            if key == "coin" then
                                point.cash = point.cash + n
                                point.estimated = point.estimated + n
                            elseif byKey[key] then
                                point.estimated = point.estimated + n*byKey[key].item.best
                                point.quantity = point.quantity + n
                            end
                        end
                    end
                end
            end
        end
    end
    data.estimated = data.cash
    for _, row in ipairs(data.rows) do
        local quote, n = row.item, row.quantity
        row.value = quote.best * n
        data.quantity = data.quantity + n
        data.estimated = data.estimated + row.value
        if quote.ah then
            row.ah = quote.ah * n
            data.ah = data.ah + row.ah
            data.ahKnown = data.ahKnown + n
        end
        if quote.vendor then
            row.vendor = quote.vendor * n
            data.vendor = data.vendor + row.vendor
            data.vendorKnown = data.vendorKnown + n
        end
        if not quote.ah and not quote.vendor then data.missing = data.missing + n end
    end
    table.sort(data.sources, ranked)
    table.sort(data.rows, ranked)
    return data
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "AUCTION_HOUSE_CLOSED",
    "GET_ITEM_INFO_RECEIVED", "ADDON_LOADED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, arg, second)
    if event == "PLAYER_ENTERING_WORLD" then
        begin(arg == true or arg == nil, second == true)
        subscribe()
    elseif event == "PLAYER_LOGOUT" then
        settle()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if not amount(arg) or not requested[arg] or not second or refreshQueued then return end
        refreshQueued = true
        C_Timer.After(0.3, function()
            refreshQueued = false
            ns.RefreshPrices()
        end)
    elseif event == "AUCTION_HOUSE_CLOSED" or (event == "ADDON_LOADED" and arg == "Auctionator") then
        subscribe()
        ns.RefreshPrices()
    end
end)
