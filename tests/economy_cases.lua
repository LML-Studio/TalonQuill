-- The fixture starts a fresh Lua client per case. Supply prior character saves
-- as plain data so reload and login exercise the actual initialization events.
local cases = {}
local wolf, miner = "Timber Wolf", "Kobold Miner"
local forest = "Forest patrol"
local function key(preset, name) return preset .. "\031" .. name end

local function item(id, n, name, link)
    assert(ns.RecordLoot(name or wolf, id, link, n, 0))
end

local function coins(n, name)
    assert(ns.RecordLoot(name or wolf, nil, nil, 0, n))
end

local function info(id, sell, bind)
    return "Drop " .. id, "item:" .. id, 2, nil, nil, nil, nil, nil, nil, 987, sell, nil, nil, bind
end

local function prices(vendor, auction, binds)
    C_Item = { GetItemInfo = function(id)
        return info(id, vendor[id], binds and binds[id] or 0)
    end }
    if auction then
        Auctionator = {API = {v1 = {GetAuctionPriceByItemID = function(caller, id)
            if caller == "Talonquill" then return auction[id] end
        end}}}
    end
end

local function savedBook(count, cash, elapsed)
    local name = key(forest, wolf)
    local function amounts() return {["25"] = count, coin = cash} end
    return {
        start = 1700000000, elapsed = elapsed, step = 60,
        sources = { [name] = {name = wolf, preset = forest,
            totals = amounts(), bins = {amounts()} } },
    }
end

local function savedCharacter()
    return {
        active = forest, presets = {[forest] = {wolf, miner}}, sound = false,
        loot = {
            schema = 1, sessions = 2, items = {["25"] = {id = 25}},
            current = savedBook(3, 100, 45), history = {savedBook(2, 20, 120)},
            all = savedBook(5, 120, 165),
        },
    }
end

