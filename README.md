<p align="center"><img width="146" src="docs/images/Talonquill-Logo-400.png" alt="Talonquill owl"></p>

# Talonquill

**A target tracker and loot ledger for WoW Forever.** Save a list of enemies, find a living match, mark it and follow your returns across sessions.

**3.0.1** · WoW Forever 1.60.1 · Interface 16001 · Optional Auctionator integration

![Talonquill Watch view with simulated enemies](docs/images/01-Watch-Simulation.png)

*All gallery images are offline UI simulations with illustrative keybindings and sample loot. Item icons are placeholders.*

## Start hunting

1. Copy the [Talonquill folder](Talonquill) to `_forever_/Interface/AddOns/`. The manifest belongs at `Talonquill/Talonquill.toc`.
2. Enable enemy nameplates. Type `/talonquill edit` and save up to five exact enemy names in your client's language.
3. Assign **Hunt slot** keys under **Options → Keybindings → Talonquill**. You can also click each seal. Each press performs one action.
4. Follow the numbers on accessible nameplates to tell namesakes apart. Personal badges work independently of the eight shared raid markers. Group permissions and combat restrictions apply.

## Four views

Click the diamonds to cycle forward, right-click to go back or Shift-click for the report.

| View | Command | Purpose |
| --- | --- | --- |
| Watch | `/talonquill watch` | Follow sightings and choose a target |
| Seals | `/talonquill seals` | Keep names, actions and counts |
| Minimal | `/talonquill minimal` | Keep five compact icons and counts |
| Loot report | `/talonquill report` | Filter by enemy and sort by quantity or value |

![Talonquill simulated loot report](docs/images/03-Report-Simulation.png)

The report separates confirmed coins from estimated item value. It uses the higher available vendor or Auctionator quote per item. It tracks no completed sales. Ambiguous or late personal loot messages may be excluded.

## Guides

- [Field guide](docs/wiki/Home.md) · [First watch](docs/wiki/Getting-started.md) · [Commands](docs/wiki/Commands.md)
- [Hunting and alerts](docs/wiki/Hunting.md) · [Loot calculations](docs/wiki/Loot-report.md) · [Troubleshooting](docs/wiki/Troubleshooting.md)
- [Illustrated gallery](docs/Gallery.md) · [What's new](CHANGELOG.md) · [Credits and font licenses](docs/Credits.md)

## Upgrade and feedback

Back up your character settings before changing editions. The ZIP provides a standalone addon with its own `TalonquillDB` character save. It contains no migration utility. Disable duplicate editions and verify your keybindings.

The renamed package has been checked against the installed files. Live gameplay validation is pending. To report a problem, include the client build, addon version, reproduction steps and what you expected to happen. Remove personal information before sharing logs or images.
