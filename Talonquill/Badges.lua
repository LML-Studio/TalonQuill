local _, ns = ...
local ui = ns.ui
local badges = {} -- The game recycles public nameplate frames.
local generation = 0

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
        and (not canaccessvalue or canaccessvalue(value))
end

local function visiblePlate(unit, guid)
    if ns.Guid(unit) ~= guid or not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit, false)
    if not readable(plate) or type(plate) ~= "table" then return end
    if (canaccesstable and not canaccesstable(plate)) or (issecrettable and issecrettable(plate)) then return end
    local forbidden = plate:IsForbidden()
    if not readable(forbidden) or forbidden then return end
    if plate.HasAccessConstraints then
        local restricted = plate:HasAccessConstraints()
        if not readable(restricted) or restricted then return end
    end
    if plate.IsAnchoringSecret then
        local secret = plate:IsAnchoringSecret()
        if not readable(secret) or secret then return end
    end
    local visible = plate:IsVisible()
    if readable(visible) and visible then return plate end
end

local function createBadge(plate)
    -- Only our own plain frame and its regions receive writes. The plate is an
    -- anchor only, so the badge never becomes part of a native click handler.
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    frame:EnableMouse(false)
    frame:SetFrameStrata("HIGH")
    frame:SetSize(58, 24)
    frame:SetPoint("BOTTOMLEFT", plate, "TOP", 14, 3)

    local edge = ui.box(frame, 10, 2, 48, 20, ui.gold)
    local fill = ui.box(frame, 11, 3, 46, 18, ui.black, 0.98, "BORDER")
    local seal = ui.seal(frame, 1, -3, -2, 28)
    local label = ui.label(frame, "", 23, 0, 34, 24, 14, ui.paper, "bold", "CENTER")
    local jewel = ui.box(frame, -5, 10, 5, 5, ui.gold, 1, "OVERLAY")
    jewel:SetRotation(math.pi / 4)
    return { frame = frame, label = label, seal = seal, edge = edge, fill = fill, jewel = jewel }
end

local function hideBadge(badge)
    if badge.guid then
        badge.frame:Hide()
        badge.guid, badge.unit = nil, nil
    end
end

function ns.UpdateBadges()
    generation = generation + 1
    local current = ns.Guid("target")
    for _, row in ipairs(ns.rows) do
        if row.plateUnit then
            local ok, plate = pcall(visiblePlate, row.plateUnit, row.guid)
            if ok and plate then
                local badge = badges[plate]
                if not badge then
                    local created, result = pcall(createBadge, plate)
                    if created then
                        badge = result
                        badges[plate] = badge
                    end
                end
                if badge then
                    badge.seen = generation
                    if badge.guid ~= row.guid or badge.number ~= row.number or badge.slot ~= row.slot then
                        local text = "#" .. row.number
                        local width = math.max(58, 32 + 9 * #text)
                        ui.sealCell(badge.seal, row.slot)
                        badge.edge:SetWidth(width - 10)
                        badge.fill:SetWidth(width - 12)
                        badge.label:SetWidth(width - 24)
                        badge.label:SetTextColor(unpack(ui.colors[row.slot]))
                        badge.label:SetText(text)
                        badge.frame:SetWidth(width)
                        badge.frame:Show()
                        badge.guid, badge.number, badge.slot = row.guid, row.number, row.slot
                        ns.Spot(row)
                    end
                    local active = current == row.guid
                    badge.jewel:SetShown(active)
                    badge.edge:SetColorTexture(unpack(active and ui.gold or ui.colors[row.slot]))
                    badge.unit = row.plateUnit
                end
            end
        end
    end
    for _, badge in pairs(badges) do
        if badge.seen ~= generation then hideBadge(badge) end
    end
end

-- A nameplate token and its frame can both be reused before the next scan.
local events = CreateFrame("Frame")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:RegisterEvent("PLAYER_LEAVING_WORLD")
events:SetScript("OnEvent", function(_, event, unit)
    for _, badge in pairs(badges) do
        if event == "PLAYER_LEAVING_WORLD" or (readable(unit) and badge.unit == unit) then
            hideBadge(badge)
        end
    end
end)
