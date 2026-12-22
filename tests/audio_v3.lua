local cases = {}

local function setup(patrol)
    local state = { files = {}, flashes = 0, stops = {}, cvarWrites = 0 }
    function PlaySoundFile(path, channel)
        assert(channel == "Master")
        local files = state.files
        files[#files + 1] = path:match("(%a+).ogg$")
        return true, #files
    end
    function StopSound(handle, fade)
        assert(fade > 0)
        state.stops[#state.stops + 1] = handle
    end
    function FlashClientIcon(brief)
        assert(brief == true)
        state.flashes = state.flashes + 1
    end
    function GetCVarBool(name)
        assert(name == "Sound_EnableSoundWhenGameIsInBG")
        return state.background
    end
    function SetCVar() state.cvarWrites = state.cvarWrites + 1 end
    C_CVar = {GetCVarBool = GetCVarBool, SetCVar = SetCVar}
    if patrol then loginPatrol() else login() end
    return state
end

local function focus(value)
    for _, frame in ipairs(frames) do
        local cb = frame:GetScript("OnWindowFocusChanged")
        if cb then cb(frame, value); return end
    end
    error("expected the optional focus script to be installed")
end

local function advance(count)
    for i = 1, count or 20 do tick() end
end

function cases.audio_unknown_focus_is_bounded_and_reports_background_setting()
    local state = setup()
    assert(ns.AlertMode() == "auto" and ns.AlertStatus():match("focus unknown"))
    state.background = false
    assert(ns.BackgroundSound() == false and ns.AlertStatus():match("Enable Sound in Background"))
    state.background = true
    assert(ns.BackgroundSound() == true and ns.AlertStatus():match("Background sound on"))
    state.background = secret
    assert(ns.BackgroundSound() == nil and ns.AlertStatus():match("Check Sound in Background"))
    assert(ns.TestAlert())
    advance()
    assert(table.concat(state.files, "/") == "Alarm/Alarm" and state.flashes == 1)
    assert(state.cvarWrites == 0)
end

function cases.audio_focus_foreground_background_and_prompt_return()
    local state = setup()
    focus(true)
    assert(ns.AlertStatus():match("focused") and ns.TestAlert())
    advance()
    assert(#state.files == 1 and state.files[1] == "Chime" and state.flashes == 0)
    focus(false)
    assert(ns.TestAlert())
    advance()
    assert(table.concat(state.files, "/") == "Chime/Alarm/Alarm/Alarm" and state.flashes == 1)
    assert(ns.TestAlert())
    focus(true)
    advance()
    assert(#state.files == 5 and state.stops[1] == 5)
end

local function spot(unit)
    local mob = spawn(525, "Timber Wolf")
    see(unit, mob)
    refresh()
    for _, row in ipairs(ns.rows) do
        if row.guid == mob.guid then ns.Spot(row); return mob end
    end
    error("expected a sighting")
end

function cases.audio_focus_switch_during_foreground_chime()
    local state = setup(true)
    focus(true)
    spot("nameplate1")
    focus(true)
    assert(#state.stops == 0, "duplicate foreground signal interrupted chime")
    now = now + 0.3
    focus(false)
    spot("nameplate2")
    assert(table.concat(state.files, "/") == "Chime/Alarm", "foreground cooldown swallowed a background alert")
    focus(false)
    spot("nameplate3")
    advance()
    assert(table.concat(state.files, "/") == "Chime/Alarm/Alarm/Alarm" and #state.stops == 1)
    assert(state.flashes == 1)
end

function cases.audio_focus_profile_reports_actual_plan()
    setup()
    assert(ns.AlertProfile() == "Focus unknown · 2 calls")
    focus(true)
    assert(ns.AlertProfile() == "Focused · 1 chime")
    focus(false)
    assert(ns.AlertProfile() == "Away · 3 calls")
    ns.SetAlertMode("normal")
    assert(ns.AlertProfile() == "Normal · 1 chime")
    ns.SetAlertMode("loud")
    assert(ns.AlertProfile() == "Loud · 3 calls")
    ns.SetSound(false)
    assert(ns.AlertProfile() == "Muted")
end

function cases.audio_pack_remaining_repeats_end_only_on_known_deaths()
    local state = setup(true)
    ns.SetAlertMode("loud")
    local first, second = spot("nameplate1"), spot("nameplate2")
    first.dead = true
    refresh()
    advance(5)
    assert(#state.files == 2, "a coalesced pack member is still alive")
    second.dead = true
    refresh()
    advance()
    assert(#state.files == 2, "repeats continued after all tracked GUIDs were confirmed dead")
end

function cases.audio_pack_lost_token_reuse_and_test_are_not_deaths()
    local state = setup(true)
    spot("nameplate1")
    lose("nameplate1")
    local replacement = spawn(525, "Timber Wolf")
    replacement.dead = true
    see("nameplate1", replacement)
    refresh()
    advance()
    assert(#state.files == 2, "a recycled token cannot prove a death")
    local mob = spot("nameplate2")
    ns.TestAlert()
    mob.dead = true
    refresh()
    advance()
    assert(#state.files == 5, "a live spawn's death must not cancel a manual test")
end

function cases.audio_last_death_between_polls_prevents_repeat()
    local state = setup(true)
    local mob = spot("nameplate1")
    advance(4)
    mob.dead = true
    -- No unit event or manual refresh. The second call is due before the
    -- next half-second tracking poll.
    advance(1)
    assert(#state.files == 1)
end

function cases.audio_focus_secret_or_invalid_does_not_assume_os_focus()
    local state = setup()
    focus(secret)
    assert(ns.AlertStatus():match("focus unknown"))
    focus("background")
    assert(ns.TestAlert())
    advance()
    assert(#state.files == 2 and state.flashes == 1)
end

function cases.audio_focus_manual_profiles_and_persistence()
    TalonquillDB = {alertMode = "loud"}
    local state = setup()
    assert(ns.AlertMode() == "loud" and not ns.SetAlertMode("wrong"))
    focus(true)
    assert(ns.TestAlert())
    focus(false)
    focus(true)
    advance()
    assert(#state.files == 3)
    assert(ns.SetAlertMode("normal") and ns.db.alertMode == "normal")
    focus(false)
    assert(ns.TestAlert())
    advance()
    assert(#state.files == 4 and state.files[4] == "Chime" and state.flashes == 1)
end

function cases.audio_pack_coalesces_marks_and_refuses_replays()
    local state = setup(true)
    for i = 1, 10 do see("nameplate" .. i, spawn(525, "Timber Wolf")) end
    refresh()
    for _, row in ipairs(ns.rows) do ns.Spot(row) end
    assert(#state.files == 1)
    advance()
    assert(#state.files == 2 and state.flashes == 1)
    for _, row in ipairs(ns.rows) do ns.Spot(row) end
    advance()
    assert(#state.files == 2)
    see("target", spawn(525, "Timber Wolf"))
    refresh()
    for _, row in ipairs(ns.rows) do ns.Spot(row) end
    assert(#state.files == 3 and state.flashes == 2)
end

function cases.audio_mute_cancel_settings_and_zone_changes()
    local state = setup()
    assert(ns.SetAlertMode("loud") and ns.TestAlert())
    ns.SetSound(false)
    assert(not ns.TestAlert())
    advance()
    assert(#state.files == 1 and state.stops[1] == 1)
    ns.SetSound(true)
    assert(ns.TestAlert())
    ns.SetAlertMode("normal")
    advance()
    assert(#state.files == 2)
    ns.SetAlertMode("loud")
    assert(ns.TestAlert())
    event("PLAYER_LEAVING_WORLD")
    advance()
    assert(#state.files == 3)
    assert(ns.TestAlert())
    assert(ns.SavePreset("New zone", {"Fox"}))
    advance()
    assert(#state.files == 4)
end

function cases.audio_file_failure_falls_back_to_native_kit()
    local state = setup()
    PlaySoundFile = function() error("unavailable") end
    C_Sound.PlaySound = function(id, channel)
        assert(id == SOUNDKIT.RAID_WARNING and channel == "Master")
        sounds = sounds + 1
        return true, 100 + sounds
    end
    assert(ns.TestAlert())
    advance()
    assert(sounds == 2 and #state.files == 0)
    C_Sound.PlaySound = function() return false end
    local ok, why = ns.TestAlert()
    assert(not ok and why:match("could not play"))
end

function cases.audio_target_sampling_excludes_corpses()
    login()
    local mob = spawn(525, "Timber Wolf")
    see("target", mob)
    assert(ns.TargetName() == mob.name)
    mob.dead = true
    assert(not ns.TargetName())
    mob.dead = secret
    assert(not ns.TargetName())
end

return cases
