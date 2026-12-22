local _, ns = ...
local ui = ns.ui
local WIDTH, HEIGHT, PAGE = ui.width, ui.height, 4
local panel, header, dial, ledger, audio, title, notice, noticeBack, pages, crown
local slots, lines, locked = {}, {}, {}
local previousPage, nextPage, followed, moving
local page, scale = 1, 1
local symbols = { "Moth", "Wolf", "Raven", "Fox", "Stag" }
local top = { 42, 60, 76, 60, 42 }
local wings, smallOwl, cycle, report, returnAfterCombat
local modes = { "watch", "seals", "minimal", "report" }
local viewNames = { watch = "Watch", seals = "Seals", minimal = "Minimal", report = "Loot report" }
local function changePage(delta)
    page = math.max(1, math.min(page + delta, math.ceil(#ns.rows / PAGE)))
    ns.Render()
end

local function describeSlot(button)
    local i = button.huntSlot
    local enemy, key = ns.slots[i], ns.SlotKey(i)
    local bind = key ~= "" and ("Key  " .. key) or ("Keybindings  /  Hunt slot " .. i)
    local tip = "Press to find, mark, then cycle. A star signals a fresh unmarked sighting."
    if enemy == "" then tip = "Choose an enemy in the preset editor." end
    if InCombatLockdown() then tip = enemy == "" and "Add an enemy after combat." or "Find by name. Marking resumes after combat." end
    ui.tip(button, (enemy ~= "" and enemy or "Add enemy") .. "  ·  " .. symbols[i],
        "Slot " .. i .. "    " .. bind .. "\n" .. ns.activePreset .. "\n\n" .. tip)
end

local function fadeFlash(frame)
    local progress = (GetTime() - frame.start) / 0.68
    if progress >= 1 then
        frame:SetScript("OnUpdate", nil)
        frame:Hide()
        return
    end
    frame:SetAlpha((1 - progress) ^ 2)
end

function ns.FlashSeal(slot)
    local b = slots[slot]
    if not b or not b:IsVisible() then return end
    local flash = b.flash
    flash.start = GetTime()
    flash:SetAlpha(1)
    flash:Show()
    flash:SetScript("OnUpdate", fadeFlash)
end

local function buildDial()
    dial = ui.place(CreateFrame("Frame", nil, panel), panel, 0, 0, WIDTH, 169)
    dial:EnableMouse(false)
    for i = 1, 5 do
        local b = ns.CreateSlotButton(dial, i)
        slots[i] = b
        ui.place(b, dial, 8 + (i - 1) * 67, top[i], 66, 91)
        b.back = ui.picture(b, "Quill", 0, 9, 66, 82, "BACKGROUND")
        b.lit = ui.picture(b, "QuillLight", 0, 9, 66, 82, "BORDER")
        b.lit:SetVertexColor(unpack(ui.colors[i]))
        b.art = ui.seal(b, i, 12, 0, 42)
        b.miniSeal = ui.seal(b, i, 3, 0, 34)
        b.miniBack = ui.picture(b, "Jade", 1, 27, 38, 17, "OVERLAY")
        b.miniCount = ui.label(b, "", 1, 27, 38, 17, 11, ui.colors[i], "bold", "CENTER")
        b.fresh = ui.spark(b, 54, 7, ui.colors[i])
        b.left = ui.box(b, 6, 18, 5, 5, ui.gold, 1, "OVERLAY")
        b.right = ui.box(b, 55, 18, 5, 5, ui.gold, 1, "OVERLAY")
        b.left:SetRotation(math.pi / 4)
        b.right:SetRotation(math.pi / 4)
        b.flash = ui.place(CreateFrame("Frame", nil, b), b, 0, 0, 66, 44)
        local flare = ui.seal(b.flash, i, 12, 0, 42)
        flare:SetBlendMode("ADD")
        flare:SetAlpha(0.75)
        ui.spark(b.flash, 15, 7, ui.gold)
        ui.spark(b.flash, 51, 34, ui.gold)
        b.flash:Hide()
        b.add = ui.label(b, "+", 12, -2, 42, 42, 23, ui.paper, "bold", "CENTER")
        b.keyBack = ui.picture(b, "Jade", 9, 32, 48, 15, "OVERLAY")
        b.key = ui.label(b, "", 5, 32, 56, 15, 10, ui.gold, "bold", "CENTER")
        b.nameLabel = ui.label(b, "", 4, 46, 58, 24, 11, ui.paper, "body", "CENTER")
        b.nameLabel:SetWordWrap(true)
        b.nameLabel:SetMaxLines(2)
        b.action = ui.label(b, "", 1, 68, 64, 15, 11, ui.colors[i], "bold", "CENTER")
        b.glow = ui.hover(b, describeSlot, "QuillLight", 9)
    end
end

local function drawMarker(texture, entry)
    if not entry.marked or ns.Guid(entry.unit) ~= entry.guid then return false end
    local index = entry.marker
    if index == nil then
        local ok, native = pcall(GetRaidTargetIndex, entry.unit)
        if not ok or type(native) ~= "number" then return false end
        index = native
    end
    if SetRaidTargetIconTexture then return pcall(SetRaidTargetIconTexture, texture, index) end
    if texture.SetSpriteSheetCell then return pcall(texture.SetSpriteSheetCell, texture, index, 4, 4) end
    return false
end

local function buildLine(i)
    local b = ns.CreateRowButton(ledger)
    lines[i] = b
    local width = 328 - (i - 1) * 10
    local inset = (i - 1) * 5
    ui.place(b, ledger, (WIDTH-width)/2, 27 + (i - 1) * 26, width, 26)
    local face = ui.place(CreateFrame("Frame", nil, ledger), ledger, (WIDTH-width)/2, 27 + (i - 1) * 26, width, 26)
    face:EnableMouse(false)
    face:SetFrameLevel(b:GetFrameLevel())
    if RegisterStateDriver then RegisterStateDriver(b, "visibility", "[combat] hide; show") end
    b.base = ui.picture(face, "Flight", 0, 0, width, 26, "BACKGROUND")
    b.selected = ui.picture(face, "FlightLight", 0, 0, width, 26, "BORDER")
    b.stripe = ui.box(face, 11, 11, 4, 4, ui.gold, 1, "OVERLAY")
    b.stripe:SetRotation(math.pi / 4)
    b.seal = ui.seal(face, 1, 30-inset, 1, 24)
    b.number = ui.label(face, "", 56-inset, 0, 36, 26, 12, ui.gold, "bold")
    b.nameLabel = ui.label(face, "", 94-inset, 0, 134, 26, 12, ui.paper)
    b.state = ui.label(face, "", 230-inset, 0, 51, 26, 11, ui.muted, "bold", "RIGHT")
    b.icon = face:CreateTexture(nil, "ARTWORK")
    ui.place(b.icon, face, 284-inset, 6, 14, 14)
    b.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    b.symbol = ui.label(face, "", 282-inset, 0, 19, 26, 12, ui.dim, "bold", "CENTER")
    ui.wheel(b, changePage)
    ui.hover(b, function(self)
        local row = b.entry
        if not row then return end
        local detail = "Click to select. Repeat to cycle if a namesake is selected."
        if InCombatLockdown() then detail = "Choose this row, then use Next enemy." end
        ui.tip(self, "#" .. row.number .. "  " .. row.name,
            "Slot " .. row.slot .. "  ·  " .. symbols[row.slot] .. "  ·  Seen " ..
            math.max(0, math.floor(GetTime() - row.firstSeen)) .. "s ago\n\n" .. detail)
    end, "FlightLight")
    -- Outside combat disable mouse on unused secure rows. In combat, page
    -- choices use a separate unprotected overlay for pursuit, never new macros.
    b.pick = ui.place(CreateFrame("Button", nil, ledger), ledger, (WIDTH-width)/2, 27 + (i - 1) * 26, width, 26)
    b.pick:SetFrameLevel(b:GetFrameLevel() + 2)
    ui.picture(b.pick, "FlightLight", 0, 0, width, 26, "HIGHLIGHT")
    b.pick:SetScript("OnClick", function() ns.SeekRow(b.entry) end)
    b.pick:SetScript("OnEnter", b:GetScript("OnEnter"))
    b.pick:SetScript("OnLeave", b:GetScript("OnLeave"))
    ui.wheel(b.pick, changePage)
    b.pick:Hide()
end

local function buildLedger()
    ledger = ui.place(CreateFrame("Frame", nil, panel), panel, 0, 171, WIDTH, 158)
    ui.picture(ledger, "Flight", 0, 0, 350, 26, "BACKGROUND")
    ui.inset(ns.CreateNextButton(ledger), ledger, "Next enemy", 15, 0, 89, 26, "Cycle nearby living enemies, including other species")
    title = ui.label(ledger, "", 104, 0, 142, 26, 13, ui.gold, "title", "CENTER")
    previousPage = ui.inset(CreateFrame("Button", nil, ledger), ledger, "<", 244, 0, 25, 26, "Previous sightings", function() changePage(-1) end)
    pages = ui.label(ledger, "", 268, 0, 42, 26, 11, ui.paper, "bold", "CENTER")
    nextPage = ui.inset(CreateFrame("Button", nil, ledger), ledger, ">", 310, 0, 25, 26, "Next sightings", function() changePage(1) end)
    for i = 1, PAGE do buildLine(i) end
    noticeBack = ui.picture(ledger, "Flight", 5, 132, 340, 23, "BACKGROUND")
    notice = ui.label(ledger, "", 14, 132, 322, 23, 11, ui.muted, "body", "CENTER")
    ui.wheel(ledger, changePage)
end

-- Preserve the most distinctive word at small sizes. The tooltip always carries the full name.
local function shorten(label, value, maxWidth)
    local measure = label.GetUnboundedStringWidth or label.GetStringWidth
    label:SetText(value)
    if measure(label) <= maxWidth then return value end
    while value ~= "" do
        local shorter = value:gsub("[^\128-\191][\128-\191]*$", ""):gsub("%s+$", "")
        if shorter == value then shorter = "" end
        value = shorter
        label:SetText(value .. "…")
        if measure(label) <= maxWidth then return value .. "…" end
    end
    return ""
end

local function sealName(label, enemy)
    local prefix, kind = enemy:match("^(.+)%s+(%S+)$")
    kind = kind or enemy
    local measure = label.GetUnboundedStringWidth or label.GetStringWidth
    ui.font(label, 11, "body")
    label:SetText(kind)
    if measure(label) > 58 then ui.font(label, 10, "body") end
    if prefix then prefix = shorten(label, prefix, 58) end
    kind = shorten(label, kind, 58)
    label:SetText(prefix and (prefix .. "\n" .. kind) or kind)
end

local function refreshDial(counts, currentSlot, fresh, combat)
    local unbound = false
    for i, b in ipairs(slots) do
        local enemy, verb, key = ns.slots[i], ns.SlotAction(i), ns.SlotKey(i)
        local blank, chosen = enemy == "", currentSlot == i
        if not blank and key == "" then unbound = true end
        b.key:SetText(key ~= "" and key or ("Slot " .. i))
        b.key:SetTextColor(unpack(key ~= "" and ui.gold or ui.muted))
        b.art:SetVertexColor(blank and 0.31 or 1, blank and 0.36 or 1, blank and 0.39 or 1)
        b.fresh:SetShown(fresh[i] == true)
        local minimal = ns.db.view == "minimal"
        b.miniSeal:SetVertexColor(blank and 0.42 or 1, blank and 0.45 or 1, blank and 0.48 or 1)
        b.miniCount:SetText(blank and (combat and "-" or "+") or (counts[i] > 0 and tostring(counts[i]) or "–"))
        b.miniCount:SetTextColor(unpack(chosen and ui.black or ui.colors[i]))
        if b.chosen ~= chosen then
            b.miniBack:SetTexture(ui.media .. (chosen and "Gold.tga" or "Jade.tga"))
            b.chosen = chosen
        end
        b.left:SetShown(chosen and not minimal)
        b.right:SetShown(chosen and not minimal)
        b.lit:SetShown(chosen and not minimal)
        b.add:SetShown(blank and not combat and not minimal)
        if b.displayed ~= enemy then
            b.displayed = enemy
            if blank then b.nameLabel:SetText(symbols[i]) else sealName(b.nameLabel, enemy) end
        end
        b.nameLabel:SetTextColor(unpack(blank and ui.dim or ui.paper))
        b.action:SetText(blank and (combat and "Locked" or "Add") or (verb .. (counts[i] > 0 and (" · " .. counts[i]) or "")))
        b.action:SetTextColor(unpack(blank and ui.muted or ui.colors[i]))
        b.back:SetAlpha(blank and 0.92 or 1)
    end
    return unbound
end

local function renderLine(b, row, current, wanted, now)
    b.entry = row
    local active = row and row.guid == current
    local seeking = row and row.guid == wanted
    b.selected:SetShown(active == true)
    local combat = InCombatLockdown()
    if not combat then b:EnableMouse(row ~= nil) end
    b.pick:SetShown(combat and row ~= nil or false)
    b.stripe:SetShown(active or seeking or false)
    b.base:SetShown(row ~= nil)
    b.seal:SetShown(row ~= nil)
    b.number:SetText(row and ("#" .. row.number) or "")
    local name = row and row.name or ""
    if b.displayed ~= name then
        b.displayed = name
        b.nameLabel:SetText(name)
        local width = b.nameLabel.GetUnboundedStringWidth or b.nameLabel.GetStringWidth
        local room = b.nameLabel:GetWidth()
        if width(b.nameLabel) > room then
            local prefix, last = name:match("^(.+)%s+(%S+)$")
            if last then
                b.nameLabel:SetText(" " .. last)
                local available = room - width(b.nameLabel) - 1
                if available >= 15 then
                    b.nameLabel:SetText(shorten(b.nameLabel, prefix, available) .. " " .. last)
                else
                    shorten(b.nameLabel, last, room)
                end
            else
                shorten(b.nameLabel, name, room)
            end
        end
    end
    local icon = row and drawMarker(b.icon, row)
    b.icon:SetShown(icon == true)
    local state, symbol = "", ""
    if row then
        ui.sealCell(b.seal, row.slot)
        local color = ui.colors[row.slot]
        b.number:SetTextColor(unpack(color))
        local age = math.max(0, math.floor(now - row.firstSeen))
        if active then state = "Selected"
        elseif seeking then state = "Seeking"
        elseif age < 8 then state = "New"
        elseif age < 60 then state = age .. "s"
        else state = math.floor(age / 60) .. "m" end
        b.state:SetTextColor(unpack((active or seeking or age < 8) and color or ui.dim))
        if not icon then symbol = row.marked and "*" or row.markerKnown and "-" or "?" end
        b.stripe:SetColorTexture(unpack(active and ui.gold or color))
        b.selected:SetVertexColor(unpack(color))
    end
    b.symbol:SetText(symbol)
    b.state:SetText(state)
end

function ns.Render()
    if not panel or not ns.db then return end
    local current, wanted = ns.Guid("target"), ns.Pursuit()
    local currentSlot, selected, desired, fresh = nil, nil, nil, {}
    local now, combat = GetTime(), InCombatLockdown()
    local counts, marked = { 0, 0, 0, 0, 0 }, 0
    for index, row in ipairs(ns.rows) do
        counts[row.slot] = counts[row.slot] + 1
        if row.guid == current then
            currentSlot, selected = row.slot, row
            if followed ~= current then page = math.ceil(index / PAGE) end
        end
        if row.guid == wanted then desired = row end
        if row.marked then marked = marked + 1
        elseif row.markerKnown and now - row.firstSeen < 8 then fresh[row.slot] = true end
    end
    followed = currentSlot and current or nil
    crown.jewel:SetColorTexture(unpack(currentSlot and ui.colors[currentSlot] or ui.live))
    crown:SetAlpha(currentSlot and 1 or 0.36)
    for _, b in pairs(locked) do
        b.caption:SetAlpha(combat and 0.58 or 1)
        b:SetEnabled(not combat)
    end
    local unbound = refreshDial(counts, currentSlot, fresh, combat)
    shorten(title, ns.activePreset, 136)
    local silent = ns.BackgroundSound() == false
    audio.caption:SetText(combat and (ns.sound and "Mute" or "Unmute")
        or not ns.sound and "Muted" or silent and "Alerts !" or "Alerts")
    audio.caption:SetTextColor(unpack((silent or not ns.sound) and ui.warn or ui.paper))
    local total = math.max(1, math.ceil(#ns.rows / PAGE))
    page = math.min(page, total)
    ui.pageArrows(previousPage, nextPage, page, total)
    pages:SetText(page .. "/" .. total)
    local visible = math.max(0, math.min(PAGE, #ns.rows - (page - 1) * PAGE))
    local y = 28 + visible * 26
    if notice.position ~= y then
        notice.position = y
        noticeBack:ClearAllPoints()
        noticeBack:SetPoint("TOPLEFT", ledger, "TOPLEFT", 5, -y)
        notice:ClearAllPoints()
        notice:SetPoint("TOPLEFT", ledger, "TOPLEFT", 14, -y)
    end
    for i, b in ipairs(lines) do renderLine(b, ns.rows[(page - 1) * PAGE + i], current, wanted, now) end
    if desired then
        local verb, nextRow = ns.SlotAction(desired.slot)
        local hint = combat and "Combat  ·  Use Next enemy" or "Use Next enemy"
        if verb == "Next" and nextRow == desired then
            hint = "Press slot " .. desired.slot .. " again or use Next enemy"
        end
        notice:SetText(hint .. " to reach #" .. desired.number .. ".")
    elseif combat then
        notice:SetText("Combat  ·  Find by name or use Next enemy.")
    elseif #ns.rows == 0 then
        notice:SetText(table.concat(ns.slots) == "" and "Click + to add an enemy  ·  Or open Presets"
            or unbound and "Enable enemy nameplates  ·  Tap a seal to search"
            or "Waiting for sightings  ·  Click the owl to fold")
    elseif ns.MarkBlock() then
        notice:SetText(ns.status)
    else
        local hint = "Click the owl to fold"
        if selected then
            local action, key = ns.SlotAction(currentSlot), ns.SlotKey(currentSlot)
            local control = key ~= "" and key or ("slot " .. currentSlot)
            local verb = { Mark = "mark #" .. selected.number, Next = "cycle", Retry = "retry", Rescan = "rescan" }
            hint = verb[action] and ("Press " .. control .. " to " .. verb[action]) or "Mark unavailable"
        end
        notice:SetText(#ns.rows .. " nearby    ·    " .. marked .. " marked    ·    " .. hint)
    end
end

function ns.OnPresetChanged()
    page, followed = 1, nil
    for _, b in ipairs(slots) do
        b.flash:SetScript("OnUpdate", nil)
        b.flash:Hide()
    end
    if panel and not InCombatLockdown() then ns.SetView(ns.db.view) end
end

local function anchor(t, parent, x, y)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

function ns.SetView(view)
    if not panel or not ui.outOfCombat() then return end
    if not viewNames[view] then view = "watch" end
    local mini, finance = view == "minimal", view == "report"
    local full = not mini and not finance
    if not finance then ns.db.huntView = view end
    ns.db.view, ns.db.compact = view, view == "seals"
    local w = finance and report:GetWidth() or mini and 268 or WIDTH
    local h = finance and report:GetHeight() or mini and 46 or view == "seals" and 169 or HEIGHT
    panel:SetSize(w, h)
    wings:SetShown(full)
    header:SetShown(not finance)
    header:SetSize(mini and 37 or 66, mini and 43 or 68)
    anchor(header, panel, mini and 0 or 142, mini and 0 or 5)
    crown:SetShown(full)
    smallOwl:SetShown(mini)
    audio:SetShown(full)
    locked.close:SetShown(full)
    locked.chooser:SetShown(full)
    ledger:SetShown(view == "watch")
    dial:SetShown(not finance)
    anchor(cycle, panel, finance and w-65 or mini and 244 or 25, finance and 16 or mini and 10 or 1)
    for i, dot in ipairs(cycle.dots) do dot:SetAlpha(modes[i] == view and 1 or 0.32) end
    for i, b in ipairs(slots) do
        local short = ns.slots[i] == ""
        local height = short and 66 or 91
        anchor(b, dial, mini and (38+(i-1)*41) or (8+(i-1)*67), mini and 1 or top[i])
        b:SetSize(mini and 40 or 66, mini and 44 or height)
        b.glow:SetHeight(mini and 34 or height - 9)
        b.glow:SetWidth(mini and 40 or 66)
        b.back:SetHeight(height - 9)
        b.lit:SetHeight(height - 9)
        b.back:SetShown(full)
        b.nameLabel:SetShown(full and not short)
        b.key:SetShown(full)
        b.keyBack:SetShown(full)
        b.art:SetShown(full)
        b.action:SetShown(full)
        b.miniSeal:SetShown(mini)
        b.miniBack:SetShown(mini)
        b.miniCount:SetShown(mini)
        anchor(b.fresh,b,mini and 27 or 48,0)
        anchor(b.flash,b,mini and -13 or 0, 0)
        b.action:ClearAllPoints()
        b.action:SetPoint("TOP", b, "TOP", 0, short and -45 or -68)
    end
    report:SetShown(finance)
    ns.Render()
end

function ns.SetCompact(enabled)
    ns.SetView(enabled and "seals" or "watch")
end

function ns.CloseReport()
    if InCombatLockdown() then
        -- Hide only the unprotected report. Restore the secured hunt controls
        -- when both frame size and visibility can be changed safely.
        report:Hide()
        returnAfterCombat = true
        return
    end
    returnAfterCombat = nil
    ns.SetView(ns.db.huntView or "watch")
end

local function nextMode(delta)
    for i, key in ipairs(modes) do
        if ns.db.view == key then return modes[(i-1+delta)%#modes+1] end
    end
    return "watch"
end

local function buildSwitch()
    cycle = ui.button(panel, "", 25, 1, 23, 23, function(_, mouse)
        if IsShiftKeyDown and IsShiftKeyDown() then
            ns.SetView(ns.db.view == "report" and (ns.db.huntView or "watch") or "report")
            return
        end
        ns.SetView(nextMode(mouse == "RightButton" and -1 or 1))
    end, false, function(b)
        ui.tip(b, "View  ·  " .. viewNames[ns.db.view],
            "Click for " .. viewNames[nextMode(1)] .. ". Right-click for " .. viewNames[nextMode(-1)] .. ".\nShift-click to toggle the loot report.\nWatch  /  Seals  /  Minimal  /  Loot report")
    end)
    cycle:SetFrameLevel(panel:GetFrameLevel()+12)
    cycle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cycle.dots = {}
    for i=1,4 do
        local x = (i-1)%2 == 0 and 7 or 13
        local y = i <= 2 and 7 or 13
        cycle.dots[i] = ui.box(cycle,x,y,4,4,ui.gold,1,"OVERLAY")
        cycle.dots[i]:SetRotation(math.pi/4)
    end
    _G.TalonquillViewButton = cycle
    locked.view = cycle
end

function ns.SetScale(value)
    if not panel or not ui.outOfCombat() then return end
    scale = math.max(0.7, math.min(1.2, tonumber(value) or 0.92))
    panel:SetScale(scale)
    ns.db.scale = scale
    panel:ClearAllPoints()
    if type(ns.db.left) == "number" and type(ns.db.top) == "number" then
        panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", ns.db.left / scale, ns.db.top / scale)
    else
        panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -190)
    end
end

local function stopMoving()
    if not moving or InCombatLockdown() then return end
    panel:StopMovingOrSizing()
    moving = false
    local x, y = panel:GetCenter()
    if x and y then
        local factor = panel.GetScale and panel:GetScale() or 1
        ns.db.left = (x - panel:GetWidth() / 2) * factor
        ns.db.top = (y + panel:GetHeight() / 2) * factor - UIParent:GetHeight()
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", ns.db.left / factor, ns.db.top / factor)
    end
end

function ns.WireGrip(grip)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function()
        if not InCombatLockdown() then panel:StartMoving(); moving = true end
    end)
    grip:SetScript("OnDragStop", stopMoving)
    grip:EnableMouseWheel(true)
    grip:SetScript("OnMouseWheel", function(_, delta) ns.SetScale(scale + (delta > 0 and 0.05 or -0.05)) end)
end

local function build()
    if panel or InCombatLockdown() or not ns.db then return end
    panel = CreateFrame("Frame", "TalonquillPanel", UIParent)
    panel:SetSize(WIDTH, HEIGHT)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(false)
    -- Only the owl's head and controls take input. Open wing gaps pass clicks to the world.
    wings = ui.picture(panel, "Wings", 0, 0, WIDTH, 107, "BACKGROUND")
    header = ui.place(CreateFrame("Button", "TalonquillOwl", panel), panel, 142, 5, 66, 68)
    smallOwl = ui.picture(header, "Wings", 0, 3, 37, 36, "ARTWORK")
    smallOwl:SetTexCoord(0.362, 0.638, 0, 1)
    if header.CreateMaskTexture and smallOwl.AddMaskTexture then
        local mask = header:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        ui.place(mask, header, 0, 2, 37, 37)
        smallOwl:AddMaskTexture(mask)
    end
    crown = ui.spark(header, 33, 11, ui.live)
    ns.WireGrip(header)
    header:SetScript("OnClick", function() if not moving then ns.SetCompact(ns.db.view == "watch") end end)
    header:SetScript("OnEnter", function(b)
        ui.tip(b, "Talonquill  ·  " .. ns.activePreset, "Drag to move. Click to fold or expand.\nScroll to resize. Bind Hunt slots under Talonquill.")
    end)
    header:SetScript("OnLeave", function(b) if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end end)
    locked.close = ui.button(header, "x", 161, -5, 22, 21, function() ns.TogglePanel() end, false, "Hide  ·  /talonquill")
    locked.chooser = ui.button(panel, "Presets", 49, 1, 77, 23, ns.OpenLibrary, false,
        function(b) ui.tip(b, ns.activePreset, "Switch, edit or create a hunt preset.") end)
    audio = ui.button(panel, "", 224, 1, 79, 23, function(_, mouse)
        if mouse ~= "RightButton" and not InCombatLockdown() then ns.OpenAlerts(); return end
        ns.SetSound(not ns.sound)
        ns.Render()
    end, false, function(b)
        ui.tip(b, InCombatLockdown() and "Click to toggle sound" or "Sound alerts  ·  Right-click to toggle sound", ns.AlertStatus())
    end)
    audio:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    buildDial()
    buildLedger()
    ns.BuildJournal(panel)
    report = ns.BuildReport(panel)
    buildSwitch()
    ns.SetScale(ns.db.scale)
    ns.SetView(ns.db.view or (ns.db.compact and "seals" or "watch"))
    panel:SetShown(ns.db.hidden ~= true)
end

function ns.TogglePanel()
    if not ui.outOfCombat() then return end
    build()
    if not panel then return end
    if ns.CloseJournal and ns.CloseJournal() then return end
    ns.db.hidden = panel:IsShown()
    panel:SetShown(not ns.db.hidden)
    if panel:IsShown() then ns.Refresh() end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("PLAYER_REGEN_ENABLED")
loader:RegisterEvent("PLAYER_REGEN_DISABLED")
loader:RegisterEvent("CVAR_UPDATE")
loader:SetScript("OnEvent", function(_, event, key)
    if event == "CVAR_UPDATE" then
        if panel and not (issecretvalue and issecretvalue(key)) and type(key) == "string"
            and key:lower() == "sound_enablesoundwhengameisinbg" then ns.Render() end
        return
    end
    build()
    if event == "PLAYER_REGEN_ENABLED" then
        stopMoving()
        ns.PauseJournal(false)
        if returnAfterCombat then ns.CloseReport() end
    end
    if event == "PLAYER_REGEN_DISABLED" then ns.PauseJournal(true) end
    ns.Render()
end)
SLASH_TALONQUILL1 = "/talonquill"
SlashCmdList.TALONQUILL = function(input)
    input = input:lower():match("^%s*(.-)%s*$")
    local size = input:match("^scale%s+(%d+)$")
    if viewNames[input] or input == "view" or input == "loot" then
        if not panel or not ui.outOfCombat() then return end
        if ns.db.hidden then ns.TogglePanel() end
        ns.SetView(input == "view" and nextMode(1) or input == "loot" and "report" or input)
    elseif input == "presets" then ns.OpenLibrary()
    elseif input == "edit" then ns.EditSlot()
    elseif input == "alerts" or input == "sound" then ns.OpenAlerts()
    elseif input == "test" then ns.DelayedTest()
    elseif input == "compact" then ns.SetCompact(not ns.db.compact)
    elseif size then ns.SetScale(tonumber(size)/100)
    elseif input == "reset" and ui.outOfCombat() and ns.db then
        ns.db.left, ns.db.top = nil, nil
        ns.SetScale(0.92)
        if ns.db.hidden then ns.TogglePanel() end
    else ns.TogglePanel() end
end
