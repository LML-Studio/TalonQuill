# Engineering guide

[Project](../README.md) · [Runtime reference](../Talonquill/README.md) · [Test runner](../tests/run.py) · [Issue reproductions](../tests/probes.lua)

**TalonQuill 3.0.1** targets WoW Forever 1.60.1, interface `16001`, game type `camelot`. The installable folder is `Talonquill/`. Keep its exact spelling in the manifest, keybinding category and per-character variable `TalonquillDB`. Auctionator is optional.

## Run the checks

Use a trusted checkout and a separate Python environment. The runner loads Lua code from the specified directory. It uses synthetic units, clocks, items and character data. WoW and Auctionator can stay closed.

<details open>
<summary><strong>Windows · PowerShell</strong></summary>

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install lupa==2.8
.\.venv\Scripts\python.exe -B tests/run.py
```

</details>

<details>
<summary><strong>macOS or Linux · shell</strong></summary>

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install lupa==2.8
.venv/bin/python -B tests/run.py
```

</details>

For the examples below, `python` means your environment's interpreter. Run from the repository root. Use `-v` to print individual passing cases, or point the runner at a freshly extracted release.

```sh
python -B tests/run.py -v
python -B tests/run.py --addon path/to/extracted/Talonquill
```

The runner uses Python assertions. Remove optimization flags and unset `PYTHONOPTIMIZE` if it refuses to run. If the Lua import fails, verify that **the same interpreter** can run `python -c "from lupa.lua51 import LuaRuntime; print(LuaRuntime().lua_version)"`. Expect `(5, 1)`.

### How to read a result

The 3.0.1 baseline passed **135 of 135 existing scenarios** on Windows with Python 3.12.10 and Lupa 2.8. Four additional issue reproductions below fail separately on this version. Live WoW validation remains open.

[GitHub Actions](../.github/workflows/checks.yml) checks the inventory, local links and a new installable archive, then runs the baseline suite on Linux. It excludes the four [failing probes](Known-issues.md). An Actions pass does not indicate that these issues are resolved. See the [issue register](Known-issues.md) and [release checks](Release.md).

| Behavior under test | Cases | Test source |
| --- | ---: | --- |
| Spawn identity, marker feedback, bindings and badges | 19 | [scenarios.lua](../tests/scenarios.lua) |
| Presets, validation and saved data | 8 | [presets_v2.lua](../tests/presets_v2.lua) |
| Secure button decisions and target handling | 14 | [actions_v2.lua](../tests/actions_v2.lua) |
| UI interaction, combat transitions and editing | 32 | [ui_v2.lua](../tests/ui_v2.lua) |
| Focus, alarm timing, mute and fallback | 13 | [audio_v3.lua](../tests/audio_v3.lua) |
| Session boundaries, quotes and time bins | 20 | [economy_cases.lua](../tests/economy_cases.lua) |
| Report totals, filters, comparison and controls | 10 | [report_cases.lua](../tests/report_cases.lua) |
| Personal receipts, duplicate stacks and area loot | 19 | [loot_cases.lua](../tests/loot_cases.lua) |

The [fixture](../tests/fixture.lua) creates a fresh Lua state per scenario. It models time in 250 ms ticks and dispatches configured button actions between `PreClick` and `PostClick`. Many layout methods are stubs. A passing test checks a code path under those assumptions. It cannot certify native input, marker permissions, private values, final font metrics, audio output or frame rate.

## Reproduce the four known behaviors

Run each command independently. An assertion failure and exit code 1 reproduce the listed behavior on 3.0.1. Check the failure message to distinguish the defect from a setup error. After a fix, move its assertion into the matching baseline suite and keep the relevant control case.

| Command | Observed in the fixture | Acceptance condition |
| --- | --- | --- |
| `python -B tests/run.py --probe delete_intent` | With two presets, press **Delete**, then **Target** without a valid target. The error replaces the warning. Pressing **Confirm** still deletes the preset. | The target error cancels the pending deletion. The next delete click asks for confirmation again. Use disposable test data. |
| `python -B tests/run.py --probe source_seal` | Save `timber wolf` in slot 1. A `Timber Wolf` sighting matches it. The report credits all 100 copper but shows fallback seal 6. | Use the same case folding for the matching preset's seal as for watch lookup. Preserve the fallback when the slot is absent. |
| `python -B tests/run.py --probe partial_bin` | At exactly 60 seconds the chart allocates 157 units each to the first minute and an empty interval from 60 to 60 seconds. | Avoid a full-width interval for zero elapsed time. Preserve loot posted exactly at a boundary, including after time bins merge. |
| `python -B tests/run.py --probe first_away` | In Auto, signal focus loss 250 ms after one sighting and immediately add another. Unknown → away produces 1 call by the second spawn, 2 total, 0 stops. The focused → away control produces 2, 4 and 1. | Give the first confirmed away sighting its three-call burst. Continue coalescing other sightings in the same burst. Verify on a client that reports focus. |

## Follow one hunt through the code

