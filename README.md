<h1 align="center">
  <img src="docs/images/TalonQuill.png" width="100%" alt="TalonQuill for World of Warcraft Forever — Find your target. Know your haul.">
</h1>

<p align="center">
  <strong>Forever 1.60.1 · Preview for testers</strong> &nbsp; · &nbsp; 135 baseline checks passed &nbsp; · &nbsp; <a href="docs/Known-issues.md">4 known failures</a> &nbsp; · &nbsp; Live validation pending<br>
  <sub>After a target error during preset deletion, close and reopen the editor. The <a href="https://github.com/LML-Studio/TalonQuill/issues/1">confirmation can stay active</a>.</sub>
</p>

<p align="center">
  <strong><a href="https://github.com/LML-Studio/TalonQuill/releases/download/v3.0.1/Talonquill-3.0.1.zip">Download TalonQuill 3.0.1 for WoW Forever</a></strong><br>
  <a href="docs/Release.md">Verify ZIP</a> &nbsp; ◆ &nbsp;
  <a href="docs/wiki/Getting-started.md">Install</a> &nbsp; ◆ &nbsp;
  <a href="docs/wiki/Commands.md">Commands</a> &nbsp; ◆ &nbsp;
  <a href="docs/Gallery.md">Gallery</a> &nbsp; ◆ &nbsp;
  <a href="https://github.com/LML-Studio/TalonQuill/issues">Issues</a>
</p>

**Two wolves share a name. Which one just appeared?** TalonQuill puts a personal number beside each visible match. Follow the same number from your watch to its nameplate, mark the living target with a keypress and see what it dropped when the hunt is over.

Interface 16001 · Standalone · Optional [Auctionator pricing](docs/wiki/Loot-report.md) · [Release notes](CHANGELOG.md)

## Your first hunt

1. **Install** the [addon ZIP](https://github.com/LML-Studio/TalonQuill/releases/download/v3.0.1/Talonquill-3.0.1.zip) in `_forever_/Interface/AddOns/`. Check for `Talonquill/Talonquill.toc`. Back up your character settings before switching editions. There is no automatic import.
2. **Pick your enemies.** Enable enemy nameplates, enter `/talonquill edit` and save up to five exact names. Use **Target** beside a slot to copy a living enemy’s name in your client language.
3. **Bind a key** under **Options → Keybindings → Talonquill** or click a seal. Follow its label on each press. **Find** searches, **Mark** requests an available raid icon and **Next** seeks another match.

<p align="center">
  <a href="docs/wiki/Hunting.md"><img src="docs/images/guide-1.png" width="49%" alt="Simulated Watch with two Timber Wolves identified by distinct personal numbers"></a>
  <a href="docs/wiki/Views.md"><img src="docs/images/guide-2.png" width="49%" alt="Simulated Seals and Minimal views shown together for comparison"></a>
  <br>
  <a href="docs/wiki/Presets.md"><img src="docs/images/guide-3.png" width="49%" alt="Simulated five-slot preset editor with Target controls"></a>
  <a href="docs/wiki/Alerts.md"><img src="docs/images/guide-4.png" width="49%" alt="Simulated sound settings with Auto, Normal, Loud and a delayed test"></a>
</p>

<p align="center">
  <a href="docs/wiki/Hunting.md">Watch</a> &nbsp; ◆ &nbsp; <a href="docs/wiki/Views.md">Views</a> &nbsp; ◆ &nbsp; <a href="docs/wiki/Presets.md">Presets</a> &nbsp; ◆ &nbsp; <a href="docs/wiki/Alerts.md">Alerts</a>
</p>

*Select a panel for its guide. All interface illustrations are offline simulations with sample data and illustrative keys. Item icons are placeholders.*

**On the move** · Change presets without rebinding. Click the four diamonds to cycle views, right-click to go back or Shift-click for the ledger. Try `/talonquill test` for a five-second sound check.

**In combat** · A slot searches by name. **Next enemy** cycles through nearby enemies. Shared marking waits until combat ends and requires permission. WoW can briefly select a corpse during a search. TalonQuill clears dead results and never requests a mark on them.

## Which route paid off?

[![Simulated loot report with 2.12 gold received and 16.96 gold in estimated total value](docs/images/guide-5.png)](docs/wiki/Loot-report.md)

Open `/talonquill report` and click an enemy bar to trace its share of the haul. The same simulated haul is worth **[3.18g at vendor prices](docs/images/guide-6.png)** or **16.96g with Auctionator quotes**. The player received **2.12g in coins** in both cases. The ledger adds the higher available quote for each stack to those coins. The estimate can change after a scan and excludes fees.

| What you want to know | Where to look |
| --- | --- |
| What did I actually receive? | **Gold looted** and the quantities in **Loot ledger**. Only personal receipts matched to watched sources count. Ambiguous drops can be missed. |
| Is the auction estimate useful? | Check price coverage and **Reprice**. [Without Auctionator](docs/images/guide-6.png), coins and vendor estimates still work. |
| Is this route worth repeating? | Compare **Session** with up to 12 nonempty hunts in **History**. Rates include idle time. [See a worked example](docs/Product.md). |

## Field guide and development

| Players | Maintainers | Release review |
| --- | --- | --- |
| [Field guide](docs/wiki/Home.md) | [Architecture and setup](docs/Engineering.md) | [Product brief](docs/Product.md) |
| [Hunting and markers](docs/wiki/Hunting.md) | [Run the checks](docs/Engineering.md#run-the-checks) | [12 in-game checks](docs/Acceptance.md) |
| [Troubleshooting](docs/wiki/Troubleshooting.md) | [Contribute](CONTRIBUTING.md) | [Known issues](docs/Known-issues.md) |
| [Report a problem](https://github.com/LML-Studio/TalonQuill/issues/new/choose) | [Code and assets](Talonquill) | [Credits and licenses](docs/Credits.md) |

[How we decide when a preview is ready](docs/Acceptance.md#before-leaving-preview) · [What the ZIP contains](docs/Release.md) · [Automated checks](https://github.com/LML-Studio/TalonQuill/actions/workflows/checks.yml)

<p align="center"><a href="docs/wiki/Home.md"><img src="docs/images/Talonquill-Logo-400.png" width="72" alt="Open the TalonQuill field guide"></a><br><sub>Five names per watch &nbsp; ◆ &nbsp; Four views &nbsp; ◆ &nbsp; One ledger per character</sub></p>
