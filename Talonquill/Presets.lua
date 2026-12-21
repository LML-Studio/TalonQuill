local addonName, ns = ...

local starterName = "My watch"
local starterSlots = { "", "", "", "", "" }
local fold = strlower or string.lower
local byName = {}

ns.slots = starterSlots
ns.sound = true
ns.activePreset = starterName
ns.presetRevision = 0

local function plainText(value, limit)
    if issecretvalue and issecretvalue(value) then return end
    if type(value) ~= "string" or value:find("[%c|]") then return end
    local text = value:match("^%s*(.-)%s*$")
    if #text > 0 and #text <= limit then return text end
end

-- Only literal NPC names may become part of a secure exact-name search.
function ns.SafeEnemyName(value)
    local name = plainText(value, 100)
    if name and not name:find("[/;%[%]]") then return name end
    return nil
end

local function validateSlots(input)
    if type(input) ~= "table" then return nil, "Enter at least one enemy." end
    local slots, seen = {}, {}
    for i = 1, 5 do
        local value = input[i]
        if value == nil or (type(value) == "string" and value:match("^ *$")) then
            slots[i] = ""
        else
            local name = ns.SafeEnemyName(value)
            if not name then return nil, "Check the name in slot " .. i .. "." end
            local key = fold(name)
            if seen[key] then return nil, "Slots " .. seen[key] .. " and " .. i .. " match." end
            seen[key] = i
            slots[i] = name
        end
    end
    if not next(seen) then return nil, "Enter at least one enemy." end
    return slots
end

function ns.PresetNames()
    local names = {}
    for name in pairs(ns.db.presets) do names[#names + 1] = name end
    table.sort(names, function(a, b) return fold(a) < fold(b) end)
    return names
end

local function activate(name)
    ns.db.active = name
    ns.activePreset = name
    ns.slots = ns.db.presets[name]
    ns.presetRevision = ns.presetRevision + 1
    byName = {}
    for i, enemy in ipairs(ns.slots) do
        if enemy ~= "" then byName[fold(enemy)] = i end
    end
    if ns.SyncActions then ns.SyncActions() end
    if ns.OnPresetChanged then ns.OnPresetChanged() end
    if ns.Refresh then ns.Refresh() end
    return true
end

function ns.MatchSlot(name)
    return name and byName[fold(name)]
end

local combatError = "Change presets after combat."

function ns.SavePreset(name, slots, replaceName)
    if InCombatLockdown() then return nil, combatError end
    name = plainText(name, 48)
    if not name then return nil, "Enter a valid preset name." end
    local presets = ns.db.presets
    if replaceName and not presets[replaceName] then return nil, "Preset no longer exists." end
    for existing in pairs(presets) do
        if existing ~= replaceName and fold(existing) == fold(name) then
            return nil, "That preset name is taken."
        end
    end
    local clean, err = validateSlots(slots)
    if not clean then return nil, err end
    if replaceName and name ~= replaceName then presets[replaceName] = nil end
    if presets[starterName] == starterSlots then presets[starterName] = nil end
    presets[name] = clean
    return activate(name)
end

function ns.LoadPreset(name)
    if InCombatLockdown() then return nil, combatError end
    if not ns.db.presets[name] then return nil, "Preset no longer exists." end
    return activate(name)
end

function ns.DeletePreset(name)
    if InCombatLockdown() then return nil, combatError end
    if not ns.db.presets[name] then return nil, "Preset no longer exists." end
    local names = ns.PresetNames()
    if #names == 1 then return nil, "Keep at least one preset." end
    ns.db.presets[name] = nil
    if name == ns.activePreset then
        return activate(names[1] == name and names[2] or names[1])
    end
    return true
end

function ns.SetSound(enabled)
    ns.sound = enabled == true
    if not ns.sound and ns.CancelAlerts then ns.CancelAlerts() end
    if not ns.sound and ns.CancelTest then ns.CancelTest() end
    ns.db.sound = ns.sound
end

local function initialize()
    local db = type(TalonquillDB) == "table" and TalonquillDB or {}
    local clean, used = {}, {}
    if type(db.presets) == "table" then
        for key, entries in pairs(db.presets) do
            local name = plainText(key, 48)
            local slots = validateSlots(entries)
            if name and slots and not used[fold(name)] then
                clean[name] = slots
                used[fold(name)] = true
            end
        end
    end
    if not next(clean) then clean[starterName] = starterSlots end
    db.presets = clean
    TalonquillDB, ns.db = db, db
    ns.SetSound(db.sound ~= false)
    activate(clean[db.active] and db.active or ns.PresetNames()[1])
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, name)
    if name == addonName and not ns.db then initialize() end
end)
