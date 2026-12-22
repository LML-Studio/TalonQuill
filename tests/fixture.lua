ns, world, frames = {}, {}, {}
sounds, unexpectedSetters, dispatched = 0, 0, 0
now, canMark, combat = 12, true, false
local nextSpawn, timers = 0, {}

-- A sentinel distinct from nil/false. Its metamethods catch common operations
-- that are forbidden on genuinely secret native return values.
local function forbidden() error("script operated on a secret value", 2) end
secret = setmetatable({}, {
    __tostring = forbidden, __concat = forbidden, __lt = forbidden,
    __le = forbidden, __add = forbidden, __index = forbidden,
})
secretNumber = setmetatable({}, getmetatable(secret))
local nativeType = type
function type(value)
    if rawequal(value, secretNumber) then return "number" end
    return nativeType(value)
end
function issecretvalue(value) return rawequal(value, secret) or rawequal(value, secretNumber) end
function canaccessvalue(value) return not issecretvalue(value) end
function canaccesstable(value) return not issecretvalue(value) end
function GetTime() return now end
function GetServerTime() return 1797676800 + math.floor(now) end
function time(t) return t and os.time(t) or GetServerTime() end
function date(format, stamp) return os.date(format, stamp or GetServerTime()) end
function InCombatLockdown() return combat end

function spawn(id, name, marker)
    nextSpawn = nextSpawn + 1
    return {
        guid = string.format("Creature-0-1-0-1-%d-%010x", id, nextSpawn),
        name = name, marker = marker, dead = false, attackable = true,
    }
end
function UnitExists(unit) return world[unit] ~= nil end
function UnitGUID(unit) return world[unit] and world[unit].guid end
function UnitName(unit) return world[unit] and world[unit].name end
function UnitCanAttack(_, unit) return world[unit] and world[unit].attackable end
function UnitIsDeadOrGhost(unit) return world[unit] and world[unit].dead end
UnitIsDead = UnitIsDeadOrGhost
function UnitIsPlayer(unit) return unit == "player" end
function UnitIsUnit(a,b) return world[a] ~= nil and world[a] == world[b] end
function GetRaidTargetIndex(unit) return world[unit] and world[unit].marker end
function GetNextAvailableRaidTargetMarkerIndex(start)
    local used = {}
    for _, mob in pairs(world) do
        if not issecretvalue(mob.marker) and mob.marker and not mob.dead then
            used[mob.marker] = true
        end
    end
    for offset = 0, 7 do
        local index = ((start or 1) + offset - 1) % 8 + 1
        if not used[index] then return index end
    end
    return 0
end
function SetRaidTarget()
    unexpectedSetters = unexpectedSetters + 1
    error("Forbidden direct SetRaidTarget invoked")
