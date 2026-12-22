# Contributing to TalonQuill

[Engineering setup](docs/Engineering.md) · [Product decisions](docs/Product.md) · [Known issues](docs/Known-issues.md)

## Start with a reproduction

Search the [issue tracker](https://github.com/LML-Studio/TalonQuill/issues). For a new problem include the Forever build, locale, addon version, group state, combat state and a small set of steps. Compare expected and actual results. Include the price source or focus state if relevant.

Keep character saves, private chat and account directories off GitHub. A synthetic example or cropped screenshot is enough. For a feature idea, name the decision a player needs to make and the smallest UI change that helps.

## Change one behavior at a time

1. Read the [load order](Talonquill/Talonquill.toc) and reproduce the case on a clean checkout. Use a separate branch.
2. Add a case to the relevant [test suite](tests). For a known issue, promote its probe into the suite with its control.
3. Run `python -B tests/run.py` and `python -B tools/verify.py` after [setting up Python](docs/Engineering.md). The first runs simulated Lua tests. The second checks layout, documentation and the release manifest.
4. Record any [in-game checks](docs/Acceptance.md) separately. Describe untested cases, especially combat, secure input, sound, saving and loot attribution.
5. Include the issue link, affected behavior, compatibility and rollback notes in the pull request. Update player guides and screenshots for visible changes.

## Packaging

Only `Talonquill/` belongs in the installation ZIP. Preserve the exact directory, binding identifiers, character variable and font notices. For intentional runtime changes, update the version in the manifest and regenerate the matching inventory at release time. [Packaging and verification](docs/Release.md).

No general reuse license has been granted. Review [credits and component terms](docs/Credits.md) before bringing in assets.
