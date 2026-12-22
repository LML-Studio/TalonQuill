"""Run TalonQuill offline checks against an unpacked copy you trust."""
import argparse
from pathlib import Path
from xml.etree import ElementTree

from lupa.lua51 import LuaError, LuaRuntime

HERE = Path(__file__).resolve().parent
MODULES = (
    "Presets", "Tracker", "Actions", "Economy", "Loot",
    "Style", "Badges", "Journal", "Report", "Panel",
)
SUITES = (
    "scenarios", "presets_v2", "actions_v2", "ui_v2", "audio_v3",
    "economy_cases", "report_cases", "loot_cases",
)
INTEGRATED = ("secure_", "panel_", "badges_", "binding_", "ui_", "report_", "economy_")


def load(folder, name):
    return (folder / name).read_text(encoding="utf-8-sig")


def manifest(addon):
    toc = load(addon, "Talonquill.toc").splitlines()
    assert [s.strip() for s in toc if s.strip().endswith(".lua")] == [
        name + ".lua" for name in MODULES
    ], "Unexpected module order"
    for field in ("Interface: 16001", "AllowLoadGameType: camelot", "Title: Talonquill",
                  "OptionalDeps: Auctionator", "SavedVariablesPerCharacter: TalonquillDB"):
        assert "## " + field in toc, field
    bindings = ElementTree.parse(addon / "Bindings.xml").findall("Binding")
    assert bindings[0].attrib["header"] == "TALONQUILL"
    assert all(node.attrib["category"] == "Talonquill" for node in bindings)
    commands = {node.attrib["name"]: True for node in bindings}
    assert len(commands) == len(bindings), "Duplicate key binding"
    targets = [f"Slot{i}" for i in range(1, 6)] + ["FindOrMark", "MarkNext", "NextEnemy"]
    assert commands.keys() == {f"CLICK Talonquill{target}:LeftButton" for target in targets}
    return commands


def modules(suite, name):
    # Keep marker-only checks independent of badge audio and other UI hooks.
    if suite == "loot_cases":
        return ("Presets", "Tracker", "Economy", "Loot")
    if suite in ("economy_cases", "report_cases", "probes") or name.startswith(INTEGRATED):
        return MODULES
    return MODULES[:3] if name.startswith("actions_") else MODULES[:2]


def run_one(suite, name, cases, fixture, code, commands, *params):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(fixture, name="@fixture.lua")
    # The addon prints simulated in-game announcements during the audio tests.
    lua.globals().print = print if suite == "probes" else lambda *args: None
    if name.startswith("audio_focus_") or name == "first_away":
        lua.execute('getmetatable(UIParent).__index.HasScript = function(_, n) '
                    'return n == "OnWindowFocusChanged" end')
    lua.globals().bindingCommands = lua.table_from(commands)
    # Loot.lua reads localized format strings at module load.
    tests = lua.execute(cases, name=f"@{suite}.lua") if suite == "loot_cases" else None
    for module in modules(suite, name):
        lua.execute(code[module], "Talonquill", lua.globals().ns, name=f"@{module}.lua")
    if tests is None:
        tests = lua.execute(cases, name=f"@{suite}.lua")
    tests[name](*params)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--addon", type=Path, default=HERE.parent / "Talonquill",
                        help="trusted addon directory containing Talonquill.toc")
    parser.add_argument("--probe", metavar="NAME",
                        help="run one open-issue assertion from probes.lua instead of the suite")
    parser.add_argument("-v", "--verbose", action="store_true", help="print each passing case")
    args = parser.parse_args()
    if not __debug__:
        parser.error("Enable Python assertions by removing -O and PYTHONOPTIMIZE")
    commands = manifest(args.addon)
    fixture = load(HERE, "fixture.lua")
    code = {name: load(args.addon, name + ".lua") for name in MODULES}
    seen = set()
    failures = 0
    for suite in (("probes",) if args.probe else SUITES):
        cases = load(HERE, suite + ".lua")
        names = sorted(LuaRuntime().execute(cases))
        assert names, f"Empty suite {suite}"
        if args.probe:
            if args.probe not in names:
                parser.error("Available probes: " + ", ".join(names))
            names = [args.probe]
        for name in names:
            assert name not in seen, f"Duplicate test {name}"
            seen.add(name)
            try:
                # Check the control in its own client before the unknown-focus case.
                if name == "first_away":
                    run_one(suite, name, cases, fixture, code, commands, True)
                run_one(suite, name, cases, fixture, code, commands)
            except LuaError as error:
                print(f"FAIL {name}\n{error}")
                failures += 1
            else:
                if args.verbose:
                    print(f"PASS {name}")
        print(f"{suite}.lua: {len(names)} checked")
    print(f"Lua 5.1: {len(seen) - failures} passed, {failures} failed")
    return int(failures > 0)


if __name__ == "__main__":
    raise SystemExit(main())
