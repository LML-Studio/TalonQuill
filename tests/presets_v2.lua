local cases = {}

function cases.presets_factory_has_no_baked_in_targets()
    login()
    assert(ns.activePreset == "My watch" and ns.db == TalonquillDB and ns.sound)
    for i=1,5 do assert(ns.slots[i] == "") end
    see("target", spawn(40, "Kobold Miner"))
    refresh()
    assert(#ns.rows == 0 and not ns.PlanMark())
end

function cases.presets_saved_data_and_rename()
    loginPatrol()
    assert(ns.db == TalonquillDB and ns.activePreset == "Forest patrol")
    assert(ns.slots[1] == "Kobold Miner" and ns.slots[2] == "Timber Wolf")
    assert(ns.slots[5] == "" and ns.sound)
    assert(not ns.DeletePreset(ns.activePreset))
    assert(ns.SavePreset("  Night watch  ", { "Wolf", "", "Black Bear", "", "Bat" }))
    assert(ns.activePreset == "Night watch" and ns.slots[3] == "Black Bear")
    assert(ns.slots[5] == "Bat" and ns.slots[2] == "")
    assert(#ns.PresetNames() == 2 and ns.PresetNames()[1] == "Forest patrol")
    assert(ns.SavePreset("Woodlands", { "Grey Wolf" }, "Night watch"))
    assert(ns.activePreset == "Woodlands" and ns.db.presets["Night watch"] == nil)
    local draft = { "Polar Bear" }
    assert(ns.SavePreset("Woodlands", draft, "Woodlands"))
    draft[1] = "Changed"
    assert(ns.slots[1] == "Polar Bear")
    assert(ns.LoadPreset("Forest patrol") and ns.slots[1] == "Kobold Miner")
    assert(ns.DeletePreset("Forest patrol"))
    assert(ns.activePreset == "Woodlands" and ns.slots[1] == "Polar Bear")
    assert(ns.db.active == ns.activePreset and not ns.DeletePreset("Woodlands"))
end

function cases.presets_corrupt_restore()
    TalonquillDB = {
        active = "Bog", sound = false, x = -92,
        presets = { Bog = { "", "Mire Beast" }, Bad = { "X\n/run hacked" }, Empty = {}, False = 42 },
    }
    login()
    assert(ns.activePreset == "Bog" and ns.slots[2] == "Mire Beast")
    assert(not ns.sound and ns.db.x == -92 and #ns.PresetNames() == 1)
    see("target", spawn(2765, "Mire Beast"))
    refresh()
    assert(#ns.rows == 1 and ns.rows[1].slot == 2)
    ns.Spot(ns.rows[1])
    ns.SetSound(true)
    ns.Spot(ns.rows[1])
    assert(sounds == 0 and ns.db.sound, "muted spawns should not chime later")
end

function cases.presets_invalid_restore_falls_back()
    TalonquillDB = { presets = { Gone = { false }, Bad = { "foo|bar" } }, active = "Gone" }
    login()
    assert(ns.activePreset == "My watch" and #ns.PresetNames() == 1)
    for i=1,5 do assert(ns.slots[i] == "") end
end

function cases.presets_reject_invalid_and_combat()
    loginPatrol()
    local revision = ns.presetRevision
    for _, value in ipairs({ "/run X", "Bat\n/run X", "Bat|Tfoo", "[harm] Bat", "Bear;B", string.rep("a", 101) }) do
        assert(not ns.SavePreset("Unsafe", { value }))
    end
    assert(not ns.SavePreset("Empty", { "", "   " }))
    assert(not ns.SavePreset("Duplicates", { "Bear", " bear " }))
    assert(not ns.SavePreset("forest PATROL", { "Bear" }))
    assert(not ns.SavePreset(" ", { "Bear" }))
    assert(not ns.SavePreset("Removing", { "[test]" }, "Forest patrol"))
    assert(not ns.LoadPreset("Missing") and not ns.DeletePreset("Missing"))
    assert(ns.presetRevision == revision and #ns.PresetNames() == 1)
    assert(ns.SavePreset("Bog", { "Bog Beast" }))
    combat = true
    assert(not ns.SavePreset("Cavern", { "Rat" }))
    assert(not ns.LoadPreset("Forest patrol") and not ns.DeletePreset("Bog"))
    assert(ns.activePreset == "Bog" and ns.slots[1] == "Bog Beast")
end

function cases.presets_five_slots_target_and_rotation()
    loginPatrol()
    local names = { "Cave Rat", "Forest Wolf", "Black Bear", "Rock Troll", "Red Bat" }
    assert(ns.SavePreset("Any zone", names))
    for i, name in ipairs(names) do see("nameplate" .. i, spawn(5000 + i, name)) end
    local current = spawn(5001, "Cave Rat")
    see("target", current)
    see("nameplate6", current)
    see("nameplate7", spawn(5002, "Forest Wolf Pup"))
    see("nameplate8", spawn(525, "Timber Wolf"))
    refresh()
    assert(#ns.rows == 6 and ns.TargetName() == "Cave Rat")
    for i = 1, 5 do
        local unit, _, guid = ns.PlanMark(i)
        assert(world[unit].name == names[i] and world[unit].guid == guid)
    end
    assert(not ns.PlanMark(6) and not ns.PlanMark(2, current.guid))
    local unit, index, guid = ns.PlanMark(1)
    assert(unit == "target" and guid == current.guid)
    ns.ExpectMark(guid, index)
    assert(ns.IsPending() and not ns.PlanMark(2) and ns.MarkBlock() == "Wait")
    now = now + 2
    local second, _, nextGuid = ns.PlanMark(1)
    assert(second == "nameplate1" and nextGuid ~= guid, "rotate past an unconfirmed attempt")
    assert(ns.PlanMark(1, guid) == "target")
    assert(ns.LoadPreset("Forest patrol"))
    assert(#ns.rows == 1 and ns.rows[1].name == "Timber Wolf")
    assert(not ns.PlanMark(1) and ns.PlanMark(2))
end

function cases.presets_switch_cancels_stale_attempts()
    loginPatrol()
    local mob = spawn(40, "Kobold Miner")
    see("target", mob)
    refresh()
    local _, marker, guid = ns.PlanMark(1)
    local number = ns.rows[1].number
    ns.ExpectMark(guid, marker)
    assert(ns.SavePreset("Reordered", { "Bat", "", "Kobold Miner" }))
    assert(not ns.IsPending() and ns.rows[1].slot == 3 and ns.rows[1].number == number)
    mob.marker = marker
    refresh()
    assert(sounds == 0 and not ns.PlanMark(3))
    assert(ns.SavePreset("Forest", { "Old Bear" }))
    assert(#ns.rows == 0 and not ns.PlanMark())
end

function cases.presets_restricted_names_and_target()
    login()
    assert(ns.SavePreset("Wilds", { "Vile Hound" }))
    local mob = spawn(2836, secret)
    see("target", mob)
    refresh()
    assert(not ns.TargetName() and #ns.rows == 0)
    mob.name = "Vile Hound"
    mob.guid = "Player-1-00000595"
    refresh()
    assert(not ns.TargetName() and #ns.rows == 0)
    mob.guid = "Creature-0-1-0-1-2836-0000000001"
    mob.attackable = false
    refresh()
    assert(not ns.TargetName() and #ns.rows == 0)
    mob.attackable = true
    mob.name = "vile hound"
    refresh()
    assert(ns.TargetName() == "vile hound" and #ns.rows == 1)
end

return cases
