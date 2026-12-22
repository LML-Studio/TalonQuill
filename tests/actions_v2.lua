-- Load with fixture.lua, Presets.lua, Tracker.lua and Actions.lua. Run each case in a fresh VM.
local cases = {}

local function setup()
    loginPatrol()
    for i = 1, 5 do
        if not _G["TalonquillSlot" .. i] then ns.CreateSlotButton(UIParent, i) end
    end
    assert(ns.SavePreset("Westfall", {"Wolf", "Bandit", "Boar", "Murloc", "Coyote"}))
end

function cases.actions_all_five_slot_keys()
    setup()
    for i, name in ipairs(ns.slots) do
        local key = "TalonquillSlot" .. i
        local mob = spawn(1900 + i, name)
        see("nameplate" .. i, mob)
        assert(ns.SlotAction(i) == "Find")
        assert(pressBinding(key, true, "shift-") == 1)
        assert(lastMacro == expectedSearch(name, i > 1) and not mob.marker)
        see("target", mob)
        refresh()
        assert(ns.SlotAction(i) == "Mark")
        assert(pressBinding(key, true, "ctrl-") == 1 and mob.marker == i)
        assert(world.target == mob and sounds == i and unexpectedSetters == 0)
    end
    assert(#ns.rows == 5 and dispatched == 10)
    function GetBindingKey(action)
        assert(action == "CLICK TalonquillSlot5:LeftButton")
        return "CTRL-SHIFT-F6"
    end
    assert(ns.SlotKey(5) == "C-S-F6")
end

function cases.actions_duplicate_hunt_skips_wrong_species()
    setup()
    local first = spawn(301, "Wolf", 6)
    local second = spawn(301, "Wolf")
    local bandit = spawn(302, "Bandit")
    see("target", first)
    see("nameplate1", first)
    see("nameplate2", second)
    see("nameplate3", bandit)
    refresh()
    local key = "TalonquillSlot1"
    assert(ns.SlotAction(1) == "Next")
    assert(pressBinding(key, true) == 1 and lastMacro:find("/targetenemy", 1, true))
    assert(ns.Pursuit() == second.guid)
    see("target", bandit) -- A native Tab step can pick a different tracked species.
    assert(pressBinding(key, true) == 1 and not bandit.marker)
    assert(lastMacro:find("/targetenemy", 1, true) and ns.Pursuit() == second.guid)
    see("target", second)
    refresh()
    assert(ns.Pursuit() == nil and ns.SlotAction(1) == "Mark")
    assert(pressBinding(key, true) == 1 and second.marker and first.marker == 6)
    assert(not bandit.marker and sounds == 1)
    see("focus", first)
    assert(pressBinding(key, true) == 1 and lastMacro:find("@focus", 1, true))
    assert(first.marker == 6 and sounds == 1, "cycling must preserve marks")
end

function cases.actions_empty_slot_preset_and_lockdown()
    setup()
    local key = "TalonquillSlot5"
    local edit
    function ns.EditSlot(slot) edit = slot end
    assert(ns.LoadPreset("Forest patrol"))
    assert(pressBinding(key, true) == 0 and edit == 5 and ns.SlotAction(5) == "Empty")
    edit, combat = nil, true
    event("PLAYER_REGEN_DISABLED")
    assert(pressBinding(key, true) == 0 and edit == nil)
    assert(pressBinding("TalonquillSlot1", true) == 1)
    assert(lastMacro == expectedSearch("Kobold Miner"))
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(ns.LoadPreset("Westfall"))
    local mob = spawn(42, "Coyote")
    see("target", mob)
    assert(pressBinding(key, true) == 1 and mob.marker)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    see("target", spawn(43, "Bandit"))
    assert(pressBinding(key, true) == 1 and lastMacro == expectedSearch("Coyote"))
    assert(not world.target.marker, "combat press replayed a mark")
end

function cases.actions_pending_and_capacity()
    setup()
    local mob = spawn(77, "Murloc")
    see("target", mob)
    local key = "TalonquillSlot4"
    assert(pressBinding(key, false) == 1 and ns.SlotAction(4) == "Wait")
    assert(pressBinding(key, true) == 0 and not mob.marker)
    now = now + 2
    raid, canMark = true, false
    assert(pressBinding(key, true) == 0 and ns.SlotAction(4) == "Locked")
    raid, canMark = false, true
    for i = 1, 8 do see("nameplate" .. i, spawn(82, "Cave Bat", i)) end
    assert(pressBinding(key, true) == 0 and ns.SlotAction(4) == "Full")
    lose("nameplate5")
    assert(pressBinding(key, true) == 1 and mob.marker == 5 and sounds == 1)
end

function cases.actions_recycled_unit_and_macro_safety()
    setup()
    local row = ns.CreateRowButton(UIParent)
    local wolf = spawn(18, "Wolf")
    see("nameplate1", wolf)
    refresh()
    row.entry = ns.rows[1]
    see("nameplate1", spawn(700, "Bandit"))
    click(row, true)
    assert(dispatched == 0 and not ns.Pursuit())
    assert(not ns.SavePreset("Bad data", {"Wolf\n/run print(1)"}))
    assert(ns.LoadPreset("Forest patrol"))
    assert(ns.SlotAction(5) == "Empty")
    see("target", wolf)
    assert(pressBinding("TalonquillSlot1", true) == 1)
    assert(lastMacro == expectedSearch("Kobold Miner", true) and not wolf.marker)
end

function cases.actions_combined_uses_active_slots()
    setup()
    assert(ns.SavePreset("Sparse", {"", "Kodiak", "", "", "Lynx"}))
    assert(pressBinding("TalonquillFindOrMark", true) == 1 and lastMacro == expectedSearch("Kodiak"))
    assert(pressBinding("TalonquillFindOrMark", true) == 1 and lastMacro == expectedSearch("Lynx"))
    assert(pressBinding("TalonquillFindOrMark", true) == 1 and lastMacro == expectedSearch("Kodiak"))
    local lynx = spawn(63, "Lynx")
    see("target", lynx)
    assert(pressBinding("TalonquillMarkNext", true) == 1 and lynx.marker)
end

function cases.actions_unmarkable_and_combat_rows()
    setup()
    local before = CanBeRaidTarget
    local first = spawn(900, "Wolf")
    see("nameplate1", first)
    see("target", first)
    function CanBeRaidTarget() return false end
    refresh()
    assert(ns.SlotAction(1) == "Locked" and pressBinding("TalonquillSlot1", true) == 0)
    CanBeRaidTarget = before
    local second = spawn(900, "Wolf")
    see("nameplate2", second)
    refresh()
    local row = ns.CreateRowButton(UIParent)
    local nextEnemy = ns.CreateNextButton(UIParent)
    row.entry = ns.rows[2]
    combat = true
    event("PLAYER_REGEN_DISABLED")
    click(row, true)
    assert(ns.Pursuit() == second.guid and dispatched == 0)
    click(nextEnemy, true)
    assert(lastMacro == "/targetenemy\n/cleartarget [dead]" and ns.Pursuit() == second.guid)
    see("target", second)
    refresh()
    assert(not ns.Pursuit() and not second.marker)
end

function cases.actions_silent_refusal_advances_to_eligible_namesake()
    setup()
    local first, second = spawn(301, "Wolf"), spawn(301, "Wolf")
    local marked = spawn(301, "Wolf", 5)
    see("target", first)
    see("nameplate1", first)
    see("nameplate2", marked)
    see("nameplate3", second)
    local key = "TalonquillSlot1"
    assert(pressBinding(key, false) == 1)
    assert(pressBinding(key, true) == 0 and ns.SlotAction(1) == "Wait")
    now = now + 2
    refresh()
    assert(ns.SlotAction(1) == "Next")
    assert(pressBinding(key, true) == 1 and lastMacro:find("/targetenemy", 1, true))
    assert(ns.Pursuit() == second.guid and not first.marker and sounds == 0)
    see("target", second)
    assert(pressBinding(key, true) == 1 and second.marker and sounds == 1)
    assert(marked.marker == 5 and not first.marker)
    see("target", first)
    refresh()
    assert(ns.SlotAction(1) == "Mark", "the first spawn can be marked again after advancing")
end

function cases.actions_timeout_retry_rescan_and_late_confirmation()
    setup()
    local wolf = spawn(301, "Wolf")
    see("target", wolf)
    local key = "TalonquillSlot1"
    assert(pressBinding(key, false) == 1)
    now = now + 2
    refresh()
    assert(ns.rows[1].retry and ns.SlotAction(1) == "Retry")
    assert(pressBinding(key, true) == 1 and wolf.marker and sounds == 1)
    assert(ns.SlotAction(1) == "Rescan" and not ns.rows[1].retry)
    assert(pressBinding(key, true) == 1 and lastMacro == expectedSearch("Wolf", true))
    wolf.marker = nil
    assert(pressBinding(key, false) == 1)
    now = now + 2
    refresh()
    assert(ns.SlotAction(1) == "Retry")
    wolf.marker = 8
    refresh()
    assert(ns.SlotAction(1) == "Rescan" and not ns.rows[1].retry)
    wolf.marker = nil
    refresh()
    assert(ns.SlotAction(1) == "Mark" and sounds == 1)
end

function cases.actions_blocked_mark_holds_current_with_duplicates()
    setup()
    local wolf = spawn(301, "Wolf")
    see("target", wolf)
    see("nameplate1", spawn(301, "Wolf"))
    local key = "TalonquillSlot1"
    raid, canMark = true, false
    assert(pressBinding(key, true) == 0 and ns.SlotAction(1) == "Locked")
    raid, canMark = false, true
    for i = 1, 8 do see("nameplate" .. (i + 1), spawn(82, "Cave Bat", i)) end
    assert(pressBinding(key, true) == 0 and ns.SlotAction(1) == "Full")
    assert(not ns.Pursuit() and not lastMacro and not wolf.marker)
end

-- Supply a simulated native result between the search and the secure [dead]
-- guards. The client's exact name lookup can resolve to a corpse.
local function choose(button, result, beforeGuard)
    return function()
        assert(button:GetAttribute("type") == "macro")
        local text = button:GetAttribute("macrotext")
        local first, rest = text:match("^([^\n]+)\n(.+)$")
        assert(first and rest, "selection macro must guard its result")
        local prior = world.target
        if first:find("/targetexact ", 1, true) == 1 then
            if result then
                assert(first == "/targetexact " .. result.name)
                world.target = result
            end
        elseif first:find("/targetenemy", 1, true) == 1 then
            if result then world.target = result end
        else
            local token = first:match("^/target %[%s*nocombat,@(%w+),harm,nodead%]$")
            assert(token and world[token] == result)
            if result.attackable and not result.dead then world.target = result end
        end
        if beforeGuard then beforeGuard() end
        for line in rest:gmatch("[^\n]+") do
            if line == "/targetlasttarget [dead]" then
                if world.target and world.target.dead then world.target = prior end
            elseif line == "/cleartarget [dead]" then
                if world.target and world.target.dead then world.target = nil end
            else
                error("unexpected selection macro line " .. line)
            end
        end
    end
end

function cases.actions_corpse_first_keeps_live_pursuit()
    setup()
    local target = spawn(301, "Wolf")
    local corpse = spawn(301, "Wolf")
    corpse.dead = true
    see("nameplate1", corpse)
    see("nameplate2", target)
    local key, button = "TalonquillSlot1", TalonquillSlot1
    assert(pressBinding(key, choose(button, corpse)) == 1)
    assert(not world.target and #ns.rows == 1 and ns.Pursuit() == target.guid)
    assert(ns.SlotAction(1) == "Next")
    assert(pressBinding(key, choose(button, target)) == 1)
    assert(lastMacro == "/targetenemy [nocombat]\n/cleartarget [dead]")
    assert(world.target == target and ns.SlotAction(1) == "Mark")
    assert(pressBinding(key, true) == 1 and target.marker and sounds == 1)
    assert(not corpse.marker)
end

function cases.actions_corpse_result_preserves_only_verified_live_previous()
    setup()
    local current = spawn(400, "Some other NPC")
    local corpse = spawn(301, "Wolf")
    corpse.dead = true
    local slot = TalonquillSlot1
    see("target", current)
    click(slot, choose(slot, corpse))
    assert(lastMacro == expectedSearch("Wolf", true) and world.target == current)
    click(slot, choose(slot, corpse, function() current.dead = true end))
    assert(not world.target, "a previous target dying mid-search must also be cleared")
    see("target", current)
    click(slot, choose(slot, corpse))
    assert(lastMacro == expectedSearch("Wolf") and not world.target)
    current.dead = secret
    see("target", current)
    click(slot, choose(slot, corpse))
    assert(lastMacro == expectedSearch("Wolf") and not world.target)
    assert(not corpse.marker and sounds == 0)
end

function cases.actions_dead_results_cleared_for_combat_and_shared_keys()
    setup()
    local corpse = spawn(301, "Wolf")
    corpse.dead = true
    local combined = TalonquillFindOrMark
    click(combined, choose(combined, corpse))
    assert(not world.target and lastMacro == expectedSearch("Wolf"))
    combat = true
    event("PLAYER_REGEN_DISABLED")
    for i, name in ipairs(ns.slots) do
        corpse.name = name
        local id = "TalonquillSlot" .. i
        assert(pressBinding(id, choose(_G[id], corpse)) == 1)
        assert(lastMacro == expectedSearch(name) and not world.target)
    end
    local cycle = TalonquillNextEnemy
    click(cycle, choose(cycle, corpse))
    assert(not world.target and not corpse.marker and sounds == 0)
end

function cases.actions_rows_skip_corpses_and_use_living_alias()
    setup()
    local corpse, wolf = spawn(301, "Wolf"), spawn(301, "Wolf")
    corpse.dead = true
    see("nameplate1", wolf)
    see("nameplate2", corpse)
    refresh()
    local row = ns.CreateRowButton(UIParent)
    row.entry = ns.rows[1]
    click(row, choose(row, corpse))
    assert(not world.target and ns.Pursuit() == wolf.guid)
    see("mouseover", wolf)
    click(row, choose(row, wolf))
    assert(lastMacro == "/target [nocombat,@mouseover,harm,nodead]\n/cleartarget [dead]")
    assert(world.target == wolf and not ns.Pursuit())
    lose("target")
    wolf.dead = true
    lastMacro = nil
    click(row, true)
    assert(not lastMacro and #ns.rows == 0 and not ns.Pursuit())
end

return cases
