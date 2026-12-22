local cases = {}

local function buttonNamed(label, parent, occurrence)
    occurrence = occurrence or 1
    for _, b in ipairs(frames) do
        if b.kind == "Button" and b.caption and b.caption:GetText() == label and b:IsVisible()
            and (not parent or b:GetParent() == parent) then
            occurrence = occurrence - 1
            if occurrence == 0 then return b end
        end
    end
    error("Missing visible button " .. label)
end

local function press(label, parent, occurrence)
    click(buttonNamed(label, parent, occurrence), true)
end

local function displayedEnemy(index)
    return (_G["TalonquillSlot" .. index].nameLabel:GetText():gsub("\n", " "))
end

function cases.ui_slot_bindings_follow_preset()
    loginPatrol()
    local names = {"Scout", "Thief", "Coyote", "Wild Boar", "Watcher"}
    assert(ns.SavePreset("Highlands", names))
    SlashCmdList.TALONQUILL("")
    assert(not TalonquillPanel:IsShown())
    for index, enemy in ipairs(names) do
        local key = "TalonquillSlot" .. index
        assert(pressBinding(key, true) == 1 and lastMacro == expectedSearch(enemy, index > 1))
        local mob = spawn(4300 + index, enemy)
        see("target", mob)
        assert(pressBinding(key, true, "shift-") == 1 and mob.marker)
        assert(not TalonquillPanel:IsShown(), "hotkey reopened the hidden panel")
    end
    assert(sounds == 5 and unexpectedSetters == 0)
    assert(ns.LoadPreset("Forest patrol"))
    assert(pressBinding("TalonquillSlot1", true) == 1)
    assert(lastMacro == expectedSearch("Kobold Miner", true))
end

function cases.ui_all_binding_targets_and_labels()
    login()
    assert(SLASH_TALONQUILL1 == "/talonquill" and type(SlashCmdList.TALONQUILL) == "function")
    for key in pairs(SlashCmdList) do assert(key == "TALONQUILL", key) end
    for key in pairs(_G) do
        if key:match("^SLASH_") then assert(key == "SLASH_TALONQUILL1", key) end
    end
    for command in pairs(bindingCommands) do
        local id = assert(command:match("^CLICK ([%w_]+):LeftButton$"))
        local frame = assert(_G[id], "missing binding target " .. id)
        assert(frame.registeredClicks.LeftButtonUp)
        assert(frame:GetAttribute("useOnKeyDown") == false)
        assert(frame.template:find("SecureActionButtonTemplate", 1, true))
        assert(type(_G["BINDING_NAME_" .. command]) == "string")
    end
end

function cases.ui_rebind_refreshes_slot_hint()
    loginPatrol()
    assert(TalonquillSlot1.key:GetText() == "Slot 1")
    local command = "CLICK TalonquillSlot1:LeftButton"
    bindings = { [command] = "CTRL-SHIFT-BUTTON4" }
    event("UPDATE_BINDINGS")
    assert(TalonquillSlot1.key:GetText() == "C-S-M4")
    bindings[command] = "F10"
    event("UPDATE_BINDINGS")
    assert(TalonquillSlot1.key:GetText() == "F10")
    bindings[command] = nil
    event("UPDATE_BINDINGS")
    assert(TalonquillSlot1.key:GetText() == "Slot 1")
end

function cases.ui_empty_slot_locked_only_in_combat()
    loginPatrol()
    local blank = TalonquillSlot4
    local normal = blank.action:GetText()
    assert(normal ~= "" and normal ~= "Locked")
    combat = true
    event("PLAYER_REGEN_DISABLED")
    assert(blank.action:GetText() == "Locked")
    assert(pressBinding("TalonquillSlot4", true) == 0 and not TalonquillEnemy4:IsVisible())
    assert(pressBinding("TalonquillSlot1", true) == 1 and lastMacro == expectedSearch("Kobold Miner"))
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(blank.action:GetText() == normal)
    assert(pressBinding("TalonquillSlot4", true) == 0 and TalonquillEnemy4:IsVisible())
end

