-- Focused assertions for open issues. Each uses a fresh synthetic character.
-- Run by name with python tests/run.py --probe NAME. A failure reproduces the issue.
local probes = {}

local function editorButton(caption)
    for _, f in ipairs(frames) do
        if f.kind == "Button" and f.parent == TalonquillEditor and f:IsVisible()
            and f.caption and f.caption:GetText() == caption then return f end
    end
end

function probes.delete_intent()
    loginPatrol()
    assert(ns.SavePreset("Hills", {"Coyote"}))
    SlashCmdList.TALONQUILL("edit")
    click(assert(editorButton("Delete")), true)
    assert(editorButton("Confirm"))
    assert(not ns.TargetName())
    click(assert(editorButton("Target")), true)
    -- The target error replaced the deletion prompt. A fresh first click
    -- on the same control should only ask for confirmation again.
    local control = assert(editorButton("Delete") or editorButton("Confirm"))
    click(control, true)
    assert(ns.db.presets.Hills, "Hills was deleted after the target error replaced the prompt")
    assert(editorButton("Confirm"), "the first delete click should ask again")
end

function probes.source_seal()
    login()
    assert(ns.SavePreset("Forest", {"timber wolf"}))
    see("target", spawn(11, "Timber Wolf"))
    refresh()
    local observed = assert(ns.rows[1])
    assert(observed.slot == 1)
    assert(ns.RecordLoot(observed.name, nil, nil, 0, 100))
    SlashCmdList.TALONQUILL("report")
    tick()
    for _, f in ipairs(frames) do
        if f.parent == TalonquillReport and f.bar and f:IsVisible() and f.entry then
            assert(f.entry.name == observed.name and f.entry.cash == 100)
            local expected = {}
            function expected:SetTexCoord(...) self.coords = {...} end
            ns.ui.sealCell(expected, observed.slot)
            for i, value in ipairs(expected.coords) do
                assert(f.seal.coords[i] == value,
                    "the report uses a different seal from the matching watch slot")
            end
            return
        end
    end
    error("no visible source row")
end

function probes.partial_bin()
    loginPatrol()
    assert(ns.RecordLoot("Timber Wolf", nil, nil, 0, 100))
    now = now + 60
    SlashCmdList.TALONQUILL("report")
    local count = 0
    assert(ns.Elapsed("session") == 60)
    for _, b in ipairs(frames) do
        if b.parent == TalonquillReport and b.finish and b:IsVisible() then
            count = count + 1
            local finish = math.min(b.finish, ns.Elapsed("session"))
            local to = ("%02d:%02d:%02d"):format(math.floor(finish/3600), math.floor(finish/60)%60, finish%60)
            local summary = ("%s to %s, width %.1f"):format(b.title, to, b:GetWidth())
            print(summary)
            assert(b.title ~= to or b:GetWidth() < 1, "zero-duration chart interval: " .. summary)
        end
    end
    assert(count > 0, "the one-minute hunt should still render")
    assert(ns.LootReport().cash == 100)
end

function probes.first_away(startFocused)
    local calls, stops = 0, 0
    function PlaySoundFile()
        calls = calls + 1
        return true, calls
    end
    function StopSound() stops = stops + 1 end
    local function focus(value)
        for _, frame in ipairs(frames) do
            local callback = frame:GetScript("OnWindowFocusChanged")
            if callback then callback(frame, value); return end
        end
        error("no focus listener")
    end
    local function spot(unit)
        local mob = spawn(1, "Timber Wolf")
        see(unit, mob)
        refresh()
        for _, row in ipairs(ns.rows) do
            if row.guid == mob.guid then ns.Spot(row); return end
        end
        error("spawn not observed")
    end
    loginPatrol()
    if startFocused then focus(true) end
    spot("nameplate1")
    tick()
    focus(false)
    spot("nameplate2")
    local immediate = calls
    for i = 1, 24 do tick() end
    local previous = startFocused and "focused" or "unknown"
    local summary = ("%s to away: calls at second spawn = %d, total = %d, stops = %d")
        :format(previous, immediate, calls, stops)
    print(summary)
    assert(immediate == 2 and calls == 4 and stops == 1, summary)
end

return probes
