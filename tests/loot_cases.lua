-- This file is loaded before Loot.lua so the tests exercise real format compilation.
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
YOU_LOOT_MONEY = "You loot %s"
YOU_LOOT_MONEY_GUILD = "You loot %s (%s deposited in guild bank)"
LOOT_MONEY_SPLIT = "Your share of the loot is %s."
LOOT_MONEY_SPLIT_GUILD = "Guilde (%2$s), votre part : %1$s."
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Gold", "%d Silver", "%d Copper"

local cases, entries, rows = {}, {}, {}
local link = "|cffffffff|Hitem:2589::::::::22:::::|h[Linen Cloth]|h|r"
local player = "Player-1-113"
local wolf, miner, other
function GetNumLootItems() return #entries end
function GetLootSlotType(i) return entries[i].kind end
function GetLootSlotInfo(i) return 123, "Loot", entries[i].qty end
function GetLootSlotLink(i) return entries[i].link end
function GetLootSourceInfo(i) return unpack(entries[i].parts) end

local function start()
    loginPatrol()
    world.player = {guid=player}
    wolf = spawn(11, "Timber Wolf")
    miner = spawn(22, "Kobold Miner")
    other = spawn(33, "Boar")
    local record = ns.RecordLoot
    function ns.RecordLoot(name, id, value, qty, cash, guid, preset)
        assert(record(name, id, value, qty, cash, guid, preset), "ledger refused a receipt")
        rows[#rows+1] = {name=name, id=id, link=value, qty=qty, cash=cash, guid=guid, preset=preset}
    end
end

local function corpse(unit, mob)
    mob.dead, mob.attackable = true, false
    see(unit, mob)
end

local function item(qty, ...)
    return {kind=1, link=link, qty=qty, parts={...}}
end

local function money(...)
    return {kind=2, qty=0, parts={...}}
end

local function open(...)
    entries = {...}
    event("LOOT_READY", true)
    event("LOOT_OPENED", true, false)
end

local function chat(text, line, who)
    event("CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", 0, line, who)
end

local function loot(n, line, who)
    chat(n == 1 and LOOT_ITEM_SELF:format(link) or LOOT_ITEM_SELF_MULTIPLE:format(link,n), line, who)
end

function cases.auto_stack_once()
    start()
    see("nameplate1", wolf)
    refresh()
    lose("nameplate1")
    open(item(7, wolf.guid, 7))
    event("LOOT_READY")
    assert(#rows == 0)
    loot(7, 41, player)
    event("LOOT_SLOT_CLEARED", 1)
    loot(7, 41, player)
    event("LOOT_CLOSED")
    loot(7, 42, player)
    assert(#rows == 1 and rows[1].id == 2589 and rows[1].link == link)
    assert(rows[1].name == wolf.name and rows[1].qty == 7 and rows[1].cash == 0)
    assert(rows[1].guid == wolf.guid and rows[1].preset == "Forest patrol")
    assert(ns.LootReport().quantity == 7)
end

function cases.watched_corpse_and_unrelated_drops()
    start()
    corpse("target", wolf)
    open(item(1, other.guid, 1), item(2, wolf.guid, 2))
    event("LOOT_SLOT_CLEARED", 1)
    loot(1)
    assert(#rows == 0)
    event("LOOT_SLOT_CLEARED", 2)
    loot(2)
    assert(#rows == 1 and rows[1].qty == 2 and rows[1].guid == wolf.guid)
end

function cases.mixed_area_sources()
    start()
    corpse("target", miner)
    corpse("mouseover", wolf)
    local packmate = spawn(11, wolf.name)
    open(item(9, miner.guid, 1, other.guid, 2, packmate.guid, 6))
    event("LOOT_SLOT_CLEARED", 1)
    loot(9)
    assert(#rows == 2 and rows[1].qty == 1 and rows[2].qty == 6)
    assert(rows[2].guid == packmate.guid and ns.LootReport().quantity == 7)
end

function cases.cancellation_and_others()
    start()
    corpse("target", miner)
    open(item(1, miner.guid, 1), money(miner.guid, 0))
    chat("Sam receives loot: "..link..".")
    chat("You create: "..link..".")
    loot(1, 1, "Player-2-221")
    loot(2)
    event("CHAT_MSG_MONEY", "Sam loots 10 Gold")
    event("LOOT_CLOSED")
    loot(1)
    event("CHAT_MSG_MONEY", "You loot 10 Gold")
    assert(#rows == 0)
end

function cases.manual_duplicate_disambiguation()
    start()
    corpse("target", wolf)
    open(item(1, other.guid, 1), item(1, wolf.guid, 1))
    loot(1, 42)
    assert(#rows == 0)
    event("LOOT_SLOT_CLEARED", 1)
    event("LOOT_SLOT_CLEARED", 2)
    loot(1, 42)
    assert(#rows == 0)
    loot(1, 43)
    assert(#rows == 1 and rows[1].guid == wolf.guid)
end

function cases.money_uses_personal_share()
    start()
    corpse("mouseover", miner)
    open(money(miner.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "You loot 2 Gold, 4 Silver, 8 Copper (3 Gold deposited in guild bank)")
    assert(#rows == 1 and rows[1].id == nil and rows[1].qty == 0 and rows[1].cash == 20408)
    event("LOOT_CLOSED")
    party = true
    open(money(miner.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "Guilde (43 Silver), votre part : 6 Silver.")
    assert(ns.LootReport().cash == 21008)
end

function cases.coin_icon_formats()
    start()
    corpse("target", wolf)
    open(money(wolf.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "You loot |cffffffff7|r|TInterface\\MoneyFrame\\UI-SilverIcon:12|t 4|A:coin-copper:0:0|a")
    assert(#rows == 1 and rows[1].cash == 704)
end

function cases.money_multiple_exact_or_skip()
    start()
    corpse("target", miner)
    open(money(miner.guid, 0, other.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "You loot 40 Copper")
    assert(#rows == 0)
    event("LOOT_CLOSED")
    open(money(miner.guid, 15, other.guid, 25))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "You loot 40 Copper")
    assert(#rows == 1 and rows[1].cash == 15)
end

function cases.late_receipt_bounded()
    start()
    corpse("target", miner)
    open(item(2, miner.guid, 2), money(miner.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("LOOT_SLOT_CLEARED", 2)
    event("LOOT_CLOSED")
    now = now + 0.4
    loot(2)
    now = now + 2
    event("CHAT_MSG_MONEY", "You loot 10 Gold")
    assert(#rows == 1 and rows[1].qty == 2)
end

function cases.preset_scope_and_zoning()
    start()
    corpse("target", miner)
    open(item(1, miner.guid, 1))
    event("LOOT_SLOT_CLEARED", 1)
    assert(ns.SavePreset("Cave", {wolf.name}))
    loot(1)
    assert(rows[1].preset == "Forest patrol")
    event("LOOT_CLOSED")
    open(item(1, miner.guid, 1))
    event("LOOT_SLOT_CLEARED", 1)
    loot(1)
    lose("target")
    event("PLAYER_LEAVING_WORLD")
    assert(ns.LoadPreset("Forest patrol"))
    open(item(1, miner.guid, 1))
    event("LOOT_SLOT_CLEARED", 1)
    loot(1)
    assert(#rows == 1)
end

function cases.bad_or_private_payloads()
    start()
    corpse("target", miner)
    open(item(1, secret, 1), item(2, miner.guid, secretNumber), item(secretNumber, miner.guid, 3),
        item(4, miner.guid, 3, other.guid, 2), item(5), item(6, "GameObject-0-1-0-1-22-001", 6))
    for i=1,#entries do event("LOOT_SLOT_CLEARED", i); loot(i) end
    event("CHAT_MSG_LOOT", secret)
    event("CHAT_MSG_MONEY", secret)
    event("LOOT_SLOT_CLEARED", secretNumber)
    event("LOOT_CLOSED")
    GetLootSourceInfo = function() error("blocked") end
    open(item(1, miner.guid, 1))
    event("LOOT_SLOT_CLEARED", 1)
    loot(1)
    assert(#rows == 0)
end

function cases.container_and_replaced_slot()
    start()
    corpse("target", miner)
    entries = {item(1, miner.guid, 1)}
    event("LOOT_READY", true)
    event("LOOT_OPENED", true, true)
    event("LOOT_SLOT_CLEARED", 1)
    loot(1)
    open(item(2, miner.guid, 2))
    entries[1] = item(2, other.guid, 2)
    event("LOOT_SLOT_CHANGED", 1)
    event("LOOT_SLOT_CLEARED", 1)
    loot(2)
    assert(#rows == 0)
end

function cases.group_receipt_requires_matching_clear()
    start()
    party = true
    corpse("target", miner)
    open(item(1, miner.guid, 1), money(miner.guid, 0))
    event("CHAT_MSG_MONEY", "Your share of the loot is 85 Silver.")
    loot(1)
    event("LOOT_CLOSED")
    assert(#rows == 0)
end

function cases.identical_stacks_cleared_together()
    start()
    corpse("target", miner)
    open(item(2, miner.guid, 2), item(2, other.guid, 2))
    event("LOOT_SLOT_CLEARED", 1)
    event("LOOT_SLOT_CLEARED", 2)
    loot(2, 10)
    loot(2, 10)
    assert(#rows == 0)
    loot(2, 11)
    assert(#rows == 1 and rows[1].guid == miner.guid and rows[1].qty == 2)
end

function cases.same_type_grouped_coins()
    start()
    local packmate = spawn(11, wolf.name)
    corpse("target", wolf)
    open(money(wolf.guid, 0, packmate.guid, 0))
    event("LOOT_SLOT_CLEARED", 1)
    event("CHAT_MSG_MONEY", "You loot 1,051 Gold, 5 Silver")
    assert(#rows == 1 and rows[1].name == wolf.name and rows[1].guid == nil)
    assert(ns.LootReport().cash == 10510500)
end

function cases.stale_group_share_and_changed_slot()
    start()
    party = true
    corpse("target", miner)
    open(item(1, other.guid, 1), money(miner.guid, 0))
    loot(1)
    entries[1] = item(1, miner.guid, 1)
    event("LOOT_SLOT_CHANGED", 1)
    event("LOOT_SLOT_CLEARED", 1)
    event("LOOT_SLOT_CLEARED", 2)
    now = now + 4
    event("CHAT_MSG_MONEY", "Your share of the loot is 3 Silver.")
    assert(#rows == 0)
end

function cases.different_enchant_same_base_item()
    start()
    corpse("target", miner)
    local first, second = item(1, miner.guid, 1), item(1, other.guid, 1)
    first.link = "|cffffffff|Hitem:15222::::::12:42:55|h[Club of the Tiger]|h|r"
    second.link = "|cffffffff|Hitem:15222::::::15:43:55|h[Club of the Wolf]|h|r"
    open(first, second)
    event("LOOT_SLOT_CLEARED", 1)
    event("LOOT_SLOT_CLEARED", 2)
    chat(LOOT_ITEM_SELF:format(second.link))
    assert(#rows == 0)
    chat(LOOT_ITEM_SELF:format((first.link:gsub(":42:55", ":85:55"))))
    assert(#rows == 1 and rows[1].id == 15222 and rows[1].link == first.link)
end

function cases.manual_confirmation_before_clear()
    start()
    corpse("target", miner)
    entries = {item(1, miner.guid, 1)}
    event("LOOT_OPENED", false, false)
    loot(1)
    assert(#rows == 0)
    event("LOOT_SLOT_CLEARED", 1)
    assert(#rows == 1 and rows[1].guid == miner.guid)
end

function cases.unseen_creature_lookup_is_optional_and_guarded()
    start()
    function UnitNameFromGUID(guid)
        if guid==wolf.guid then return wolf.name end
        if guid==miner.guid then error("not available") end
        return "Boar"
    end
    open(item(6,wolf.guid,2,miner.guid,3,other.guid,1))
    event("LOOT_SLOT_CLEARED",1)
    loot(6)
    assert(#rows==1 and rows[1].name==wolf.name and rows[1].qty==2)
end

return cases