```mermaid
flowchart TD
    P["Preset · five names"] --> T["Tracker · rows by spawn GUID"]
    C["Nameplates · target · mouseover"] --> T
    T --> B["Local badges and alerts"]
    T --> D["Watch · Seals · Minimal"]
    D -->|Player click or key| A["Secure action"]
    A -->|Target or marker update| T
    T -->|Remember NPC type| L["Loot source matching"]
    R["Personal loot messages"] --> L
    L -->|Confirmed receipts| E["Character ledger"]
    E --> F["Loot report"]
    Q["Vendor prices · optional Auctionator"] -->|Current quotes| F
```

The [manifest](../Talonquill/Talonquill.toc) loads ten Lua files in order. They share the addon's private namespace through `local _, ns = ...`. The [binding declarations](../Talonquill/Bindings.xml) name five slot buttons and three global actions. Changes to frame names need corresponding XML and binding-label updates.

| Owner | Entry point and responsibility |
| --- | --- |
| [Presets](../Talonquill/Presets.lua) | `ADDON_LOADED` initializes the per-character database. `SavePreset` validates five slots and rejects duplicate folded names. Activating a preset increments its revision and rebuilds the lookup. |
| [Tracker](../Talonquill/Tracker.lua) | `Refresh` combines visible candidates by GUID, rejects dead and non-attackable units, assigns local numbers, reconciles pending marks and schedules a 0.5 s poll while rows or a pending mark remain. |
| [Actions](../Talonquill/Actions.lua) | `SlotAction` and the click handler share a decision. A player press arms one search, cycle or mark. The post-click handler restores the slot's static exact search outside combat. |
| [Economy](../Talonquill/Economy.lua) | `RecordLoot` updates current and lifetime totals. `LootReport` applies a scope, optional source filter and current unit prices. |
| [Loot](../Talonquill/Loot.lua) | `LOOT_READY` and `LOOT_OPENED` capture slot sources. Localized personal loot and money messages provide receipt evidence. |
| [Style](../Talonquill/Style.lua) | Owns palette, fonts, seal atlas coordinates and shared controls. The font helper selects native fallback fonts for several locales. |
| [Badges](../Talonquill/Badges.lua) | `UpdateBadges` checks accessibility before anchoring an addon-owned badge. Removing or reusing a plate invalidates stale associations. |
| [Journal](../Talonquill/Journal.lua) | Preset library, editor, alerts and delayed sound test. Combat suspends an open editor without clearing the draft. |
| [Report](../Talonquill/Report.lua) | Projects the ledger into metrics, chart, source bars and sortable rows. Visible updates check for changes at 0.25 s intervals. |
| [Panel](../Talonquill/Panel.lua) | Builds the main display, routes `/talonquill`, persists placement and coordinates combat transitions. |

### Contracts to protect

**One player press, one step.** Local badges can appear passively. A raid marker needs an eligible target, an available icon and player input. The mark request uses the secure `raidtarget` action with `set-unmarked`. The tracker allows 1.5 seconds for confirmation before retry handling. An exact-name search can briefly select a corpse. The macro clears a dead result on the same press. During combat, leave protected buttons and layout alone.

**Count only personal receipts.** A loot slot establishes source, while a matching message establishes receipt. Solo auto-loot can settle a single unambiguous candidate before slot clear. Group loot requires a matching cleared slot. Receipts and cleared slots have a 1.5 s grace period. The code may omit uncertain matches. A spawn GUID distinguishes live enemies, an NPC type ID supports source matching until zoning, and a preset name plus enemy name identifies a ledger source.

**Keep character data stable.** `TalonquillDB.loot` uses schema 1 with `current`, `all`, `history`, `sessions` and `items`. With normal world-entry flags, a UI reload resumes the current session. A fresh login archives a nonempty session and keeps up to 12. A book starts with 60-second intervals and merges adjacent pairs to bound the timeline to 24 bins. Keep counts and copper totals exact through compression. A schema mismatch starts a fresh ledger, so introduce a migration before changing the schema.

**Separate income and estimates.** A row is keyed by item ID and, where present, its random suffix. Auctionator's optional v1 API supplies current local quotes. Known restricted items skip market pricing. The estimate adds coins to quantity times the higher available unit price for each row. For example, 100 copper plus two items quoted at 30 from a vendor and 50 at auction yields 200 copper. No sale or fee is recorded. Hourly rates use total elapsed login time within the selected scope, including idle time, even with a source filter.

## Before shipping a change

1. Reproduce the behavior using the smallest relevant fixture. Add a named case to the appropriate suite and keep each scenario independent. For a new suite, register it in `SUITES` and check the module selection in `modules()`.
2. Run the baseline and applicable issue assertions on both the source and the extracted ZIP. Ship only the `Talonquill/` directory with its media and both font notices. Exclude the virtual environment, tests, developer files and character saves.
3. In Forever, record the build, addon revision, locale, UI scale, Auctionator version or absence, and group state. Test a namesake pair beside a corpse, all eight raid icons occupied, a combat transition and return, and Auto alerts during focus changes.
4. Compare the report to actual solo and grouped loot receipts before and after repricing. Check that a reload preserves the session and a new login archives it. Include expected and observed values in a report, with personal details removed.