end
function CanBeRaidTarget(unit) return world[unit] ~= nil end
function IsInRaid() return raid or false end
function IsInGroup() return raid or party or false end
function UnitIsGroupLeader() return canMark end
function UnitIsGroupAssistant() return false end
function GetNumGroupMembers() return raid and 10 or (party and 2 or 0) end
function GetNumSubgroupMembers() return party and 1 or 0 end
function CanSetRaidTarget() return canMark end
function PlaySound() sounds = sounds + 1; return true end
C_Sound = {PlaySound = PlaySound}
SOUNDKIT = {RAID_WARNING = 8959, READY_CHECK = 8960}
C_NamePlate = {}
function C_NamePlate.GetNamePlates()
    local list = {}
    for unit in pairs(world) do
        if unit:match("^nameplate%d+$") then
            list[#list + 1] = {namePlateUnitToken = unit, UnitFrame = { unit = unit }}
        end
    end
    return list
end

local frameMethods = {}
local function noop() end
for _, method in ipairs({
    "SetJustifyH", "EnableMouseWheel", "SetAllPoints", "SetColorTexture",
    "SetClampedToScreen", "SetMovable", "EnableMouse", "RegisterForDrag",
    "StartMoving", "StopMovingOrSizing", "SetAlpha", "SetJustifyV", "SetTextColor",
    "SetNormalFontObject", "SetHighlightFontObject", "SetFrameStrata",
    "SetTextInsets", "SetAutoFocus", "SetHighlightTexture", "SetPushedTexture",
    "SetWordWrap", "SetNonSpaceWrap", "SetMaxLines", "SetDrawLayer", "SetVertexColor",
    "SetShadowColor", "SetShadowOffset", "SetBlendMode", "AddMaskTexture", "SetFontObject",
    "SetCursorPosition", "HighlightText", "SetSpacing", "SetMaxBytes", "SetMaxLetters",
    "SetHitRectInsets", "SetRotation", "SetDesaturated", "SetScale", "SetClipsChildren",
}) do frameMethods[method] = noop end
function frameMethods:SetText(text)
    if self.text == text then return end
    self.text = text
    if self.kind == "EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, false) end
end
function frameMethods:GetText() return self.text or "" end
function frameMethods:SetFont(file, size) self.font, self.size = file, size; return true end
function frameMethods:GetStringWidth() return #self:GetText() * (self.size or 12) * 0.5 end
local function guardLayout(frame)
    assert(not combat or not frame.protected, "addon changed protected layout during combat")
end
function frameMethods:SetPoint(...) guardLayout(self); self.point = {...} end
function frameMethods:GetPoint() return unpack(self.point or {}) end
function frameMethods:ClearAllPoints() guardLayout(self); self.point = nil end
function frameMethods:SetSize(w, h) guardLayout(self); self.width, self.height = w, h end
function frameMethods:SetWidth(w) guardLayout(self); self.width = w end
function frameMethods:SetHeight(h) guardLayout(self); self.height = h end
function frameMethods:GetWidth() return self.width or 0 end
function frameMethods:GetScale() return self.scale or 1 end
function frameMethods:SetScale(value) guardLayout(self); self.scale = value end
function frameMethods:GetHeight() return self.height or 0 end
function frameMethods:GetFrameLevel() return self.level or 0 end
function frameMethods:SetFrameLevel(level) self.level = level end
function frameMethods:GetParent() return self.parent end
function frameMethods:SetEnabled(enabled) self.enabled = enabled end
function frameMethods:IsEnabled() return self.enabled ~= false end
function frameMethods:GetScript(name) return self.scripts[name] end
function frameMethods:HookScript(name, callback)
    local initial = self.scripts[name]
    self.scripts[name] = function(...)
        if initial then initial(...) end
        callback(...)
    end
end
local focused
function frameMethods:HasFocus() return focused == self end
function frameMethods:ClearFocus()
    if focused ~= self then return end
    focused = nil
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function frameMethods:SetFocus()
    if focused then focused:ClearFocus() end
    focused = self
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function IsShiftKeyDown() return false end
function GetBindingKey(action) return bindings and bindings[action] end
function frameMethods:RegisterForClicks(...)
    self.registeredClicks = {}
    for _, phase in ipairs({...}) do self.registeredClicks[phase] = true end
end
function frameMethods:SetTexture(texture) self.texture = texture end
function frameMethods:SetTexCoord(l, r, t, b) self.coords = {l, r, t, b} end
function frameMethods:SetSpriteSheetCell(index, columns, rows)
    self.cell, self.columns, self.rows = index, columns, rows
end
function SetRaidTargetIconTexture(texture, index)
    texture:SetSpriteSheetCell(index, 4, 4)
end
function frameMethods:SetShown(show)
    guardLayout(self)
    if self.show == show then return end
    self.show = show
    local callback = self.scripts[show and "OnShow" or "OnHide"]
    if callback then callback(self) end
end
function frameMethods:IsVisible()
    return self.show and (not self.parent or self.parent:IsVisible())
end
function frameMethods:IsShown() return self.show end
function frameMethods:Show() self:SetShown(true) end
function frameMethods:Hide() self:SetShown(false) end
function frameMethods:SetAttribute(key, value)
    assert(not combat, "addon changed a secure button in combat")
    self.attrs[key] = value
end
function frameMethods:GetAttribute(key) return self.attrs[key] end
function frameMethods:CreateTexture(name) return CreateFrame("Texture", name, self) end
function frameMethods:CreateMaskTexture(name) return CreateFrame("MaskTexture", name, self) end
function frameMethods:CreateFontString(name) return CreateFrame("FontString", name, self) end
function RegisterStateDriver(frame, _, condition) frame.driver = condition end
SlashCmdList = {}
function CreateFrame(kind, name, parent, template)
    local f = setmetatable({
        name = name, kind = kind, template = template, parent = parent, attrs = {}, show = true,
        scripts = {}, events = {},
    }, {__index = frameMethods})
    if template and template:find("SecureActionButtonTemplate", 1, true) then
        assert(not combat, "addon created a secure button during combat")
        local current = f
        while current and current ~= UIParent do
            current.protected = true
            current = current.parent
        end
    end
    if name then _G[name] = f end
    function f:RegisterEvent(name) self.events[name] = true end
    function f:RegisterUnitEvent(name) self.events[name] = true end
    function f:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = f
    return f
end
UIParent = CreateFrame("Frame")
UIParent:SetSize(1920, 1080)
local livePlates = {}
function C_NamePlate.GetNamePlateForUnit(unit)
    if not renderPlates or not world[unit] or not unit:match("^nameplate%d+$") then return nil end
    local plate = livePlates[unit]
    if not plate then
        plate = {}
        function plate:IsForbidden() return self.forbidden or false end
        function plate:HasAccessConstraints() return self.restricted or false end
        function plate:IsVisible() return not self.hidden end
        livePlates[unit] = plate
    end
    return plate
end
C_Timer = {}
function C_Timer.After(seconds, callback)
    timers[#timers + 1] = {at = now + seconds, run = callback}
end
function event(name, ...)
    for _, f in ipairs(frames) do
        if f.events[name] and f.scripts.OnEvent then f.scripts.OnEvent(f, name, ...) end
    end
end
function tick()
    now = now + .25
    local pending = timers
    timers = {}
    for _, timer in ipairs(pending) do
        if timer.at <= now then timer.run() else timers[#timers + 1] = timer end
    end
    for _, f in ipairs(frames) do
        if f.scripts.OnUpdate and f:IsVisible() then f.scripts.OnUpdate(f, .25) end
    end
end
function see(unit, mob)
    world[unit] = mob
    if unit:match("^nameplate%d+$") then event("NAME_PLATE_UNIT_ADDED", unit) end
end
function lose(unit)
    world[unit] = nil
    if unit:match("^nameplate%d+$") then event("NAME_PLATE_UNIT_REMOVED", unit) end
end
function refresh()
    ns.Refresh()
    assert(unexpectedSetters == 0, "passive refresh called SetRaidTarget")
end
function planned()
    local unit, index, guid = ns.PlanMark()
    assert(unit and world[unit], "a visible unit was expected")
    assert(type(index) == "number" and index > 0 and index <= 8, "a native marker index was expected")
    assert(guid == world[unit].guid, "plan identified the wrong spawn")
    return world[unit], index, guid
end
function confirm(mob, index, guid)
    ns.ExpectMark(guid, index)
    mob.marker = index
    event("RAID_TARGET_UPDATE")
    tick()
    refresh()
end
-- Only tests exercising an existing watch list seed saved slots.
-- login() and every preview use the real blank starter by default.
function loginPatrol()
    assert(TalonquillDB == nil, "a test may supply only one saved fixture")
    TalonquillDB = {
        active = "Forest patrol",
        presets = { ["Forest patrol"] = {"Kobold Miner", "Timber Wolf", "", "", ""} }
    }
    login()
end

function login(isReloadingUi)
    event("ADDON_LOADED", "Talonquill")
    event("PLAYER_LOGIN")
    event("PLAYER_ENTERING_WORLD", not isReloadingUi, isReloadingUi == true)
    tick()
end

function expectedSearch(name, preserve)
    local restore = preserve and "\n/targetlasttarget [dead]" or ""
    return "/targetexact " .. name .. restore .. "\n/cleartarget [dead]"
end

-- The harness dispatches the configured native action only after PreClick and
-- before PostClick, as a real hardware button does. The fixture can delay the
-- server's marker result or withhold it to represent denial.
function click(button, accept, down, keyModifier)
    assert(button, "missing control")
    if keyModifier == nil and combat and button.driver and button.driver:match("%[combat%] hide") then return end
    down = down or false
    if button.scripts.PreClick then button.scripts.PreClick(button, "LeftButton", down) end
    if type(accept) == "function" then accept() end
    local function attribute(name)
        local modifier = keyModifier or ""
        return button:GetAttribute(modifier .. name .. "1") or button:GetAttribute("*" .. name .. "1")
            or button:GetAttribute(modifier .. name .. "*") or button:GetAttribute("*" .. name .. "*")
            or button:GetAttribute(name)
    end
    local action
    if down == (button:GetAttribute("useOnKeyDown") == true) then
        action = attribute("type")
    end
    if action == "raidtarget" then
        assert(button:GetAttribute("action") == "set-unmarked", "click could overwrite a marker")
        local mob, index = world[button:GetAttribute("unit")], button:GetAttribute("marker")
        if accept and mob and mob.marker == nil then mob.marker = index end
        dispatched = dispatched + 1
    elseif action == "macro" then
        lastMacro = attribute("macrotext")
        if lastMacro then dispatched = dispatched + 1 end
    elseif button.scripts.OnClick and not down and button:IsEnabled() then
        button.scripts.OnClick(button, "LeftButton", false)
    end
    if button.scripts.PostClick then button.scripts.PostClick(button, "LeftButton", down) end
end

-- Resolve the same named CLICK entry WoW exposes in Keybindings, and deliver both
-- phases of one keystroke only to buttons registered for that phase.
function pressBinding(frameName, accept, modifier)
    local command = "CLICK " .. frameName .. ":LeftButton"
    assert(bindingCommands[command], "undeclared keybinding: " .. command)
    assert(type(_G["BINDING_NAME_" .. command]) == "string", "missing keybinding label: " .. command)
    local button = assert(_G[frameName], "missing named button: " .. frameName)
    assert(button.template and button.template:find("SecureActionButtonTemplate", 1, true), "insecure keybinding target")
    local before = dispatched
    local clicks = button.registeredClicks or {LeftButtonUp = true}
    -- A named CLICK binding can reach a hidden button on Forever.
    if clicks.LeftButtonDown or clicks.AnyDown then click(button, accept, true, modifier or "") end
    if clicks.LeftButtonUp or clicks.AnyUp then click(button, accept, false, modifier or "") end
    return dispatched - before
end
