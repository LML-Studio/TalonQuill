local _, ns = ...
local ui = ns.ui
local library, editor, nameInput, message, heading, deleteButton, copyButton
local original, confirmDelete
local inputs, entries = {}, {}
local page, pageText = 1, nil
local previousPage, nextPage, suspended
local PAGE = 5

local alerts, status, test, toggle, modes, explanation, result
local testNumber = 0
local descriptions = {
    auto = "One chime in game, three calls away.\nTwo calls if WoW cannot report focus.",
    normal = "One clear chime. Simultaneous sightings\nshare the same sound.",
    loud = "Three alarm calls even with WoW in front.\nNearby arrivals share one alert.",
}

local function showPanel()
    if not TalonquillPanel or not ui.outOfCombat() then return false end
    if not TalonquillPanel:IsShown() then ns.TogglePanel() end
    return true
end

local function pageFrame(name, height)
    local frame = CreateFrame("Frame", name, UIParent)
    frame:SetSize(ui.width, height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    ui.picture(frame, "Vellum", 0, 43, ui.width, height - 43, "BACKGROUND")
    ui.picture(frame, "Wings", 12, 0, 326, 83, "ARTWORK")
    frame:Hide()
    return frame
end

function ns.CloseJournal()
    if not editor then return end
    if editor:IsShown() then ns.BlurEditor(); editor:Hide()
    elseif library:IsShown() then library:Hide()
    elseif alerts:IsShown() then alerts:Hide()
    else return false end
    return true
end

local function showPresets()
    local names = ns.PresetNames()
    local pages = math.max(1, math.ceil(#names / PAGE))
    page = math.max(1, math.min(page, pages))
    pageText:SetText(page .. " / " .. pages)
    ui.pageArrows(previousPage, nextPage, page, pages)
    for i, b in ipairs(entries) do
        local preset = names[(page - 1) * PAGE + i]
        b.preset = preset
        b:SetShown(preset ~= nil)
        if preset then
            b.title:SetText(preset)
            local list = ns.db.presets[preset]
            local enemies = {}
            for slot = 1, 5 do
                b.mini[slot]:SetAlpha(list[slot] ~= "" and 1 or 0.15)
                if list[slot] ~= "" then enemies[#enemies + 1] = list[slot] end
            end
            local width = b.details.GetUnboundedStringWidth or b.details.GetStringWidth
            for n = #enemies, 1, -1 do
                local tail = n < #enemies and ("    +" .. (#enemies - n) .. " more") or ""
                b.details:SetText(table.concat(enemies, "   /   ", 1, n) .. tail)
                if width(b.details) <= 279 then break end
            end
            local active = preset == ns.activePreset
            b.active:SetShown(active)
            b.choose:SetText(active and "Active" or "Load")
            b.choose:SetTextColor(unpack(active and ui.live or ui.gold))
        end
    end
end

local function browse(delta)
    page = page + delta
    showPresets()
end

function ns.OpenLibrary()
    if not showPanel() or editor:IsShown() then return end
    for i, name in ipairs(ns.PresetNames()) do
        if name == ns.activePreset then page = math.ceil(i / PAGE) end
    end
    alerts:Hide()
    showPresets()
    library:Show()
end

local function makeLibrary()
    library = pageFrame("TalonquillLibrary", 397)
    ui.label(library, "Hunt presets", 0, 78, 350, 28, 22, ui.paper, "title", "CENTER")
    ui.button(library, "Back", 23, 341, 71, 27, function() library:Hide() end)
    ui.button(library, "Edit preset", 97, 341, 106, 27, function() ns.EditSlot() end)
    ui.button(library, "+ New preset", 206, 341, 121, 27, function() ns.NewPreset() end, true)
    ui.label(library, "Select a hunt to load it.", 29, 108, 190, 23, 12, ui.muted)
    previousPage = ui.button(library, "<", 230, 107, 26, 24, function() browse(-1) end)
    pageText = ui.label(library, "", 255, 107, 43, 24, 12, ui.paper, "body", "CENTER")
    nextPage = ui.button(library, ">", 298, 107, 26, 24, function() browse(1) end)
    ui.wheel(library, browse)
    for i = 1, PAGE do
        local b = ui.place(CreateFrame("Button", nil, library), library, 14, 134 + (i - 1) * 41, 322, 40)
        entries[i] = b
        ui.picture(b, "Flight", 0, 0, 322, 40, "BACKGROUND")
        b.active = ui.picture(b, "FlightLight", 0, 0, 322, 40, "BORDER")
        b.active:SetVertexColor(unpack(ui.live))
        b.title = ui.label(b, "", 19, 1, 145, 21, 14, ui.paper, "bold")
        b.details = ui.label(b, "", 19, 19, 282, 19, 11, ui.muted)
        b.mini = {}
        for j = 1, 5 do b.mini[j] = ui.seal(b, j, 166 + (j - 1) * 18, 2, 18) end
        b.choose = ui.label(b, "", 256, 1, 46, 21, 11, ui.gold, "bold", "RIGHT")
        b:SetScript("OnClick", function(self)
            if ui.outOfCombat() and ns.LoadPreset(self.preset) then library:Hide() end
        end)
        ui.hover(b, function(self)
            local names = {}
            for j, name in ipairs(ns.db.presets[self.preset]) do
                if name ~= "" then names[#names + 1] = j .. "   " .. name end
            end
            ui.tip(self, self.preset, table.concat(names, "\n"))
        end, "FlightLight")
        ui.wheel(b, browse)
    end
end

function ns.BlurEditor()
    if not editor or not editor:IsShown() then return end
    nameInput:ClearFocus()
    for _, box in ipairs(inputs) do box:ClearFocus() end
end

local function resetDelete()
    confirmDelete = false
    deleteButton.caption:SetText("Delete")
end

-- Only the unprotected journal overlays are hidden. Keep unsaved text, and
-- never give a field keyboard focus automatically when combat ends.
function ns.PauseJournal(inCombat)
    if not editor then return end
    if inCombat then
        ns.BlurEditor()
        if confirmDelete then
            resetDelete()
            message:SetText("")
        end
        suspended = editor:IsShown() and editor or library:IsShown() and library or alerts:IsShown() and alerts or nil
        if suspended then suspended:Hide() end
    elseif suspended then
        suspended:Show()
        suspended = nil
    end
end

local function closeEditor()
    ns.BlurEditor()
    editor:Hide()
end

local function showEditor(name, slot)
    if not showPanel() then return end
    if editor:IsShown() then
        if slot then inputs[slot]:SetFocus() end
        return
    end
    alerts:Hide()
    original = name
    resetDelete()
    library:Hide()
    heading:SetText(name and "Edit preset" or "New preset")
    deleteButton:SetShown(name ~= nil)
    copyButton:SetShown(name ~= nil)
    nameInput:SetText(name or "")
    nameInput:SetCursorPosition(0)
    for i, input in ipairs(inputs) do
        input:SetText(name and ns.slots[i] or "")
        input:SetCursorPosition(0)
    end
    message:SetText("Type an exact name or copy a living target.")
    message:SetTextColor(unpack(ui.muted))
    editor:Show()
    if slot then inputs[slot]:SetFocus()
    elseif not name then nameInput:SetFocus() end
end

function ns.EditSlot(slot) showEditor(ns.activePreset, slot) end
function ns.NewPreset() showEditor(nil) end

local function alert(text)
    message:SetText(text)
    message:SetTextColor(unpack(ui.warn))
end

local function saveAs(replaceName)
    local list = {}
    for i, input in ipairs(inputs) do list[i] = input:GetText() end
    local ok, err = ns.SavePreset(nameInput:GetText(), list, replaceName)
    if ok then closeEditor() else alert(err) end
end

local function copy()
    if nameInput:GetText() ~= original and nameInput:GetText():match("%S") then
        saveAs(nil)
        return
    end
    original = nil
    heading:SetText("Copy preset")
    nameInput:SetText("")
    deleteButton:Hide()
    copyButton:Hide()
    nameInput:SetFocus()
    message:SetTextColor(unpack(ui.muted))
    message:SetText("Choose a new name to save these enemies as a copy.")
end

local function remove()
    if not confirmDelete then
        confirmDelete = true
        deleteButton.caption:SetText("Confirm")
        alert("Delete this saved preset? Press Confirm to remove it.")
        return
    end
    resetDelete()
    local ok, err = ns.DeletePreset(original)
    if ok then closeEditor() else alert(err) end
end

local function field(parent, name, x, y, width, max, order)
    local box = ui.place(CreateFrame("EditBox", name, parent), parent, x, y, width, 28)
    ui.font(box, 13, "body")
    box:SetAutoFocus(false)
    box:SetMaxBytes(max)
    box:SetTextColor(unpack(ui.paper))
    box:SetTextInsets(9, 8, 0, 0)
    box:SetJustifyH("LEFT")
    ui.box(box, 0, 0, width, 28, ui.black)
    local line = ui.box(box, 0, 27, width, 1, ui.rule)
    box:SetScript("OnEditFocusGained", function()
        line:SetColorTexture(unpack(ui.gold))
        if confirmDelete then resetDelete(); message:SetText("") end
    end)
    box:SetScript("OnEditFocusLost", function() line:SetColorTexture(unpack(ui.rule)) end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTabPressed", function()
        local nextField = (order + (IsShiftKeyDown() and -1 or 1)) % 6
        if nextField == 0 then nameInput:SetFocus() else inputs[nextField]:SetFocus() end
    end)
    return box
end

local function makeEditor()
    editor = pageFrame("TalonquillEditor", 397)
    heading = ui.label(editor, "", 0, 78, 350, 28, 22, ui.paper, "title", "CENTER")
    ui.label(editor, "Preset name", 25, 112, 80, 28, 12, ui.gold, "bold")
    nameInput = field(editor, "TalonquillPresetName", 104, 112, 220, 48, 0)
    message = ui.label(editor, "", 22, 141, 306, 30, 12, ui.muted, "body", "CENTER")
    message:SetWordWrap(true)
    for i = 1, 5 do
        local y = 173 + (i - 1) * 33
        ui.seal(editor, i, 18, y - 1, 30)
        ui.label(editor, tostring(i), 49, y, 14, 28, 12, ui.colors[i], "bold", "CENTER")
        local box = field(editor, "TalonquillEnemy" .. i, 66, y, 176, 100, i)
        inputs[i] = box
        ui.button(editor, "Target", 244, y, 61, 28, function()
            local target = ns.TargetName()
            if not target then alert("Select a living, attackable creature."); return end
            resetDelete()
            box:SetText(target)
            box:SetCursorPosition(0)
            message:SetText("Added your target to slot " .. i .. ".")
            message:SetTextColor(unpack(ui.live))
        end, false, "Copy the selected creature's name")
        ui.button(editor, "x", 305, y, 26, 28, function()
            resetDelete()
            box:SetText("")
            box:SetFocus()
            message:SetText("")
        end, false, "Clear slot " .. i)
    end
    deleteButton = ui.button(editor, "Delete", 21, 341, 70, 27, remove)
    deleteButton.caption:SetTextColor(unpack(ui.warn))
    copyButton = ui.button(editor, "Save copy", 91, 341, 85, 27, copy, false, "Save these enemies under a new name")
    ui.button(editor, "Cancel", 178, 341, 70, 27, closeEditor)
    ui.button(editor, "Save", 249, 341, 80, 27, function() saveAs(original) end, true)
end

local function updateAlerts()
    if not alerts then return end
    status:SetText(ns.AlertStatus())
    explanation:SetText(descriptions[ns.AlertMode()])
    test:SetEnabled(ns.sound)
    test:SetAlpha(ns.sound and 1 or 0.48)
    status:SetTextColor(unpack(ns.BackgroundSound() == false and ui.warn or ui.muted))
    toggle.caption:SetText(ns.sound and "Sound on" or "Sound off")
    for mode, b in pairs(modes) do
        b.active:SetShown(mode == ns.AlertMode())
        b.caption:SetTextColor(unpack(mode == ns.AlertMode() and ui.gold or ui.paper))
    end
end

function ns.OpenAlerts()
    if not showPanel() or editor:IsShown() then return end
    library:Hide()
    updateAlerts()
    alerts:Show()
end

function ns.CancelTest()
    testNumber = testNumber + 1
    if test and test.pending then
        test.pending = nil
        test.caption:SetText("Test in 5s")
        result:SetText("Test canceled.")
    end
end

function ns.DelayedTest()
    if not ns.sound then print("Talonquill  ·  Enable sound first."); return end
    if test and test.pending then ns.CancelTest(); return end
    testNumber = testNumber + 1
    local request = testNumber
    print("Talonquill  ·  Switch windows now. Your test will play in five seconds.")
    if test then
        test.pending = true
        test.caption:SetText("Cancel test")
        result:SetText("Switch windows now. Listen in five seconds.")
    end
    C_Timer.After(5, function()
        if request ~= testNumber then return end
        local profile = ns.AlertProfile()
        local ok, reason = ns.TestAlert()
        local summary = ok and ("Last test  ·  " .. profile .. " requested") or reason or "Test unavailable."
        print("Talonquill  ·  " .. summary)
        if test then
            test.pending = nil
            test.caption:SetText("Test in 5s")
            result:SetText(summary)
        end
        updateAlerts()
    end)
end

local function makeAlerts()
    alerts = pageFrame("TalonquillAlerts", 326)
    ui.label(alerts, "Sound alerts", 0, 78, 350, 28, 22, ui.paper, "title", "CENTER")
    modes = {}
    local choices = { {"auto", "Auto"}, {"normal", "Normal"}, {"loud", "Loud"} }
    for i, choice in ipairs(choices) do
        local mode = choice[1]
        local b = ui.button(alerts, choice[2], 28 + (i-1)*99, 111, 96, 28, function()
            ns.SetAlertMode(mode)
            updateAlerts()
        end)
        b.active = ui.picture(b, "JadeLight", 0, 0, 96, 28, "BORDER")
        b.active:SetVertexColor(unpack(ui.gold))
        modes[mode] = b
    end
    status = ui.label(alerts, "", 28, 142, 294, 48, 13, ui.muted, "body", "CENTER")
    status:SetWordWrap(true)
    explanation = ui.label(alerts, "", 18, 190, 314, 40, 12, ui.paper, "body", "CENTER")
    explanation:SetWordWrap(true)
    result = ui.label(alerts, "Switch windows during the countdown to test.", 17, 229, 316, 31, 12, ui.gold, "body", "CENTER")
    result:SetWordWrap(true)
    ui.button(alerts, "Back", 24, 263, 72, 29, function() alerts:Hide() end)
    toggle = ui.button(alerts, "", 98, 263, 108, 29, function()
        ns.SetSound(not ns.sound)
        updateAlerts()
        ns.Render()
    end)
    test = ui.button(alerts, "Test in 5s", 207, 263, 119, 29, ns.DelayedTest, true)
    alerts:SetScript("OnShow", updateAlerts)
    local elapsed = 0
    alerts:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= 0.5 then elapsed = 0; updateAlerts() end
    end)
end

function ns.BuildJournal()
    makeLibrary()
    makeEditor()
    makeAlerts()
end
