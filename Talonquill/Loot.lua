local _, ns = ...

-- A slot describes provenance, never ownership. Only a matching personal
-- receipt can turn an offered item or money slot into a ledger entry.
local known, window = {}, nil
local events = CreateFrame("Frame")
local GRACE = 1.5
local SLOT_ITEM = Enum and Enum.LootSlotType and Enum.LootSlotType.Item or LOOT_SLOT_ITEM or 1
local SLOT_MONEY = Enum and Enum.LootSlotType and Enum.LootSlotType.Money or LOOT_SLOT_MONEY or 2

local function public(v)
    return not (issecretvalue and issecretvalue(v)) and (not canaccessvalue or canaccessvalue(v))
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, v = pcall(fn, ...)
    if ok and public(v) then return v end
end

local function count(v)
    return public(v) and type(v) == "number" and v > 0 and v < 1e12 and v == math.floor(v)
end

local function creature(guid)
    return public(guid) and type(guid) == "string"
        and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
end

-- An NPC type has the same ID on the living unit and its corpse. Remember
-- the name locally until zoning so unselected corpses in an area loot work too.
function ns.RememberMob(guid, name, slot)
    local id = creature(guid)
    if not id or not public(name) or not slot then return end
    if known[id] == name then return end
    if ns.SafeEnemyName(name) and ns.MatchSlot(name) == slot then known[id] = name end
end

local function rememberCorpse(unit)
    if read(UnitIsDeadOrGhost, unit) ~= true then return end
    local guid = ns.Guid(unit)
    local name = ns.SafeEnemyName(read(UnitName, unit))
    if name and guid == ns.Guid(unit) then ns.RememberMob(guid, name, ns.MatchSlot(name)) end
end

local function pack(...) return { n = select("#", ...), ... } end

local function sources(slot)
    if type(GetLootSourceInfo) ~= "function" then return end
    local data = pack(pcall(GetLootSourceInfo, slot))
    if not data[1] or data.n < 3 or data.n % 2 == 0 then return end
    local list, total = {}, 0
    for j = 2, data.n, 2 do
        local guid, qty = data[j], data[j+1]
        if not public(guid) or not public(qty) or type(guid) ~= "string" then return end
        local id = creature(guid)
        local name = known[id]
        if id and not name and type(UnitNameFromGUID) == "function" then
            name = ns.SafeEnemyName(read(UnitNameFromGUID, guid))
            if name then ns.RememberMob(guid, name, ns.MatchSlot(name)) end
        end
        local watched = name and ns.MatchSlot(name)
        list[#list+1] = { guid = guid, name = watched and name, quantity = qty }
        if total and count(qty) then total = total + qty else total = nil end
    end
    return list, total
end

local function itemID(link)
    if type(link) ~= "string" or #link > 1024 then return end
    return tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)"))
end

