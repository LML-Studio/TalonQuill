local cases = {}

function cases.distinct_spawns_and_aliases()
    loginPatrol()
    local first = spawn(40, "Kobold Miner")
    local second = spawn(40, "Kobold Miner")
    local wolf = spawn(525, "Timber Wolf")
    see("nameplate1", first)
    see("target", first)
    see("mouseover", wolf)
    see("nameplate2", second)
    see("nameplate3", spawn(12, "Kobold Miner Apprentice"))
    local corpse = spawn(40, "Kobold Miner")
    corpse.dead = true
    see("nameplate4", corpse)
    local friendly = spawn(525, "Timber Wolf")
    friendly.attackable = false
    see("nameplate5", friendly)
    refresh()
    assert(#ns.rows == 3, "expected three living hostile spawns, one row per GUID")
    local found = {}
    for _, row in ipairs(ns.rows) do
        assert(not found[row.guid] and ns.Guid(row.unit) == row.guid)
        found[row.guid] = true
    end
    assert(found[first.guid] and found[second.guid] and found[wolf.guid])
    assert(sounds == 0)
end

function cases.uses_localized_name_only_if_watched()
    loginPatrol()
    see("target", spawn(525, "Oger A"))
    see("mouseover", spawn(40, "Oger B"))
    refresh()
    assert(#ns.rows == 0, "NPC IDs alone must not silently expand the watch list")
    assert(ns.SavePreset("Rocks", {"Oger A", "Oger B"}))
    refresh()
    assert(#ns.rows == 2, "configured localized names should match")
end

function cases.marks_next_and_preserves_existing_icons()
    loginPatrol()
    local marked = spawn(40, "Kobold Miner", 1)
    local unmarked = spawn(525, "Timber Wolf")
    see("nameplate1", marked)
    see("nameplate2", unmarked)
    see("nameplate3", spawn(80, "Cave Bat", 2))
    see("party1", spawn(81, "Party member", 3))
    refresh()
    assert(sounds == 0)
    local mob, index, guid = planned()
    assert(mob == unmarked and index > 3)
    confirm(mob, index, guid)
    assert(sounds == 1, "one confirmed newly applied marker should chime")
    assert(marked.marker == 1 and not ns.PlanMark())
    for _ = 1, 4 do event("RAID_TARGET_UPDATE"); tick(); refresh() end
    assert(sounds == 1, "duplicate events should be silent")
end

function cases.delayed_confirmation_and_refusal()
    loginPatrol()
    local mob = spawn(40, "Kobold Miner")
    see("nameplate1", mob)
    refresh()
    local _, index, guid = planned()
    ns.ExpectMark(guid, index)
    event("RAID_TARGET_UPDATE")
    refresh()
    assert(sounds == 0, "a failed or unconfirmed action must be silent")
    tick()
    mob.marker = index
    refresh()
    assert(sounds == 1, "confirmation on a later refresh should chime")

    local other = spawn(525, "Timber Wolf")
    see("target", other)
    refresh()
    local _, nextIndex, nextGuid = planned()
    ns.ExpectMark(nextGuid, nextIndex)
    other.marker = (nextIndex % 8) + 1
    refresh()
    assert(sounds == 1, "a different marker than requested must be silent")
end

function cases.permission_and_capacity()
    loginPatrol()
    see("target", spawn(525, "Timber Wolf"))
    raid, canMark = true, false
    refresh()
    assert(not ns.PlanMark(), "unpromoted raid member should not plan a mark")
    raid, canMark = false, true
    for i = 1, 8 do see("nameplate" .. i, spawn(82, "Other mob", i)) end
    refresh()
    assert(not ns.PlanMark(), "all eight icons in use")
    for i = 1, 8 do assert(world["nameplate" .. i].marker == i) end
    lose("nameplate6")
    refresh()
    local _, index = planned()
    assert(index == 6 and sounds == 0, "reuse the native available icon")
end

function cases.recycled_token_and_respawn()
    loginPatrol()
    local original = spawn(40, "Kobold Miner")
    see("nameplate1", original)
    refresh()
    local _, index, guid = planned()
    ns.ExpectMark(guid, index)
    original.dead = true
    refresh()
    assert(#ns.rows == 0, "a corpse must leave the living roster")
    lose("nameplate1")
    local new = spawn(40, "Kobold Miner", index)
    see("nameplate1", new)
    tick()
    refresh()
    assert(#ns.rows == 1 and ns.rows[1].guid == new.guid)
    assert(sounds == 0, "old intent must not ring when the token is recycled")
    new.marker = nil
    refresh()
    local mob2, index2, guid2 = planned()
    confirm(mob2, index2, guid2)
    assert(sounds == 1)
    lose("nameplate1")
    tick()
    refresh()
    assert(#ns.rows == 0)
end

function cases.restricted_and_unavailable_returns()
    loginPatrol()
    local hiddenID = spawn(525, "Timber Wolf")
    hiddenID.guid = secret
    see("target", hiddenID)
    local hiddenDeath = spawn(40, "Kobold Miner")
    hiddenDeath.dead = secret
    see("mouseover", hiddenDeath)
    local hiddenReaction = spawn(525, "Timber Wolf")
    hiddenReaction.attackable = secret
    see("nameplate1", hiddenReaction)
    refresh()
    assert(#ns.rows == 0, "unknown identity/liveness/hostility must not be admitted")
    local hiddenMark = spawn(525, "Timber Wolf", secret)
    see("nameplate2", hiddenMark)
    refresh()
    assert(#ns.rows == 1 and ns.rows[1].markerKnown == false)
    ns.ExpectMark(hiddenMark.guid, 3)
    event("RAID_TARGET_UPDATE")
    refresh()
    assert(sounds == 0, "a restricted marker cannot confirm success")
end

function cases.secure_mark_button()
    loginPatrol()
    see("nameplate1", spawn(525, "Timber Wolf", 4))
    local intended = spawn(40, "Kobold Miner")
    see("nameplate2", intended)
    refresh()
    click(TalonquillMarkNext, true)
    tick()
    refresh()
    assert(intended.marker and intended.marker ~= 4 and sounds == 1)
    assert(world.nameplate1.marker == 4, "existing marker changed")
    click(TalonquillMarkNext, true)
    assert(sounds == 1, "a second click should skip marked mobs")
    combat = true
    event("PLAYER_REGEN_DISABLED")
    see("nameplate3", spawn(40, "Kobold Miner"))
    refresh()
    click(TalonquillMarkNext, true)
    assert(not world.nameplate3.marker and sounds == 1, "combat must not replay previous action")
    combat = false
    event("PLAYER_REGEN_ENABLED")
    click(TalonquillMarkNext, true)
    tick()
    refresh()
    assert(world.nameplate3.marker and sounds == 2, "action should resume after combat")
end

function cases.panel_rows_and_search_buttons()
    loginPatrol()
    local mob = spawn(40, "Kobold Miner")
    see("nameplate1", mob)
    refresh()
    local selected
    for _, frame in ipairs(frames) do
        if frame.entry and frame.entry.guid == mob.guid then selected = frame end
    end
    assert(selected and TalonquillSlot1 and TalonquillSlot2)
    click(selected, true)
    assert(lastMacro and lastMacro:find("Kobold Miner", 1, true), "row failed to search for its mob")
    lastMacro = nil
    ns.SyncActions()
    click(TalonquillSlot1, true)
    assert(lastMacro and lastMacro:find("/targetexact", 1, true) and lastMacro:find("Kobold Miner", 1, true))
    click(TalonquillNextEnemy, true)
    assert(lastMacro and lastMacro:find("/targetenemy", 1, true))
end

function cases.panel_duplicate_selection_and_stale_row()
    loginPatrol()
    local wanted = spawn(525, "Timber Wolf")
    local other = spawn(525, "Timber Wolf")
    see("nameplate1", wanted)
    see("nameplate2", other)
    refresh()
    local button
    for _, frame in ipairs(frames) do
        if frame.entry and frame.entry.guid == wanted.guid then button = frame end
    end
    assert(button)
    click(button, true)
    assert(lastMacro and lastMacro:find("Timber Wolf", 1, true))
    see("target", other) -- Exact-name targeting selected the other Wolf first.
    click(button, true)
    assert(lastMacro and lastMacro:find("/targetenemy", 1, true), "repeat click should cycle")
    see("focus", wanted)
    click(button, true)
    assert(lastMacro and lastMacro:find("@focus", 1, true), "verified unit alias should select the intended spawn")
    lose("focus")
    lose("nameplate1") -- Recycle the selected row's unit just before a refresh.
    see("nameplate1", spawn(12, "Cave Bat"))
    lastMacro = nil
    click(button, true)
    assert(lastMacro == nil, "stale row dispatched a target action")
end

function cases.panel_combat_pursuit()
    loginPatrol()
    local wanted = spawn(525, "Timber Wolf")
    local other = spawn(525, "Timber Wolf")
    see("nameplate1", wanted)
    see("nameplate2", other)
    see("target", other)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    refresh()
    local wantedButton
    for _, frame in ipairs(frames) do
        if frame.entry and frame.entry.guid == wanted.guid then wantedButton = frame end
    end
    assert(wantedButton)
    assert(wantedButton.pick:IsVisible(), "combat should expose the non-secure pursuit control")
    click(wantedButton.pick, true)
    assert(not lastMacro, "combat row must not prepare a dynamic macro")
    assert(ns.Pursuit() == wanted.guid and wantedButton.state.text == "Seeking")
    click(TalonquillNextEnemy, true)
    assert(lastMacro == "/targetenemy\n/cleartarget [dead]" and ns.Pursuit() == wanted.guid, "cycling must retain pursuit of the selected GUID")
    see("target", wanted)
    refresh()
    assert(not ns.Pursuit() and wantedButton.selected:IsShown() and wantedButton.state.text == "Selected",
        "arriving at the desired spawn should end pursuit and highlight the actual target")
end

function cases.panel_native_and_fallback_icons()
    loginPatrol()
    local mob = spawn(40, "Kobold Miner", secretNumber)
    see("target", mob)
    refresh()
    local button
    for _, frame in ipairs(frames) do
        if frame.entry and frame.entry.guid == mob.guid then button = frame end
    end
    assert(button and button.icon:IsShown())
    assert(rawequal(button.icon.cell, secretNumber), "native helper should receive opaque marker intact")
    assert(ns.rows[1].marker == nil and ns.rows[1].marked and sounds == 0)
    assert(not ns.PlanMark(), "an existing opaque marker should be skipped")
    SetRaidTargetIconTexture = nil
    mob.marker = 5
    refresh()
    assert(button.icon.cell == 5 and button.icon.columns == 4 and button.icon.rows == 4)
    button.icon.SetSpriteSheetCell = false
    mob.marker = 8
    refresh()
    assert(not button.icon:IsShown() and button.symbol.text == "*", "show the marked state when neither native icon helper exists")
end

function cases.secure_external_marker_race()
    loginPatrol()
    local mob = spawn(40, "Kobold Miner")
    see("target", mob)
    refresh()
    click(TalonquillMarkNext, function() mob.marker = 8 end)
    tick()
    refresh()
    assert(mob.marker == 8 and sounds == 0, "set-unmarked should preserve a concurrent group marker")
end

function cases.badges_alert_once_per_spawn_and_recycle()
    loginPatrol()
    renderPlates = true
    local original = spawn(40, "Kobold Miner")
    see("nameplate1", original)
    see("target", original)
    refresh()
    assert(sounds == 1, "the new local badge should chime once")
    click(TalonquillMarkNext, true)
    tick()
    refresh()
    assert(original.marker and sounds == 1, "native confirmation should not repeat a local alert")
    lose("nameplate1")
    lose("target")
    refresh()
    see("nameplate1", original)
    refresh()
    assert(sounds == 1, "a temporary disappearance is not a new spawn")
    original.dead = true
    refresh()
    lose("nameplate1")
    local replacement = spawn(525, "Timber Wolf")
    see("nameplate1", replacement)
    refresh()
    assert(sounds == 2 and #ns.rows == 1 and ns.rows[1].guid == replacement.guid)
end

function cases.badges_combat_and_capacity()
    loginPatrol()
    renderPlates, combat = true, true
    event("PLAYER_REGEN_DISABLED")
    for i = 1, 10 do
        local raidIcon = i <= 8 and i or nil
        see("nameplate" .. i, spawn(525, "Timber Wolf", raidIcon))
    end
    refresh()
    assert(#ns.rows == 10 and sounds == 10, "all ten visible spawns should receive a local badge in combat")
    assert(not ns.PlanMark(), "shared marker action is unavailable in combat")
    local numbers = {}
    for _, row in ipairs(ns.rows) do
        assert(not numbers[row.number], "each visible spawn needs a distinct badge")
        numbers[row.number] = true
    end
    tick()
    refresh()
    assert(sounds == 10)
end

function cases.badges_require_visible_permitted_plate()
    loginPatrol()
    renderPlates = true
    for i = 1, 3 do see("nameplate" .. i, spawn(525, "Timber Wolf")) end
    C_NamePlate.GetNamePlateForUnit("nameplate1").forbidden = true
    C_NamePlate.GetNamePlateForUnit("nameplate2").restricted = true
    C_NamePlate.GetNamePlateForUnit("nameplate3").hidden = true
    see("mouseover", spawn(40, "Kobold Miner"))
    refresh()
    assert(#ns.rows == 4 and sounds == 0, "a missing, hidden, or restricted plate cannot yield a local badge")
    C_NamePlate.GetNamePlateForUnit("nameplate3").hidden = false
    refresh()
    assert(sounds == 1, "newly visible public plate should receive its badge and chime")
end

local function hidePanel()
    SlashCmdList.TALONQUILL("")
    assert(not TalonquillPanel:IsShown(), "the list must be hidden for this keyboard test")
end

function cases.binding_find_or_mark_hidden_panel()
    loginPatrol()
    hidePanel()
    local key = "TalonquillFindOrMark"
    assert(pressBinding(key, true) == 1 and lastMacro == expectedSearch("Kobold Miner"))
    local firstSearch = lastMacro
    assert(pressBinding(key, true, "shift-") == 1 and lastMacro ~= firstSearch, "empty scans should alternate the two exact names")
    local searches = firstSearch .. "\n" .. lastMacro
    assert(searches:find("Kobold Miner", 1, true) and searches:find("Timber Wolf", 1, true))

    local marked = spawn(40, "Kobold Miner", 7)
    local first = spawn(525, "Timber Wolf")
    local second = spawn(525, "Timber Wolf")
    see("nameplate1", marked)
    see("nameplate2", first)
    see("nameplate3", second)
    refresh()
    assert(pressBinding(key, true) == 1)
    assert((first.marker ~= nil) ~= (second.marker ~= nil), "one press should mark exactly one spawn")
    assert(pressBinding(key, true, "ctrl-") == 1 and first.marker and second.marker)
    assert(marked.marker == 7 and first.marker ~= second.marker and sounds == 2)
    lastMacro = nil
    assert(pressBinding(key, true) == 1 and lastMacro and lastMacro:find("/targetexact", 1, true),
        "after the group is marked, the same key should look for another mob")
end

function cases.binding_direct_actions_and_combat()
    loginPatrol()
    hidePanel()
    local miner = spawn(40, "Kobold Miner")
    see("target", miner)
    refresh()
    assert(pressBinding("TalonquillMarkNext", true, "shift-") == 1 and miner.marker)
    assert(pressBinding("TalonquillMarkNext", true) == 0 and sounds == 1)
    local wolf = spawn(525, "Timber Wolf")
    see("nameplate1", wolf)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    refresh()
    assert(pressBinding("TalonquillFindOrMark", true) == 0)
    assert(pressBinding("TalonquillMarkNext", true) == 0 and not wolf.marker)
    for _, pair in ipairs({
        {"TalonquillSlot1", expectedSearch("Kobold Miner")},
        {"TalonquillSlot2", expectedSearch("Timber Wolf")},
        {"TalonquillNextEnemy", "/targetenemy\n/cleartarget [dead]"},
    }) do
        lastMacro = nil
        assert(pressBinding(pair[1], true, "ctrl-") == 1 and lastMacro == pair[2], "wrong action for " .. pair[1])
    end
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(pressBinding("TalonquillFindOrMark", true) == 1 and wolf.marker)
    assert(not TalonquillPanel:IsShown() and sounds == 2)
end

function cases.binding_find_or_mark_waits_without_changing_target()
    loginPatrol()
    local key = "TalonquillFindOrMark"
    local unmarked = spawn(40, "Kobold Miner")
    see("target", unmarked)
    raid, canMark = true, false
    refresh()
    assert(pressBinding(key, true) == 0, "permission failure should leave the target alone")
    raid, canMark = false, true
    for i = 1, 8 do see("nameplate" .. i, spawn(41, "Cave Bat", i)) end
    refresh()
    assert(pressBinding(key, true) == 0, "full markers should leave the target alone")
    lose("nameplate5")
    assert(pressBinding(key, false) == 1 and not unmarked.marker)
    assert(pressBinding(key, true) == 0 and not lastMacro, "an outstanding mark should not start a name search")
    assert(sounds == 0)
end

return cases
