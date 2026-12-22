local _, ns = ...
local slotButtons = {}
local pursuit, lastSearch, globalKeysReady

local function command(slot)
    return "CLICK TalonquillSlot" .. slot .. ":LeftButton"
end

BINDING_HEADER_TALONQUILL = "Talonquill"
for i = 1, 5 do
    _G["BINDING_NAME_" .. command(i)] = "Hunt slot " .. i .. " (find, mark, next)"
end
_G["BINDING_NAME_CLICK TalonquillFindOrMark:LeftButton"] = "Find or mark next (all slots)"
_G["BINDING_NAME_CLICK TalonquillMarkNext:LeftButton"] = "Mark next (all slots)"
_G["BINDING_NAME_CLICK TalonquillNextEnemy:LeftButton"] = "Cycle to next enemy"

function ns.SlotKey(slot)
    if not GetBindingKey then return "" end
    local key = GetBindingKey(command(slot))
    if (issecretvalue and issecretvalue(key)) or type(key) ~= "string" then return "" end
    key = key:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-")
    return (key:gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD"):gsub("BUTTON", "M"):gsub("NUMPAD", "N"))
end

local function findRow(guid)
    if not guid then return end
    for _, row in ipairs(ns.rows) do
        if row.guid == guid then return row end
    end
end

function ns.Pursuit()
    if pursuit and (pursuit == ns.Guid("target") or not findRow(pursuit)) then pursuit = nil end
    return pursuit
end

local function nextRow(slot, current, requireMarkable)
    local first, later
    for _, row in ipairs(ns.rows) do
        if row.slot == slot and row ~= current
            and (not requireMarkable or (not row.marked and ns.CanMarkUnit(row.unit))) then
            if not first or (first.marked and not row.marked) then first = row end
            if current and row.number > current.number and (not later or (later.marked and not row.marked)) then
                later = row
            end
        end
    end
    if later and (not later.marked or first.marked) then return later end
    return first
end

-- A slot action and its label share the same decision. Confirm the actual
-- acquired spawn on every press; a name search may land on any namesake.
local function decision(slot)
    if not ns.SafeEnemyName(ns.slots[slot]) then return "Empty" end
    if InCombatLockdown() then return "Find" end
    local current = findRow(ns.Guid("target"))
    if current and current.slot ~= slot then current = nil end
    local blocked = ns.MarkBlock()
    if blocked == "Wait" then return "Wait" end
    if current and not current.marked then
        if blocked then return blocked end
        if current.retry or not ns.CanMarkUnit("target") then
            -- Don't spend every press on a silently refused mark. Prefer a
            -- different eligible namesake, with an explicit retry if alone.
            local alternate = nextRow(slot, current, true)
            if alternate then return "Next", alternate end
            if not ns.CanMarkUnit("target") then return "Locked" end
            return "Retry", current
        end
        return "Mark", current
    end
    local desired = findRow(ns.Pursuit())
    if desired and desired.slot == slot then return "Next", desired end
    local candidate = nextRow(slot, current)
    if current and candidate then return "Next", candidate end
    if current then return "Rescan", current end
    return "Find", candidate
end

function ns.SlotAction(slot)
    return decision(slot)
end

local function secureButton(parent, name)
    local button = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    return button
end

local function macro(button, text)
    button:SetAttribute("unit", nil)
    -- [nodead] before a name tests the old target. Check the actual result
    -- inside the same secure click instead, including on the combat bindings.
    button:SetAttribute("macrotext", text and (text .. "\n/cleartarget [dead]") or nil)
    button:SetAttribute("type", text and "macro" or nil)
end

local function exact(name, immediate)
    local safe = ns.SafeEnemyName(name)
    if not safe then return end
    local text = "/targetexact " .. safe
    -- Only a fresh out-of-combat press can verify a live previous target.
    -- A static macro must never resurrect an unrelated target from history.
    if immediate and ns.Guid("target") then
        local ok, dead = pcall(UnitIsDeadOrGhost, "target")
        if ok and not (issecretvalue and issecretvalue(dead))
            and (not canaccessvalue or canaccessvalue(dead)) and dead == false then
            text = text .. "\n/targetlasttarget [dead]"
        end
    end
    return text
end

local function armMark(button, slot, targetGUID)
    local unit, index, guid = ns.PlanMark(slot, targetGUID)
    if not unit or not index or not guid or ns.Guid(unit) ~= guid then return end
    if targetGUID and (guid ~= targetGUID or ns.Guid("target") ~= targetGUID) then return end
    button:SetAttribute("unit", unit)
    button:SetAttribute("marker", index)
    ns.ExpectMark(guid, index)
    button:SetAttribute("type", "raidtarget")
end

local function verifiedAlias(guid)
    for _, unit in ipairs({"focus", "mouseover", "pettarget", "targettarget"}) do
        if ns.Guid(unit) == guid then return unit end
    end
    local raid = IsInRaid()
    local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i .. "target"
        if ns.Guid(unit) == guid then return unit end
    end
end

local function selectRow(button, row, cycle)
    local alias = verifiedAlias(row.guid)
    pursuit = row.guid
    if alias then
        macro(button, "/target [nocombat,@" .. alias .. ",harm,nodead]")
    elseif cycle then
        -- Forever cannot select an arbitrary nameplate token by GUID. One
        -- native Tab step may visit other species; only a verified match can mark.
        macro(button, "/targetenemy [nocombat]")
    else
        macro(button, exact(row.name, true))
    end
end

local function prepareSlot(button)
    local slot = button.huntSlot
    ns.Refresh()
    local action, row = decision(slot)
    if action == "Empty" then
        button.editRequested = true
    elseif action == "Mark" or action == "Retry" then
        pursuit = nil
        armMark(button, slot, row.guid)
    elseif action == "Next" then
        selectRow(button, row, true)
    elseif action == "Find" or action == "Rescan" then
        pursuit = nil
        if row and row.guid ~= ns.Guid("target") then
            selectRow(button, row, false)
        else
            macro(button, exact(row and row.name or ns.slots[slot], true))
        end
    end
end

-- Slot buttons rest on a static, preset-specific exact search during combat.
-- All mark attributes are armed and disarmed around a single real release.
local function restore(button)
    local slot = button.huntSlot
    macro(button, slot and exact(ns.slots[slot]) or nil)
end

local function dynamicButton(parent, name, prepare)
    local button = secureButton(parent, name)
    button:SetAttribute("action", "set-unmarked")
    button:SetScript("PreClick", function(self, mouse, down)
        if mouse ~= "LeftButton" or down or InCombatLockdown() then return end
        self:SetAttribute("type", nil)
        prepare(self)
    end)
    button:SetScript("PostClick", function(self, mouse, down)
        if mouse ~= "LeftButton" or down then return end
        if not InCombatLockdown() then
            restore(self)
            if self.editRequested and ns.EditSlot then ns.EditSlot(self.huntSlot) end
        end
        self.editRequested = nil
        ns.Refresh()
    end)
    return button
end

function ns.CreateSlotButton(parent, slot)
    local button = dynamicButton(parent, "TalonquillSlot" .. slot, prepareSlot)
    button.huntSlot = slot
    slotButtons[slot] = button
    restore(button)
    return button
end

function ns.SyncActions()
    pursuit, lastSearch = nil, 0
    if InCombatLockdown() then return end
    for _, button in pairs(slotButtons) do restore(button) end
end

function ns.SeekRow(row)
    pursuit = row and row.guid
    ns.Refresh()
end

function ns.CreateRowButton(parent)
    local button = secureButton(parent)
    button:SetScript("PreClick", function(self, mouse, down)
        if mouse ~= "LeftButton" or down then return end
        local selected = self.entry
        if InCombatLockdown() then
            pursuit = selected and selected.guid
            return
        end
        macro(self, nil)
        if not selected then return end
        ns.Refresh()
        local row = findRow(selected.guid)
        if not row or row.guid == ns.Guid("target") then
            pursuit = nil
            return
        end
        selectRow(self, row, ns.Pursuit() == row.guid)
    end)
    button:SetScript("PostClick", function(self)
        if not InCombatLockdown() then macro(self, nil) end
        ns.Refresh()
    end)
    return button
end

local function staticButton(parent, name, text)
    local button = secureButton(parent, name)
    macro(button, text)
    button:SetScript("PostClick", ns.Refresh)
    return button
end

function ns.CreateNextButton(parent)
    return staticButton(parent, nil, "/targetenemy")
end

-- The two general hunt bindings operate on the current preset.
local function prepareAny(button)
    armMark(button)
    if button:GetAttribute("type") or not button.findWhenMarked or ns.IsPending() then return end
    for _, row in ipairs(ns.rows) do
        if not row.marked then return end
    end
    for offset = 1, 5 do
        local slot = ((lastSearch or 0) + offset - 1) % 5 + 1
        local text = exact(ns.slots[slot], true)
        if text then
            lastSearch = slot
            macro(button, text)
            return
        end
    end
end

local function createGlobalKeys()
    if globalKeysReady or InCombatLockdown() then return end
    local all = dynamicButton(UIParent, "TalonquillFindOrMark", prepareAny)
    all.findWhenMarked = true
    local mark = dynamicButton(UIParent, "TalonquillMarkNext", prepareAny)
    local nextEnemy = staticButton(UIParent, "TalonquillNextEnemy", "/targetenemy")
    for _, button in ipairs({all, mark, nextEnemy}) do button:EnableMouse(false) end
    globalKeysReady = true
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("UPDATE_BINDINGS")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        pursuit, lastSearch = nil, 0
    elseif event == "UPDATE_BINDINGS" then
        if ns.Render and ns.db then ns.Render() end
    else
        createGlobalKeys()
    end
end)