-- The player level and unique ID in a link may change upon pickup. A
-- different random enchant, however, belongs to a different ledger row.
local function suffix(link)
    return tonumber((link:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"))) or 0
end

local function captureSlot(index)
    local kind = read(GetLootSlotType, index)
    if kind ~= SLOT_ITEM and kind ~= SLOT_MONEY then return end
    local parts, sum = sources(index)
    if not parts then return end
    local slot = { parts = parts, sum = sum, preset = ns.activePreset }
    if kind == SLOT_ITEM then
        slot.link = read(GetLootSlotLink, index)
        slot.id = itemID(slot.link)
        if not slot.id then return end
        slot.suffix = suffix(slot.link)
        local ok, _, _, n = pcall(GetLootSlotInfo, index)
        if not ok or not count(n) or (#parts > 1 and n ~= sum) then return end
        slot.quantity = n
    end
    return slot
end

local function snapshot(changed)
    rememberCorpse("target")
    rememberCorpse("mouseover")
    local size = read(GetNumLootItems)
    if not count(size) or size > 512 then return end
    for i = changed or 1, changed or size do
        local prior = window.slots[i]
        if not prior or not (prior.cleared or prior.paid) then
            local slot = captureSlot(i)
            if slot then
                -- A receipt waiting for a clear must not move to a later
                -- replacement in this slot. READY and OPENED can repeat.
                slot.revision = not changed and prior and prior.revision or window.revision
            end
            if slot or changed then window.slots[i] = slot end
        end
    end
end

-- Convert Blizzard's localized printf templates into anchored patterns.
-- Both numbered placeholders and reversed argument order occur in locales.
local function escape(s)
    return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function template(s)
    if type(s) ~= "string" then return end
    local result, order, start = "^", {}, 1
    for first, pos, kind, last in s:gmatch("()%%(%d*%$?)([ds])()") do
        result = result .. escape(s:sub(start, first - 1)) .. (kind == "d" and "(%d+)" or "(.+)")
        order[#order+1] = tonumber(pos:match("%d+")) or #order+1
        start = last
    end
    if #order == 0 then return end
    result = result .. escape(s:sub(start)) .. "$"
    return function(text)
        local a, b = text:match(result)
        if order[1] == 1 then return a, b end
        return b, a
    end
end

local one = template(LOOT_ITEM_SELF)
local many = template(LOOT_ITEM_SELF_MULTIPLE)
local coinFormats = {}
for _, key in ipairs({"YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT_GUILD", "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT"}) do
    local parse = template(_G[key])
    if parse then coinFormats[#coinFormats+1] = parse end
end

local denominations = {}
for i, metal in ipairs({"GOLD", "SILVER", "COPPER"}) do
    local literal = _G[metal.."_AMOUNT"]
    local name = metal:sub(1,1) .. metal:sub(2):lower()
    local pattern
    if type(literal) == "string" then
        local first, last = literal:find("%%%d*%$?[ds]")
        if first then
            pattern = escape(literal:sub(1, first-1)) .. "(%d+)" .. escape(literal:sub(last+1))
        end
    end
    denominations[i] = {
        value = ({10000, 100, 1})[i],
        pattern = pattern or "(%d+)%s*" .. name,
        icon = "(%d+)%s*|T[^|]-" .. name .. "Icon[^|]-|t",
        atlas = "(%d+)%s*|A:coin%-" .. name:lower() .. "[^|]-|a",
    }
end

local function copper(text)
    for _, parse in ipairs(coinFormats) do
        local money = parse(text)
        if money then
            money = money:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            money = money:gsub("(%d)[,. ](%d%d%d)", "%1%2")
            local total = 0
            for _, unit in ipairs(denominations) do
                local amount = money:match(unit.pattern) or money:match(unit.icon) or money:match(unit.atlas)
                total = total + (tonumber(amount) or 0) * unit.value
            end
            if count(total) then return total end
        end
    end
end

local function payout(slot, receipt)
    slot.paid = true
    -- Mixed-source items are apportioned from the game's exact counts.
    -- Money quantity is often zero. Where a split isn't available we can
    -- still post the personal receipt once if every source is the same mob type.
    if not slot.id and #slot.parts > 1 and slot.sum ~= receipt.coins then
        local name = slot.parts[1].name
        if not name then return end
        for _, part in ipairs(slot.parts) do
            if part.name ~= name then return end
        end
        ns.RecordLoot(name, nil, nil, 0, receipt.coins, nil, slot.preset)
        return
    end
    for _, part in ipairs(slot.parts) do
        if part.name then
            local amount = #slot.parts == 1 and (receipt.quantity or receipt.coins) or part.quantity
            ns.RecordLoot(part.name, slot.id, slot.link, slot.id and amount or 0,
                slot.id and 0 or amount, part.guid, slot.preset)
        end
    end
end

local function matches(slot, receipt)
    return not slot.paid and slot.revision <= receipt.revision
        and (not slot.cleared or receipt.time <= slot.cleared + GRACE)
        and slot.id == receipt.id and slot.suffix == receipt.suffix
        and slot.quantity == receipt.quantity
end

local function settle()
    local now = GetTime()
    for i = #window.receipts, 1, -1 do
        local receipt = window.receipts[i]
        local only, cleared, candidates, taken = nil, nil, 0, 0
        for _, slot in pairs(window.slots) do
            if matches(slot, receipt) then
                candidates, only = candidates + 1, slot
                if slot.cleared then taken, cleared = taken + 1, slot end
            end
        end
        -- A personal receipt can precede LOOT_SLOT_CLEARED. In a group,
        -- shared coins from a different corpse may arrive while our window
        -- is open. Require the matching slot to clear in that case too.
        local match = taken == 1 and cleared or candidates == 1 and window.soloAuto and only
        -- Multiple identical stacks may clear together. Wait until each has
        -- a receipt before crediting any of them. Never guess which one paid.
        if taken > 1 and receipt.id then
            local confirmed = 0
            for _, other in ipairs(window.receipts) do
                if now <= other.time + GRACE and matches(cleared, other) then confirmed = confirmed + 1 end
            end
            if confirmed >= taken then match = cleared end
        end
        if now > receipt.time + GRACE or candidates == 0 then
            table.remove(window.receipts, i)
        elseif match then
            table.remove(window.receipts, i)
            payout(match, receipt)
        end
    end
end

local function receive(event, text, lineID, sender)
    if not public(text) or type(text) ~= "string" or #text > 2048 then return end
    if not public(sender) then return end
    if type(sender) == "string" and sender:match("^Player%-") and sender ~= ns.Guid("player") then return end
    if count(lineID) and window.lines[lineID] then return end
    local receipt = { time = GetTime(), revision = window.revision }
    if event == "CHAT_MSG_LOOT" then
        local link, qty
        if many then link, qty = many(text) end
        if not link and one then link, qty = one(text), 1 end
        receipt.id, receipt.quantity = itemID(link), tonumber(qty)
        if not receipt.id or not count(receipt.quantity) then return end
        receipt.suffix = suffix(link)
    else
        receipt.coins = copper(text)
        if not receipt.coins then return end
    end
    if #window.receipts >= 512 then return end
    if count(lineID) then window.lines[lineID] = true end
    window.receipts[#window.receipts+1] = receipt
    settle()
end

for _, event in ipairs({
    "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CHANGED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED",
    "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "PLAYER_LEAVING_WORLD",
}) do events:RegisterEvent(event) end

events:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LEAVING_WORLD" then known, window = {}, nil; return end
    if not ns.db or not ns.RecordLoot then return end
    local now = GetTime()
    if window and now > window.expires then window = nil end
    if event == "LOOT_READY" or event == "LOOT_OPENED" then
        local auto, fromItem = ...
        if event == "LOOT_OPENED" and (not public(fromItem) or fromItem) then window = nil; return end
        if not window or window.closed then
            window = { slots = {}, receipts = {}, lines = {}, expires = now + 180, revision = 0 }
        end
        window.soloAuto = public(auto) and auto == true and read(IsInGroup) == false
        snapshot()
        settle()
    elseif window then
        local first = ...
        if event == "LOOT_CLOSED" and not window.closed then
            -- Keep only cleared slots for late server receipts. A cancelled
            -- window cannot claim a matching drop from the next transaction.
            window.closed, window.expires = true, now + GRACE
            for i, slot in pairs(window.slots) do
                if not slot.cleared then window.slots[i] = nil end
            end
        elseif event == "CHAT_MSG_LOOT" or event == "CHAT_MSG_MONEY" then
            receive(event, first, select(11, ...))
        elseif not window.closed and count(first) and first <= 512 then
            if event == "LOOT_SLOT_CHANGED" then
                window.revision = window.revision + 1
                snapshot(first)
            elseif event == "LOOT_SLOT_CLEARED" then
                local slot = window.slots[first]
                if slot and not slot.cleared then slot.cleared = now end
            end
            settle()
        end
    end
end)