function cases.ui_reordered_live_badges()
    loginPatrol()
    renderPlates = true
    local miner = spawn(40, "Kobold Miner")
    see("nameplate1", miner)
    see("nameplate2", spawn(5000, "Cave Spider"))
    refresh()
    local number = ns.rows[1].number
    assert(sounds == 1 and ns.rows[1].guid == miner.guid)
    assert(ns.SavePreset("Reassigned", {"Cave Spider", "", "", "", "Kobold Miner"}))
    assert(sounds == 2, "changing slots should only alert for a newly included spawn")
    assert(#ns.rows == 2 and ns.rows[1].slot == 5 and ns.rows[1].number == number)
    assert(ns.rows[2].slot == 1 and ns.rows[2].name == "Cave Spider")
    assert(TalonquillSlot2.add:IsShown() and displayedEnemy(5) == "Kobold Miner")
    assert(ns.LoadPreset("Forest patrol") and #ns.rows == 1)
    assert(ns.rows[1].guid == miner.guid and ns.rows[1].number == number and sounds == 2)
end

function cases.ui_compact_retains_buttons()
    loginPatrol()
    local initialHeight = TalonquillPanel:GetHeight()
    ns.SetCompact(true)
    assert(TalonquillPanel:GetHeight() < initialHeight)
    assert(TalonquillSlot1:IsVisible() and TalonquillSlot5:IsVisible())
    click(TalonquillSlot2, true)
    assert(lastMacro == expectedSearch("Timber Wolf"))
    ns.SetCompact(false)
    assert(TalonquillPanel:GetHeight() == initialHeight)
end

function cases.ui_view_switch_cycles_both_directions_and_preserves_hotkeys()
    loginPatrol()
    local switch, nextEnemy = TalonquillViewButton, buttonNamed("Next enemy")
    assert(switch.registeredClicks.LeftButtonUp and switch.registeredClicks.RightButtonUp)
    local function check(view)
        assert(ns.db.view == view and switch:IsVisible() and switch:IsEnabled(), view)
        assert(nextEnemy:IsVisible() == (view == "watch"))
        assert(TalonquillReport:IsVisible() == (view == "report"))
        assert(TalonquillSlot1:IsVisible() == (view ~= "report"))
        assert(TalonquillSlot1.nameLabel:IsVisible() == (view == "watch" or view == "seals"))
        assert(TalonquillSlot1.miniCount:IsVisible() == (view == "minimal"))
        assert(pressBinding("TalonquillSlot1", true) == 1 and lastMacro == expectedSearch("Kobold Miner"))
    end
    check("watch")
    for _, view in ipairs({"seals","minimal","report","watch"}) do
        click(switch, true)
        check(view)
    end
    for _, view in ipairs({"report","minimal","seals","watch"}) do
        switch:GetScript("OnClick")(switch, "RightButton")
        check(view)
    end
end

function cases.ui_saved_minimal_and_combat_lock()
    TalonquillDB = {view = "minimal", active = "Lake", presets = {Lake = {"Murloc"}}}
    login(true)
    assert(ns.db.view == "minimal" and TalonquillSlot1.miniCount:IsVisible())
    assert(TalonquillPanel:GetWidth() < 300 and TalonquillPanel:GetHeight() < 60)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    assert(not TalonquillViewButton:IsEnabled())
    click(TalonquillViewButton, true)
    SlashCmdList.TALONQUILL("report")
    assert(ns.db.view == "minimal" and not TalonquillReport:IsVisible())
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(TalonquillViewButton:IsEnabled())
    SlashCmdList.TALONQUILL("")
    assert(not TalonquillPanel:IsVisible())
    SlashCmdList.TALONQUILL("watch")
    assert(TalonquillPanel:IsVisible() and ns.db.view == "watch")
end

function cases.ui_existing_character_and_combat_reload()
    combat = true
    loginPatrol()
    assert(ns.activePreset == "Forest patrol" and not TalonquillPanel)
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(TalonquillPanel:IsVisible() and TalonquillSlot3.add:IsShown())
    assert(displayedEnemy(1) == "Kobold Miner")
    assert(not TalonquillSlot1.add:IsShown())
    press("Alerts")
    press("Sound on")
    press("Back")
    assert(not ns.sound and not TalonquillDB.sound)
    press("Muted")
    press("Sound off")
    press("Back")
    assert(ns.sound and TalonquillDB.sound)
end

function cases.ui_sound_muting_and_resume()
    loginPatrol()
    press("Alerts")
    press("Sound on")
    press("Back")
    renderPlates = true
    local mob = spawn(525, "Timber Wolf")
    see("nameplate1", mob)
    see("target", mob)
    refresh()
    click(TalonquillSlot2, true)
    assert(mob.marker and sounds == 0)
    press("Muted")
    press("Sound off")
    press("Back")
    refresh()
    assert(sounds == 0, "unmuting should not replay old alerts")
    see("nameplate2", spawn(40, "Kobold Miner"))
    refresh()
    assert(sounds == 1)
end

local function recordAlerts()
    assert(ns.SetAlertMode("normal"))
    local files, flashes = {}, {}
    function PlaySoundFile(path, channel)
        files[#files + 1] = {path = path, channel = channel}
        return true, #files
    end
    local flash = assert(ns.FlashSeal, "missing raid marker feedback")
    function ns.FlashSeal(slot)
        flashes[#flashes + 1] = slot
        return flash(slot)
    end
    return files, flashes
end

local function checkChime(files)
    assert(#files == 1 and sounds == 0, "play the custom chime once without a fallback sound")
    assert(files[1].path == [[Interface\AddOns\Talonquill\Media\Chime.ogg]])
    assert(files[1].channel == "Master")
end

function cases.ui_badge_chime_then_confirmed_flash()
    loginPatrol()
    local files, flashes = recordAlerts()
    renderPlates = true
    local mob = spawn(525, "Timber Wolf")
    see("nameplate1", mob)
    see("target", mob)
    refresh()
    checkChime(files)
    assert(#flashes == 0, "a local badge alone must not signal a raid marker")
    click(TalonquillSlot2, true)
    assert(mob.marker and #flashes == 1 and flashes[1] == 2)
    local flash = TalonquillSlot2.flash
    assert(flash:IsVisible() and not TalonquillSlot1.flash:IsVisible())
    event("RAID_TARGET_UPDATE")
    for i = 1, 4 do tick() end
    refresh()
    checkChime(files)
    assert(#flashes == 1)
    assert(not flash:IsShown() and not flash:GetScript("OnUpdate"), "flash should stop updating after fading")
end

function cases.ui_chime_waits_for_correct_raid_marker()
    loginPatrol()
    local files, flashes = recordAlerts()
    local mob = spawn(40, "Kobold Miner")
    see("target", mob)
    refresh()
    local _, intended = planned()
    click(TalonquillSlot1, false)
    assert(#files == 0 and #flashes == 0 and not mob.marker)
    mob.marker = intended % 8 + 1
    refresh()
    assert(#files == 0 and #flashes == 0, "another player's marker cannot confirm our request")
    mob.marker = nil
    local _, retry = planned()
    click(TalonquillSlot1, false)
    assert(#files == 0 and #flashes == 0)
    mob.marker = retry
    event("RAID_TARGET_UPDATE")
    tick()
    refresh()
    checkChime(files)
    assert(#flashes == 1 and flashes[1] == 1)
    mob.marker = nil
    refresh()
    click(TalonquillSlot1, true)
    refresh()
    assert(mob.marker and #flashes == 2 and flashes[2] == 1, "a fresh confirmation should flash again")
    checkChime(files)
end

function cases.ui_mute_preserves_confirmation_flash()
    loginPatrol()
    local files, flashes = recordAlerts()
    press("Alerts")
    press("Sound on")
    press("Back")
    renderPlates = true
    see("nameplate1", spawn(40, "Kobold Miner"))
    see("target", spawn(525, "Timber Wolf"))
    refresh()
    assert(#flashes == 0)
    click(TalonquillSlot2, true)
    refresh()
    assert(world.target.marker and #flashes == 1 and flashes[1] == 2)
    assert(#files == 0 and sounds == 0, "mute should silence both file and fallback alerts")
end

function cases.ui_chime_fallback_for_failure_or_error()
    loginPatrol()
    local attempts = 0
    function PlaySoundFile()
        attempts = attempts + 1
        if attempts == 1 then return false end
        error("simulated sound file failure")
    end
    renderPlates = true
    for i = 1, 2 do
        see("nameplate" .. i, spawn(525, "Timber Wolf"))
        refresh()
        refresh()
        assert(attempts == i and sounds == i, "each failed file should produce one fallback alert")
    end
end

function cases.ui_drag_and_combat_release()
    login()
    local panel = TalonquillPanel
    local header = buttonNamed("x"):GetParent()
    function panel:GetCenter() return 800, 540 end
    header:GetScript("OnDragStart")(header)
    combat = true
    event("PLAYER_REGEN_DISABLED")
    header:GetScript("OnDragStop")(header)
    assert(not ns.db.left and not ns.db.top)
    combat = false
    event("PLAYER_REGEN_ENABLED")
    local point, parent, relative, x, y = panel:GetPoint()
    assert(point == "TOPLEFT" and parent == UIParent and relative == "TOPLEFT")
    local factor = panel:GetScale()
    assert(math.abs(x - (800-panel:GetWidth()/2)) < 0.001)
    assert(math.abs(y - (540+panel:GetHeight()/2-UIParent:GetHeight()/factor)) < 0.001)
    assert(math.abs(ns.db.left-x*factor)<0.001 and math.abs(ns.db.top-y*factor)<0.001)
end

function cases.ui_paged_ledger_in_combat()
    loginPatrol()
    for i = 1, 11 do see("nameplate" .. i, spawn(525, "Timber Wolf")) end
    refresh()
    local function currentPage()
        local ids = {}
        for _, b in ipairs(frames) do
            if b.entry and b:IsVisible() then
                assert(b.nameLabel:GetText() == "Timber Wolf")
                ids[b.entry.guid] = true
            end
        end
        return ids
    end
    combat = true
    event("PLAYER_REGEN_DISABLED")
    local first = currentPage()
    assert(first[ns.rows[1].guid] and first[ns.rows[4].guid] and not first[ns.rows[5].guid])
    press(">")
    local second = currentPage()
    assert(second[ns.rows[5].guid] and not second[ns.rows[1].guid])
    press(">")
    assert(currentPage()[ns.rows[11].guid])
    for i = 2, 11 do lose("nameplate" .. i) end
    refresh()
    assert(currentPage()[world.nameplate1.guid], "the current page should clamp after mobs vanish")
    assert(TalonquillPanel:IsVisible() and not ns.db.compact)
end

function cases.ui_hidden_compact_on_reload()
    TalonquillDB = {
        active = "Forest", presets = { Forest = {"Bear", "Scout", "Owl"} },
        sound = false, compact = true, hidden = true, left = 200, top = -120,
    }
    login()
    assert(not TalonquillPanel:IsShown())
    local point, parent, relative, x, y = TalonquillPanel:GetPoint()
    local factor = TalonquillPanel:GetScale()
    assert(point == "TOPLEFT" and parent == UIParent and math.abs(x*factor-200)<0.001 and math.abs(y*factor+120)<0.001)
    assert(pressBinding("TalonquillSlot3", true) == 1 and lastMacro == expectedSearch("Owl"))
    ns.TogglePanel()
    assert(TalonquillPanel:IsShown() and ns.db.compact and ns.sound == false)
    click(TalonquillOwl, true)
    assert(TalonquillPanel:GetHeight() == ns.ui.height and not ns.db.compact)
    assert(buttonNamed("Muted"))
end

function cases.ui_create_edit_copy_and_remove()
    login()
    SlashCmdList.TALONQUILL("presets")
    press("+ New preset")
    TalonquillPresetName:SetText("Mining run")
    for i = 1, 5 do _G["TalonquillEnemy" .. i]:SetText("Cave foe " .. i) end
    press("Save")
    assert(ns.activePreset == "Mining run" and #ns.PresetNames() == 1)
    assert(not ns.db.presets["My watch"], "blank starter should retire after first save")
    for i = 1, 5 do
        assert(displayedEnemy(i) == "Cave foe " .. i)
    end
    ns.EditSlot(2)
    TalonquillPresetName:SetText("Mining route")
    TalonquillEnemy2:SetText("Moss Spider")
    press("Save")
    assert(ns.activePreset == "Mining route" and not ns.db.presets["Mining run"])
    assert(ns.slots[2] == "Moss Spider")
    ns.EditSlot()
    TalonquillEnemy3:SetText("Weaver")
    press("Save copy")
    assert(TalonquillPresetName:HasFocus() and TalonquillPresetName:GetText() == "")
    assert(TalonquillEnemy3:GetText() == "Weaver")
    TalonquillPresetName:SetText("Spider nest")
    press("Save")
    assert(ns.activePreset == "Spider nest" and #ns.PresetNames() == 2)
    assert(ns.db.presets["Mining route"][3] == "Cave foe 3")
    ns.EditSlot()
    press("Delete")
    assert(ns.db.presets["Spider nest"], "first delete click should require confirmation")
    press("Confirm")
    assert(not ns.db.presets["Spider nest"] and #ns.PresetNames() == 1)
end

function cases.ui_copy_with_name_already_entered()
    loginPatrol()
    SlashCmdList.TALONQUILL("edit")
    TalonquillPresetName:SetText("Lower caves")
    TalonquillEnemy1:SetText("Cave Bat")
    press("Save copy")
    assert(not TalonquillPresetName:IsVisible())
    assert(ns.activePreset == "Lower caves" and ns.slots[1] == "Cave Bat")
    assert(ns.db.presets["Forest patrol"][1] == "Kobold Miner")
    assert(#ns.PresetNames() == 2 and displayedEnemy(1) == "Cave Bat")
    ns.EditSlot()
    TalonquillPresetName:SetText("Forest patrol")
    press("Save copy")
    assert(TalonquillPresetName:IsVisible() and ns.activePreset == "Lower caves")
    assert(ns.db.presets["Forest patrol"][1] == "Kobold Miner")
end

function cases.ui_editor_target_clear_and_keyboard()
    loginPatrol()
    press("Presets")
    press("Edit preset")
    local editor = TalonquillEnemy1:GetParent()
    press("Target", editor, 2)
    assert(TalonquillEnemy2:GetText() == "Timber Wolf", "no target should preserve the field")
    local mob = spawn(519, "Fire Beetle")
    see("target", mob)
    press("Target", editor, 5)
    assert(TalonquillEnemy5:GetText() == "Fire Beetle" and ns.slots[5] == "")
    press("x", editor, 2)
    assert(TalonquillEnemy2:GetText() == "" and TalonquillEnemy2:HasFocus())
    local function tab(field)
        field:GetScript("OnTabPressed")(field)
    end
    tab(TalonquillEnemy2)
    assert(TalonquillEnemy3:HasFocus())
    IsShiftKeyDown = function() return true end
    tab(TalonquillEnemy3)
    assert(TalonquillEnemy2:HasFocus())
    press("Save")
    assert(ns.slots[2] == "" and ns.slots[5] == mob.name)
    assert(pressBinding("TalonquillSlot5", true) == 1 and mob.marker)
end

function cases.ui_library_browsing_and_activation()
    loginPatrol()
    for i = 1, 6 do assert(ns.SavePreset("Route " .. i, {"Creature " .. i})) end
    ns.OpenLibrary()
    local library = buttonNamed("Back"):GetParent()
    local function entry(name)
        for _, b in ipairs(frames) do
            if b.preset == name and b:IsVisible() and b:GetParent() == library then return b end
        end
    end
    assert(entry("Route 6").active:IsShown() and not entry("Forest patrol"))
    press("<", library)
    local starter = assert(entry("Forest patrol"))
    assert(not entry("Route 6") and not starter.active:IsShown())
    click(starter, true)
    assert(not library:IsVisible() and ns.activePreset == "Forest patrol")
    assert(pressBinding("TalonquillSlot1", true) == 1 and lastMacro == expectedSearch("Kobold Miner"))
end

function cases.ui_editor_rejects_duplicates_and_restores_after_cancel()
    loginPatrol()
    pressBinding("TalonquillSlot3", true)
    assert(TalonquillEnemy3:IsVisible(), "empty slot key should open the editor")
    TalonquillEnemy3:SetText("Kobold Miner")
    press("Save")
    assert(ns.slots[3] == "" and TalonquillEnemy3:IsVisible())
    TalonquillEnemy3:SetText("Cave Bat")
    press("Cancel")
    assert(ns.slots[3] == "" and not TalonquillEnemy3:IsVisible())
    ns.EditSlot(3)
    assert(TalonquillEnemy3:GetText() == "")
    TalonquillEnemy3:SetText("Cave Bat")
    TalonquillEnemy3:SetFocus()
    combat = true
    event("PLAYER_REGEN_DISABLED")
    assert(not TalonquillEnemy3:HasFocus(), "combat should release keyboard input")
    assert(not TalonquillEnemy3:IsVisible() and TalonquillSlot1:IsVisible(),
        "combat should hide the editor while keeping the hunt controls available")
    assert(ns.slots[3] == "")
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(TalonquillEnemy3:IsVisible() and TalonquillEnemy3:GetText() == "Cave Bat",
        "the editor should return with the unsaved draft after combat")
    press("Save")
    assert(ns.slots[3] == "Cave Bat" and not TalonquillEnemy3:IsVisible())
end

local function visibleText(text)
    for _, f in ipairs(frames) do
        if f.kind == "FontString" and f:IsVisible() and f:GetText() == text then return true end
    end
end

function cases.ui_pursuit_advice_follows_actual_slot_action()
    loginPatrol()
    local one, two = spawn(525, "Timber Wolf"), spawn(525, "Timber Wolf")
    see("nameplate1", one)
    refresh()
    see("nameplate2", two)
    refresh()
    local wanted
    for _, b in ipairs(frames) do
        if b.entry and b.entry.guid == two.guid then wanted = b end
    end
    click(wanted, function() see("target", one) end)
    assert(ns.SlotAction(2) == "Mark" and visibleText("Use Next enemy to reach #2."))
    one.marker = 3
    refresh()
    assert(ns.SlotAction(2) == "Next" and visibleText("Press slot 2 again or use Next enemy to reach #2."))
    combat = true
    refresh()
    assert(visibleText("Combat  ·  Use Next enemy to reach #2."))
end

function cases.ui_target_follows_once_and_fresh_stars_expire()
    loginPatrol()
    for i = 1, 8 do
        see("nameplate" .. i, spawn(525, "Timber Wolf"))
        refresh()
    end
    assert(visibleText("1/2") and TalonquillSlot2.fresh:IsShown())
    see("target", world.nameplate7)
    refresh()
    assert(visibleText("2/2") and visibleText("#7"))
    press("<")
    now = now + 8
    refresh()
    assert(visibleText("1/2") and not TalonquillSlot2.fresh:IsShown())
    see("target", world.nameplate8)
    refresh()
    assert(visibleText("2/2") and visibleText("#8"))
end

function cases.ui_star_requires_a_known_unmarked_spawn()
    loginPatrol()
    local mob = spawn(525, "Timber Wolf", secret)
    see("target", mob)
    refresh()
    local star = TalonquillSlot2.fresh
    assert(not star:IsShown())
    mob.marker = secretNumber
    refresh()
    assert(not star:IsShown())
    mob.marker = nil
    refresh()
    assert(star:IsShown())
    mob.marker = 3
    refresh()
    assert(not star:IsShown())
end

function cases.ui_owl_scale_persistence_and_combat_lock()
    loginPatrol()
    assert(TalonquillPanel:GetScale() == 0.92)
    TalonquillOwl:GetScript("OnMouseWheel")(TalonquillOwl, 1)
    assert(ns.db.scale > 0.92)
    SlashCmdList.TALONQUILL("scale 75")
    assert(ns.db.scale == .75)
    combat = true
    SlashCmdList.TALONQUILL("scale 110")
    assert(ns.db.scale == .75)
    combat = false
    click(TalonquillOwl, true)
    assert(ns.db.compact and TalonquillPanel:GetHeight() <= 170)
    click(TalonquillOwl, true)
    assert(not ns.db.compact and TalonquillPanel:GetHeight() <= 345)
    SlashCmdList.TALONQUILL("reset")
    assert(ns.db.scale == .92)
end

function cases.ui_dial_no_secured_slot_overlaps()
    login()
    ns.SavePreset("Five", {"A","B","C","D","E"})
    for _, compact in ipairs({false,true}) do
        ns.SetCompact(compact)
        local previous = 0
        for i = 1, 5 do
            local b = _G["TalonquillSlot"..i]
            local _, _, _, x, y = b:GetPoint()
            assert(x >= previous)
            previous = x + b:GetWidth()
            assert(-y > 23 and -y + b:GetHeight() <= (compact and 170 or 171))
            local _, _, _, ox, oy = TalonquillOwl:GetPoint()
            assert(x+b:GetWidth() <= ox or x >= ox+TalonquillOwl:GetWidth()
                or -y >= -oy+TalonquillOwl:GetHeight(), "owl overlaps slot "..i)
        end
    end
end

function cases.ui_editor_refuses_dead_sample()
    loginPatrol()
    ns.EditSlot(2)
    local mob = spawn(266, "Dead creature")
    mob.dead = true
    see("target", mob)
    press("Target", TalonquillEditor, 2)
    assert(TalonquillEnemy2:GetText() == "Timber Wolf")
end

function cases.ui_delayed_test_records_fired_profile_and_cancels_on_mute()
    login()
    press("Alerts")
    assert(TalonquillAlerts:IsVisible())
    press("Loud")
    assert(ns.AlertMode() == "loud")
    press("Test in 5s")
    for i=1,10 do tick() end
    press("Sound on")
    assert(not buttonNamed("Test in 5s"):IsEnabled())
    press("Sound off")
    for i=1,14 do tick() end
    assert(sounds == 0, "reenabling audio should not rearm an old test")
    press("Test in 5s")
    for i=1,19 do tick() end
    assert(sounds == 0)
    tick()
    assert(sounds == 1)
    local expected = "Last test  ·  " .. ns.AlertProfile() .. " requested"
    press("Normal")
    assert(visibleText(expected), "result must describe the mode when the timer fired")
end

function cases.ui_test_cancel_button_and_background_warning()
    function GetCVarBool() return false end
    login()
    press("Alerts !")
    assert(visibleText(ns.AlertStatus()))
    press("Test in 5s")
    press("Cancel test")
    for i=1,24 do tick() end
    assert(sounds == 0 and visibleText("Test canceled."))
    combat = true
    event("PLAYER_REGEN_DISABLED")
    assert(not TalonquillAlerts:IsVisible())
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(TalonquillAlerts:IsVisible())
end

function cases.ui_idle_warning_updates_and_combat_toggle_labels()
    local background = true
    function GetCVarBool() return background end
    login()
    assert(buttonNamed("Alerts"))
    background = false
    event("CVAR_UPDATE", "Sound_EnableSoundWhenGameIsInBG")
    assert(buttonNamed("Alerts !"))
    combat = true
    event("PLAYER_REGEN_DISABLED")
    press("Mute")
    assert(not ns.sound)
    press("Unmute")
    assert(ns.sound)
end

function cases.ui_long_sighting_keeps_the_final_word()
    login()
    local name = "Twilight's Hammer Shadowcaster"
    ns.SavePreset("Long names", {name})
    see("target", spawn(20, name))
    refresh()
    for _, b in ipairs(frames) do
        if b.entry and b.entry.guid == world.target.guid then
            assert(b.nameLabel:GetText():match("Shadowcaster$"))
            return
        end
    end
    error("expected sighting")
end

return cases
