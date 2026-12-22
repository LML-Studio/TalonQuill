local addon, ns = ...
local chime = "Interface\\AddOns\\" .. addon .. "\\Media\\Chime.ogg"
local alarm = "Interface\\AddOns\\" .. addon .. "\\Media\\Alarm.ogg"

local plates, history = {}, {}
local nextNumber, lastPrune = 0, 0
local lastAttempt, unconfirmed, presetRevision = {}, {}, 0
local pending, scheduled, polling
local markBlock, availableIcon
ns.rows = {}

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
        and (not canaccessvalue or canaccessvalue(value))
end

local function public(api, ...)
    if type(api) ~= "function" then return nil end
    local ok, value = pcall(api, ...)
    if ok and readable(value) then return value end
    return nil
end

function ns.Guid(unit)
    local guid = public(UnitGUID, unit)
    if type(guid) == "string" then return guid end
end

local function creatureID(guid)
    if not guid then return end
    local id = guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    return tonumber(id)
end

function ns.TargetName()
    if not creatureID(ns.Guid("target")) or public(UnitCanAttack, "player", "target") ~= true then return end
    if public(UnitIsDeadOrGhost, "target") ~= false then return end
    return ns.SafeEnemyName(public(UnitName, "target"))
end

local function markState(unit)
    local ok, value = pcall(GetRaidTargetIndex, unit)
    if not ok then return false, nil, nil end
    if type(value) == "nil" then return true, false, nil end
    if readable(value) then
        if value == 0 then return true, false, nil end
        if type(value) == "number" and value >= 1 and value <= 8 then
            return true, true, value
        end
    elseif type(value) == "number" then
        -- This optional API result is a number when marked. Its icon ID can be private.
        return true, true, nil
    end
    return false, nil, nil
end

-- A burst belongs to a pack, not to each individual plate in the pack.
-- No game settings are changed. Never infer OS focus from the focus unit,
-- mouse position, AFK status, frame rate or the Alt key.
local focused, playing, livePack
local generation, quietUntil, flashAfter = 0, 0, 0
local modes = { auto = true, normal = true, loud = true }

function ns.AlertMode()
    local mode = ns.db and ns.db.alertMode
    return modes[mode] and mode or "auto"
end

function ns.CancelAlerts()
    generation = generation + 1
    if playing and GetTime() < quietUntil then
        public(StopSound or (C_Sound and C_Sound.StopSound), playing, 70)
    end
    playing, quietUntil, livePack = nil, 0, nil
end

function ns.SetAlertMode(mode)
    if not ns.db or not modes[mode] then return false end
    if mode ~= ns.AlertMode() then ns.CancelAlerts() end
    ns.db.alertMode = mode
    return true
end

local function onFocus(_, value)
    -- Only a real boolean from a supported handler may switch Auto profiles.
    if not readable(value) or type(value) ~= "boolean" then
        focused = nil
        return
    end
    if value ~= focused and ns.AlertMode() == "auto" and (value or focused == true) then
        -- A foreground chime must never consume the first background sighting.
        ns.CancelAlerts()
        if not value then flashAfter = 0 end
    end
    focused = value
end

local function alertPlan(mode)
    if mode == "normal" then return 1, "Normal · 1 chime" end
    if mode == "loud" then return 3, "Loud · 3 calls" end
    if focused == nil then return 2, "Focus unknown · 2 calls" end
    if focused then return 1, "Focused · 1 chime" end
    return 3, "Away · 3 calls"
end

function ns.AlertProfile()
    if not ns.sound then return "Muted" end
    local _, label = alertPlan(ns.AlertMode())
    return label
end

function ns.BackgroundSound()
    local value = public((C_CVar and C_CVar.GetCVarBool) or GetCVarBool, "Sound_EnableSoundWhenGameIsInBG")
    if type(value) == "boolean" then return value end
end

function ns.AlertStatus()
    local mode = ns.AlertMode()
    local message
    if not ns.sound then message = "Alerts muted."
    elseif mode == "normal" then message = "Normal · one clear chime."
    elseif mode == "loud" then message = "Loud · three alarm calls."
    elseif focused == nil then message = "Auto · focus unknown. Two alarm calls."
    elseif focused then message = "Auto · focused. One chime."
    else message = "Auto · in background. Three alarm calls." end
    local background = ns.BackgroundSound()
    if background == false then return message .. " Enable Sound in Background in WoW." end
    return message .. (background and " Background sound on." or " Check Sound in Background in WoW.")
end

local function play(api, source)
    if type(api) ~= "function" then return false end
    local ok, success, handle = pcall(api, source, "Master")
    if not ok or not readable(success) or success ~= true then return false end
    if readable(handle) and type(handle) == "number" and handle > 0 then playing = handle end
    return true
end