local function checkCurve(report)
    local cash, value, quantity = 0, 0, 0
    assert(#report.curve <= 24 and #report.curve * report.step > report.elapsed)
    for _, point in ipairs(report.curve) do
        cash, value, quantity = cash + point.cash, value + point.estimated, quantity + point.quantity
    end
    assert(cash == report.cash and value == report.estimated and quantity == report.quantity)
end

function cases.economy_character_initialization()
    assert(not ns.LootReport("all") and ns.Elapsed("session") == 0)
    assert(not ns.RecordLoot(wolf, 25, nil, 1, 0) and TalonquillDB == nil)
    loginPatrol()
    local db = TalonquillDB.loot
    assert(ns.db == TalonquillDB and db.sessions == 1 and ns.HistoryCount() == 0)
    assert(db.current ~= db.all and db.current.sources ~= db.all.sources)
    assert(ns.LootReport("all").quantity == 0 and ns.LootReport("session").cash == 0)
    item(25, 2)
    assert(db.items["25"].id == 25 and db.current.sources[key(forest, wolf)].totals["25"] == 2)
    assert(db.all.sources[key(forest, wolf)].totals["25"] == 2)
end

function cases.economy_stacks_use_best_unit_price_once()
    loginPatrol()
    prices({[25] = 7, [26] = 20}, {[25] = 30, [26] = 10})
    item(25, 3)
    item(25, 2, miner)
    item(26, 2)
    coins(1007)
    local r = ns.LootReport("session")
    assert(r.auctionator and r.quantity == 7 and r.cash == 1007 and #r.rows == 2)
    assert(r.ah == 170 and r.vendor == 75 and r.estimated == 1197)
    assert(r.ahKnown == 7 and r.vendorKnown == 7 and r.missing == 0)
    local first = r.rows[1]
    assert(first.item.id == 25 and first.quantity == 5 and #first.sources == 2)
    assert(first.ah == 150 and first.vendor == 35 and first.value == 150 and first.item.best == 30)
    assert(r.rows[2].value == 40 and r.rows[2].item.icon == 987 and r.rows[2].item.quality == 2)
    checkCurve(r)
end

function cases.economy_vendor_without_auctionator()
    loginPatrol()
    GetItemInfo = function(id) return info(id, 17, 0) end
    item(25, 3)
    coins(9)
    local r = ns.LootReport("all")
    assert(not r.auctionator and r.ahKnown == 0 and r.rows[1].ah == nil)
    assert(r.vendor == 51 and r.vendorKnown == 3 and r.estimated == 60 and r.missing == 0)
end

function cases.economy_bound_zero_and_unknown_prices()
    loginPatrol()
    prices({[1] = 9, [2] = 0, [3] = 0}, {[1] = 900, [2] = 500, [3] = 0, [4] = 0, [5] = 20},
        {[1] = 1, [2] = 4, [5] = 2})
    for id = 1,5 do item(id, id) end
    local r = ns.LootReport("session")
    assert(r.quantity == 15 and r.ahKnown == 5 and r.vendorKnown == 6 and r.missing == 4)
    assert(r.ah == 100 and r.vendor == 9 and r.estimated == 109)
    local rows = {}
    for _, row in ipairs(r.rows) do rows[row.item.id] = row end
    assert(rows[1].item.restricted and rows[2].item.restricted and not rows[5].item.restricted)
    assert(rows[1].ah == nil and rows[2].vendor == 0 and rows[3].ah == nil and rows[4].vendor == nil)
end

function cases.economy_invalid_values_never_become_loot()
    loginPatrol()
    for _, v in ipairs({0, -1, 1.25, "1", false, 0/0, math.huge, 2^53, secretNumber}) do
        assert(not ns.RecordLoot(wolf, v, nil, 2, 0))
        assert(not ns.RecordLoot(wolf, 20, nil, v, 0))
        assert(not ns.RecordLoot(wolf, nil, nil, 0, v))
    end
    assert(not ns.RecordLoot(secret, 20, nil, 1, 0))
    assert(not ns.RecordLoot(wolf, 20, nil, 1, 0, nil, "Bad\031preset"))
    assert(not next(ns.db.loot.items) and not next(ns.db.loot.current.sources))
    assert(not next(ns.db.loot.all.sources))
end

function cases.economy_invalid_api_returns()
    loginPatrol()
    local bad = {-1, 1.5, "75", false, 0/0, math.huge, 2^53, secretNumber}
    C_Item = { GetItemInfo = function(id)
        if id == 99 then error("item info unavailable") end
        return secret, nil, secretNumber, nil, nil, nil, nil, nil, nil, secret, bad[id], nil, nil, secretNumber
    end }
    Auctionator = {API = {v1 = {GetAuctionPriceByItemID = function(_, id)
        if id == 99 then error("no auction database") end
        return bad[id]
    end}}}
    for id = 1,#bad do item(id, 1) end
    item(99, 1)
    local r = ns.LootReport("session")
    assert(r.estimated == 0 and r.ahKnown == 0 and r.vendorKnown == 0 and r.missing == #bad + 1)
    for _, row in ipairs(r.rows) do
        assert(row.item.icon == nil and row.item.quality == nil and row.item.name == "Item #" .. row.item.id)
    end
end

function cases.economy_quotes_cached_until_auction_refresh()
    TalonquillDB = savedCharacter()
    login()
    prices({[25] = 3})
    item(25, 1)
    assert(ns.LootReport("session").estimated == 3)
    local calls, unit = 0, 8
    Auctionator = {API = {v1 = {GetAuctionPriceByItemID = function(caller, id)
        calls = calls + 1
        if caller == "Talonquill" and id == 25 then return unit end
    end}}}
    event("ADDON_LOADED", "Auctionator")
    assert(ns.LootReport("session").ah == 8 and ns.LootReport(1).ah == 24)
    unit = 12
    event("ADDON_LOADED", "Unrelated")
    assert(ns.LootReport("all").ah == 48 and calls == 1)
    event("AUCTION_HOUSE_CLOSED")
    assert(ns.LootReport("session").ah == 12 and ns.LootReport(1).ah == 36)
    assert(ns.LootReport("all").ah == 72 and calls == 2)
end

function cases.economy_delayed_item_info_reprices_once()
    loginPatrol()
    local ready, requests = false, 0
    C_Item = {
        GetItemInfo = function(id) if ready then return info(id, 14, 1) end end,
        RequestLoadItemDataByID = function(id) if id == 25 then requests = requests + 1 end end,
    }
    item(25, 3)
    assert(ns.LootReport("all").missing == 3 and ns.LootReport("session").missing == 3 and requests == 1)
    ready = true
    event("GET_ITEM_INFO_RECEIVED", 25, false)
    event("GET_ITEM_INFO_RECEIVED", 24, true)
    tick(); tick()
    assert(ns.LootReport("session").missing == 3)
    event("GET_ITEM_INFO_RECEIVED", 25, true)
    event("GET_ITEM_INFO_RECEIVED", 25, true)
    tick(); tick()
    local r = ns.LootReport("session")
    assert(r.missing == 0 and r.rows[1].item.restricted and r.vendor == 42 and requests == 1)
    checkCurve(r)
end

function cases.economy_random_suffix_quotes_are_distinct()
    loginPatrol()
    local function link(suffix, unique)
        return "|cff00ff00|Hitem:25:0:0:0:0:0:" .. suffix .. ":" .. unique .. ":60|h[Blade]|h|r"
    end
    Auctionator = {API = {v1 = {
        GetAuctionPriceByItemLink = function(caller, value)
            if caller == "Talonquill" and value == link(-7, 41) then return 60 end
        end,
        GetAuctionPriceByItemID = function(_, id) if id == 25 then return 7 end end,
    }}}
    item(25, 1, wolf, link(-7, 41))
    item(25, 1, wolf, link(-7, 42))
    item(25, 1, wolf, link(8, 43))
    item(25, 1, wolf, link(0, 44))
    local r = ns.LootReport("session")
    assert(#r.rows == 3 and r.ah == 127 and r.ahKnown == 3 and r.missing == 1)
    assert(r.rows[1].item.name == "Blade" and r.rows[1].quantity == 2 and r.rows[3].ah == nil)
end

function cases.economy_missing_link_uses_id_and_can_upgrade()
    loginPatrol()
    Auctionator = {API = {v1 = {
        GetAuctionPriceByItemLink = function(_, value)
            if value == "item:25" then return 30 end
            error("invalid link")
        end,
        GetAuctionPriceByItemID = function(_, id) return id == 25 and 5 or 6 end,
    }}}
    item(25, 2, wolf, "item:26")
    item(26, 1, wolf, "item:26")
    local before = ns.LootReport("session")
    assert(before.ah == 16 and before.rows[1].item.link == nil)
    item(25, 1, wolf, "item:25")
    local after = ns.LootReport("session")
    assert(after.ah == 96 and #after.rows == 2 and after.rows[1].item.link == "item:25")
end

function cases.economy_preset_and_enemy_filters()
    loginPatrol()
    prices({[25] = 10})
    item(25, 2)
    item(25, 1, miner)
    assert(ns.SavePreset("Hills", {wolf}))
    item(25, 3)
    coins(5)
    assert(ns.RecordLoot(wolf, 25, nil, 1, 0, nil, forest))
    local r = ns.LootReport("session")
    assert(#r.sources == 3 and #r.rows == 1 and #r.rows[1].sources == 3 and r.estimated == 75)
    assert(r.sources[1].preset == "Hills" and r.sources[1].value == 35 and r.sources[3].name == miner)
    local filtered = ns.LootReport("session", key(forest, wolf))
    assert(#filtered.sources == 3 and #filtered.rows[1].sources == 1 and filtered.cash == 0)
    assert(filtered.quantity == 3 and filtered.estimated == 30 and filtered.filter == key(forest, wolf))
    checkCurve(filtered)
    local stale = ns.LootReport("session", key("Hills", miner))
    assert(not stale.filter and stale.quantity == 7)
end

function cases.economy_timeline_compresses_without_losing_drops()
    loginPatrol()
    prices({[25] = 10})
    for minute = 0,96 do
        if minute > 0 then now = now + 60 end
        item(25, 1)
        coins(2, miner)
    end
    for _, scope in ipairs({"session", "all"}) do
        local r = ns.LootReport(scope)
        assert(r.elapsed == 5760 and r.step == 480 and #r.curve == 13)
        assert(r.estimated == 97*12 and r.quantity == 97 and r.cash == 194)
        assert(r.curve[1].estimated == 96 and r.curve[12].cash == 16 and r.curve[13].estimated == 12)
        checkCurve(r)
        checkCurve(ns.LootReport(scope, key(forest, miner)))
        checkCurve(ns.LootReport(scope, key(forest, wolf)))
    end
end

function cases.economy_idle_timeline_spans_elapsed_time()
    loginPatrol()
    coins(15)
    now = now + 5400
    local r = ns.LootReport("session")
    assert(r.elapsed == 5400 and r.curve[1].cash == 15 and r.curve[#r.curve].cash == 0)
    checkCurve(r)
    coins(4)
    r = ns.LootReport("session")
    assert(r.curve[#r.curve].cash == 4)
    checkCurve(r)
end

function cases.economy_reload_and_zoning_resume_the_same_session()
    TalonquillDB = savedCharacter()
    local original = TalonquillDB.loot.current
    login(true)
    prices({[25] = 10})
    event("PLAYER_ENTERING_WORLD", false, false)
    now = now + 11.5
    item(25, 1)
    now = now + 2.5
    event("PLAYER_LOGOUT")
    local db = TalonquillDB.loot
    assert(db.current == original and db.sessions == 2 and ns.HistoryCount() == 1)
    assert(db.current.elapsed == 59 and db.all.elapsed == 179 and ns.Elapsed(1) == 120)
    assert(ns.LootReport("session").estimated == 140 and ns.LootReport("all").estimated == 180)
    assert(ns.LootReport(1).estimated == 40 and not ns.sound)
end

function cases.economy_new_login_archives_once()
    TalonquillDB = savedCharacter()
    login()
    prices({[25] = 10})
    assert(ns.HistoryCount() == 2 and ns.LootReport("session").sessions == 3)
    assert(ns.LootReport("session").estimated == 0 and ns.Elapsed("session") == 0)
    now = now + 30
    item(25, 2)
    coins(7)
    event("PLAYER_ENTERING_WORLD", false, false)
    assert(ns.HistoryCount() == 2 and ns.Elapsed(1) == 45 and ns.Elapsed("all") == 195)
    assert(ns.LootReport(1).estimated == 130 and ns.LootReport(2).estimated == 40)
    assert(ns.LootReport("session").estimated == 27 and ns.LootReport("all").estimated == 197)
    checkCurve(ns.LootReport(1))
    checkCurve(ns.LootReport("all"))
end

function cases.economy_archive_cap_preserves_lifetime_totals()
    TalonquillDB = savedCharacter()
    local db = TalonquillDB.loot
    for i = 1,12 do db.history[i] = savedBook(i, 0, 60) end
    db.sessions, db.all = 13, savedBook(81, 100, 765)
    login()
    assert(ns.HistoryCount() == 12 and db.sessions == 14)
    assert(ns.LootReport(1).cash == 100 and ns.LootReport(12).quantity == 11)
    assert(ns.LootReport("all").quantity == 81 and ns.Elapsed("all") == 765)
end

function cases.economy_empty_login_does_not_displace_a_hunt()
    TalonquillDB = savedCharacter()
    TalonquillDB.loot.current.sources = {}
    TalonquillDB.loot.all = savedBook(2, 20, 165)
    login()
    assert(ns.HistoryCount() == 1 and ns.LootReport(1).quantity == 2)
    assert(ns.Elapsed("all") == 165 and ns.Elapsed("session") == 0)
    assert(ns.LootReport("all").cash == 20 and ns.LootReport("session").cash == 0)
end

function cases.economy_partial_save_preserves_other_character_settings()
    TalonquillDB = savedCharacter()
    local db = TalonquillDB.loot
    db.current, db.items, db.history, db.sessions = {sources = {}}, false, "bad", -3
    login(true)
    assert(ns.activePreset == forest and not ns.sound and ns.db == TalonquillDB)
    assert(ns.HistoryCount() == 0 and db.sessions == 1 and ns.Elapsed("session") == 0)
    assert(ns.LootReport("all").cash == 120)
    coins(8)
    assert(ns.LootReport("session").cash == 8 and ns.LootReport("all").cash == 128)
end

function cases.economy_malformed_item_and_source_records()
    TalonquillDB = savedCharacter()
    local db = TalonquillDB.loot
    db.items["25"] = 1
    db.current.sources[key(forest, wolf)].totals = "bad"
    db.all.sources[key(forest, wolf)].bins = false
    login(true)
    prices({[25] = 9, ["item:25"] = 9})
    now = now + 5400
    item(25, 2, wolf, "item:25")
    coins(4)
    for _, scope in ipairs({"session", "all"}) do
        local r = ns.LootReport(scope)
        assert(r.cash >= 4 and r.quantity >= 2 and r.vendor >= 18)
    end
    assert(ns.LootReport(1).cash == 20 and ns.activePreset == forest)
end

function cases.economy_malformed_bins_do_not_block_healthy_sources()
    TalonquillDB = savedCharacter()
    local db = TalonquillDB.loot
    db.current.sources[key(forest, miner)] = {
        name = miner, preset = forest, totals = {coin = 1},
        bins = {[1] = 7, [2] = {coin = "bad"}, unknown = {coin = 1}},
    }
    db.history[1].sources[key(forest, wolf)].bins[1] = 5
    login(true)
    assert(ns.LootReport("session", key(forest, wolf)).cash == 100)
    assert(ns.LootReport(1))
    now = now + 5400
    coins(4, miner)
    local r = ns.LootReport("session")
    assert(r.cash >= 104 and r.quantity == 3)
    checkCurve(ns.LootReport("session", key(forest, wolf)))
end

return cases
