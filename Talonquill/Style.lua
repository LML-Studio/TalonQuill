local addon, ns = ...
local ui = { width = 350, height = 343, media = "Interface\\AddOns\\" .. addon .. "\\Media\\" }
ns.ui = ui

local function rgb(hex)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255 }
end

ui.ink, ui.black, ui.well = rgb("081b1d"), rgb("041113"), rgb("0e282a")
ui.rule = rgb("234244")
ui.gold, ui.brass, ui.edge = rgb("ffcf80"), rgb("a17b43"), rgb("66532e")
ui.paper, ui.muted, ui.dim = rgb("fff2d6"), rgb("b6ceca"), rgb("8eaaa8")
ui.live, ui.warn = rgb("80f1c7"), rgb("ffa48c")
ui.colors = { rgb("72edbf"), rgb("ffb755"), rgb("dfaff5"), rgb("ff9481"), rgb("99ddff") }
local fonts = { title = "Marcellus-Regular.ttf", bold = "Outfit-Bold.ttf", body = "Outfit-Medium.ttf" }

function ui.place(frame, parent, x, y, w, h)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    frame:SetSize(w, h)
    return frame
end

function ui.box(parent, x, y, w, h, color, alpha, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    ui.place(t, parent, x, y, w, h)
    t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
    return t
end

function ui.picture(parent, file, x, y, w, h, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    ui.place(t, parent, x, y, w, h)
    t:SetTexture(ui.media .. file .. ".tga")
    return t
end

function ui.sealCell(t, slot)
    local x = ({ 129, 383, 638, 128, 384, 638 })[slot]
    local y = slot <= 3 and 119 or 373
    t:SetTexCoord((x - 114) / 1024, (x + 114) / 1024, (y - 114) / 512, (y + 114) / 512)
end

function ui.seal(parent, slot, x, y, size)
    local t = ui.picture(parent, "Seals", x, y, size, size)
    ui.sealCell(t, slot)
    if parent.CreateMaskTexture and t.AddMaskTexture then
        local mask = parent:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        ui.place(mask, parent, x - 1, y - 1, size + 2, size + 2)
        t:AddMaskTexture(mask)
    end
    return t
end

-- A north star serves as the sighting cue, including on the folded dial.
function ui.spark(parent, x, y, color)
    local f = ui.place(CreateFrame("Frame", nil, parent), parent, x - 6, y - 7, 13, 15)
    ui.box(f, 3, 4, 7, 7, ui.black, 1, "BACKGROUND"):SetRotation(math.pi / 4)
    ui.box(f, 5, 0, 3, 15, ui.black, 0.9, "BACKGROUND")
    ui.box(f, 0, 6, 13, 3, ui.black, 0.9, "BACKGROUND")
    ui.box(f, 6, 0, 1, 15, color, 0.95, "OVERLAY")
    ui.box(f, 0, 7, 13, 1, color, 0.95, "OVERLAY")
    f.jewel = ui.box(f, 3.5, 4.5, 6, 6, color, 1, "OVERLAY")
    f.jewel:SetRotation(math.pi / 4)
    ui.box(f, 5, 6, 3, 3, ui.paper, 1, "OVERLAY"):SetRotation(math.pi / 4)
    return f
end

-- Borderless click zones over a single strip, so only the strip draws a contour.
function ui.inset(b, parent, caption, x, y, w, h, tip, click)
    ui.place(b, parent, x, y, w, h)
    if click then b:SetScript("OnClick", click) end
    b.caption = ui.label(b, caption, 0, 0, w, h, 11, ui.paper, "bold", "CENTER")
    ui.hover(b, tip)
    return b
end

function ui.pageArrows(left, right, page, last)
    left:SetAlpha(page > 1 and 1 or 0.33)
    right:SetAlpha(page < last and 1 or 0.33)
    left:SetEnabled(page > 1)
    right:SetEnabled(page < last)
end

function ui.font(region, size, face)
    local path = ui.media .. fonts[face or "body"]
    -- Preserve native glyph coverage on clients with non-Latin text.
    local locale = GetLocale and GetLocale()
    if locale == "koKR" or locale == "zhCN" or locale == "zhTW" or locale == "ruRU" then
        path = STANDARD_TEXT_FONT
    end
    if not region:SetFont(path, size, "") then region:SetFont(STANDARD_TEXT_FONT, size, "") end
    region:SetShadowColor(0, 0, 0, 0.84)
    region:SetShadowOffset(0.5, -0.8)
end

function ui.label(parent, text, x, y, w, h, size, color, face, align)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ui.place(label, parent, x, y, w, h)
    ui.font(label, size, face)
    label:SetJustifyH(align or "LEFT")
    label:SetJustifyV("MIDDLE")
    label:SetWordWrap(false)
    label:SetTextColor(unpack(color))
    label:SetText(text)
    return label
end

function ui.tip(button, title, detail)
    if not GameTooltip then return end
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(title, 1, 0.85, 0.55)
    if detail then GameTooltip:AddLine(detail, 0.86, 0.94, 0.91, true) end
    GameTooltip:Show()
end

function ui.hover(button, description, texture, offset)
    local y = offset or 0
    local glow = ui.picture(button, texture or "JadeLight", 0, y, button:GetWidth(), button:GetHeight() - y, "HIGHLIGHT")
    if description then
        button:SetScript("OnEnter", function(self)
            if type(description) == "function" then description(self)
            else ui.tip(self, description) end
        end)
        button:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    end
    return glow
end

function ui.styleButton(button, text, parent, x, y, w, h, active, tip)
    ui.place(button, parent, x, y, w, h)
    ui.picture(button, active and "Gold" or "Jade", 0, 0, w, h, "BACKGROUND")
    button.caption = ui.label(button, text, 3, 0, w - 6, h, h <= 25 and 11 or 12, active and ui.black or ui.paper, "bold", "CENTER")
    if active then button.caption:SetShadowColor(0,0,0,0) end
    ui.hover(button, tip)
    return button
end

function ui.button(parent, text, x, y, w, h, action, active, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetScript("OnClick", action)
    return ui.styleButton(b, text, parent, x, y, w, h, active, tip)
end

function ui.wheel(frame, change)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta) change(delta > 0 and -1 or 1) end)
end

function ui.outOfCombat()
    if not InCombatLockdown() then return true end
    print("Talonquill  |cffffcf80Available after combat.|r")
    return false
end