local function ring(strong)
    playing = nil
    local file = PlaySoundFile or (C_Sound and C_Sound.PlaySoundFile)
    if play(file, strong and alarm or chime) then return true, true end
    local ok = play((C_Sound and C_Sound.PlaySound) or PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    -- A fallback with no handle is fire-and-forget. Let the next spawn retry
    -- the custom file instead of scheduling multiple uncontrollable repeats.
    return ok, playing ~= nil
end

local function alert(row)
    if not ns.sound then return false, "Alerts muted." end
    local now = GetTime()
    if now < quietUntil then
        if row and livePack then livePack[row.guid] = row.unit end
        return true
    end
    local mode = ns.AlertMode()
    local count = alertPlan(mode)
    local strong = count > 1
    livePack = strong and row and { [row.guid] = row.unit } or nil
    if strong and now >= flashAfter then
        public(FlashClientIcon, true)
        flashAfter = now + 3
    end
    generation = generation + 1
    local token = generation
    local function pulse(repeatCall)
        if generation ~= token or not ns.sound or mode ~= ns.AlertMode() then return false end
        if strong and mode == "auto" and focused then return false end
        if repeatCall and livePack then
            -- A unit can die between polls. Losing or reusing its token is
            -- not proof of a death. Only check this short-lived pack.
            for guid, unit in pairs(livePack) do
                if ns.Guid(unit) == guid and public(UnitIsDeadOrGhost, unit) == true then
                    livePack[guid] = nil
                end
            end
            if not next(livePack) then ns.CancelAlerts(); return false end
        end
        local ok, managed = ring(strong)
        if not managed then livePack = nil; return ok end
        count = count - 1
        quietUntil = GetTime() + (count > 0 and 1.4 or strong and 0.99 or 0.76)
        if count > 0 then C_Timer.After(1.2, function() pulse(true) end)
        else livePack = nil end
        return ok
    end
    if pulse() then return true end
    return false, "WoW could not play the alert."
end

function ns.TestAlert()
    ns.CancelAlerts()
    return alert()
end

function ns.Spot(row)
    local known = history[row.guid]
    if not known or known.alerted then return end
    known.alerted = true
    alert(row)
end

local function observe(unit, plate, now, seen, rows)
    local guid = ns.Guid(unit)
    local npcID = creatureID(guid)
    if not npcID or seen[guid] then return end
    local name = ns.SafeEnemyName(public(UnitName, unit))
    local slot = ns.MatchSlot(name, npcID)
    if not slot then return end
    if ns.RememberMob then ns.RememberMob(guid, name, slot) end
    local dead = public(UnitIsDeadOrGhost, unit)
    if dead == true then
        if livePack and livePack[guid] then
            livePack[guid] = nil
            if not next(livePack) then ns.CancelAlerts() end
        end
        history[guid] = nil
        if unconfirmed[slot] == guid then unconfirmed[slot] = nil end
        if pending and pending.guid == guid then pending = nil end
        return
    end
    if dead ~= false or public(UnitCanAttack, "player", unit) ~= true then return end
    local record = history[guid]
    if not record then
        nextNumber = nextNumber + 1
        record = { number = nextNumber, firstSeen = now }
        history[guid] = record
    end
    record.seen = now
    local known, marked, marker = markState(unit)
    if marked and unconfirmed[slot] == guid then unconfirmed[slot] = nil end
    local row = {
        guid = guid, slot = slot, name = name or ns.slots[slot], firstSeen = record.firstSeen,
        unit = unit, plateUnit = plate, number = record.number,
        markerKnown = known, marked = marked, marker = marker, retry = unconfirmed[slot] == guid,
    }
    seen[guid] = true
    rows[#rows + 1] = row
    if pending and pending.guid == guid and marked then
        if marker == pending.index or (not marker and pending.wasUnmarked) then
            if ns.FlashSeal then ns.FlashSeal(row.slot) end
            ns.Spot(row)
        end
        pending = nil
    end
end

local function mayMark()
    local raid = public(IsInRaid)
    return raid == false or (raid == true and (
        public(UnitIsGroupLeader, "player") == true or public(UnitIsGroupAssistant, "player") == true
        or public(IsEveryoneAssistant) == true))
end

local function nextIcon()
    -- The native allocator accounts for icons on other units, including those off screen.
    local index = public(GetNextAvailableRaidTargetMarkerIndex, 1, false, true, true)
    if type(index) == "number" and index >= 0 and index <= 8 and index % 1 == 0 then return index end
end

local function poll()
    polling = false
    ns.Refresh()
end

function ns.IsPending()
    return pending ~= nil
end

function ns.MarkBlock()
    return markBlock
end

function ns.CanMarkUnit(unit)
    return not CanBeRaidTarget or public(CanBeRaidTarget, unit) == true
end

local function updateStatus(rows)
    markBlock, availableIcon = nil, nil
    if InCombatLockdown() then
        markBlock = "Combat"
        return "Local badges active during combat"
    end
    if pending then
        markBlock = "Wait"
        return "Waiting for marker confirmation"
    end
    if #rows == 0 then return "Watching for your targets" end
    if not mayMark() then
        markBlock = "Locked"
        return "Raid icons need a leader or assistant"
    end
    for _, row in ipairs(rows) do
        if not row.marked then
            availableIcon = nextIcon()
            if availableIcon == 0 then
                markBlock = "Full"
                return "All eight raid icons are in use"
            end
            if not availableIcon then
                markBlock = "Locked"
                return "Free raid icons cannot be checked"
            end
            return "Ready to mark"
        end
    end
    return "All nearby targets marked"
end

function ns.Refresh()
    if not ns.db then return end
    if presetRevision ~= ns.presetRevision then
        ns.CancelAlerts()
        pending, lastAttempt, unconfirmed, presetRevision = nil, {}, {}, ns.presetRevision
    end
    local now = GetTime()
    if pending and now >= pending.deadline then
        unconfirmed[pending.slot] = pending.guid
        pending = nil
    end
    local seen, rows = {}, {}
    for unit in pairs(plates) do observe(unit, unit, now, seen, rows) end
    observe("target", nil, now, seen, rows)
    observe("mouseover", nil, now, seen, rows)
    table.sort(rows, function(a, b) return a.number < b.number end)
    ns.rows = rows
    if now - lastPrune > 60 then
        for guid, record in pairs(history) do
            if now - record.seen > 1800 then history[guid] = nil end
        end
        lastPrune = now
    end
    ns.status = updateStatus(rows)
    if ns.UpdateBadges then ns.UpdateBadges() end
    if ns.Render then ns.Render() end
    -- Catch deaths, mouseover loss and delayed server confirmations between events.
    if (#rows > 0 or pending) and not polling then
        polling = true
        C_Timer.After(0.5, poll)
    end
end

function ns.PlanMark(slot, requiredGuid)
    ns.Refresh()
    if InCombatLockdown() or markBlock or not availableIcon then return end
    local target, mouseover = ns.Guid("target"), ns.Guid("mouseover")
    local cursor = lastAttempt[slot or 0] or 0
    local first, firstUnit, following, followingUnit
    for _, row in ipairs(ns.rows) do
        if not row.marked and (not slot or row.slot == slot) and (not requiredGuid or row.guid == requiredGuid) then
            local unit = row.unit
            if row.guid == target then unit = "target"
            elseif row.guid == mouseover then unit = "mouseover" end
            if ns.CanMarkUnit(unit) then
                if unit == "target" and row.number ~= cursor then return unit, availableIcon, row.guid end
                if not following and row.number > cursor then following, followingUnit = row, unit end
                if not first then first, firstUnit = row, unit end
            end
        end
    end
    if following then return followingUnit, availableIcon, following.guid end
    if first then return firstUnit, availableIcon, first.guid end
end

function ns.ExpectMark(guid, index)
    for _, row in ipairs(ns.rows) do
        if row.guid == guid then
            lastAttempt[0], lastAttempt[row.slot] = row.number, row.number
            unconfirmed[row.slot] = nil
            pending = { guid = guid, slot = row.slot, index = index, deadline = GetTime() + 1.5,
                wasUnmarked = row.markerKnown and not row.marked }
            return
        end
    end
end

local function queue()
    if scheduled then return end
    scheduled = true
    C_Timer.After(0, function()
        scheduled = false
        ns.Refresh()
    end)
end

local events = CreateFrame("Frame")
-- The script name exists in the Forever client. Expose it only when an
-- ordinary addon-owned frame supports it. The default remains "unknown".
if public(events.HasScript, events, "OnWindowFocusChanged") == true then
    pcall(events.SetScript, events, "OnWindowFocusChanged", onFocus)
end
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
    "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "RAID_TARGET_UPDATE",
    "GROUP_ROSTER_UPDATE", "UNIT_FLAGS", "UNIT_NAME_UPDATE", "UNIT_FACTION",
    "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LEAVING_WORLD" then
        if ns.CancelTest then ns.CancelTest() end
        ns.CancelAlerts()
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        plates, history, pending = {}, {}, nil
        nextNumber, lastAttempt, unconfirmed = 0, {}, {}
        -- Also pick up plates that were already present when the UI loaded.
        for i = 1, 40 do
            local token = "nameplate" .. i
            if public(UnitExists, token) then plates[token] = true end
        end
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        if not readable(unit) or type(unit) ~= "string" or not unit:match("^nameplate%d+$") then return end
        plates[unit] = event == "NAME_PLATE_UNIT_ADDED" or nil
    elseif event:match("^UNIT_") then
        if not readable(unit) or not unit or not (plates[unit] or unit == "target" or unit == "mouseover") then return end
    end
    queue()
end)
