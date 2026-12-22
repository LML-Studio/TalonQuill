# Getting started

## Install

Back up your settings with WoW closed. Make sure that only one edition is enabled.

Copy [the addon folder](../../Talonquill) from the checkout or extract **Talonquill-3.0.1.zip** from [Releases](https://github.com/LML-Studio/TalonQuill/releases) when available. Install into `_forever_/Interface/AddOns/`. Check that the manifest is at `AddOns/Talonquill/Talonquill.toc`. With a source checkout, copy only the **Talonquill** subfolder. Restart WoW once if the newly installed folder is missing from the addon list.

The release ZIP does not move or import another addon's data. Its character save is `TalonquillDB`.

**Version note.** [Known issues](../Known-issues.md) include a pending preset deletion that can survive an invalid target pick. If interrupted, close and reopen the editor.

## First hunt

1. Enable enemy nameplates. Open `/talonquill edit`.
2. Give your route a name. Select a living hostile target and click **Target** beside a slot, or type the exact name in the language of your client.
3. Add up to five names, save and open **Options â†’ Keybindings â†’ Talonquill**.
4. Assign your preferred **Hunt slot** keys. The example keys in the gallery are illustrative.
5. Look for the same number on the watch and a nearby nameplate. Press the slot key to find a living match. Check the number. When the seal says **Mark**, press again to request a free marker out of combat. **Next** looks for another match.
6. After looting, open `/talonquill report`. Select the matching enemy and compare the coin total and stack quantities to your personal receipts. Clear the filter with **All**. [Missing a drop?](Troubleshooting.md)
7. Use **Presets** to switch between routes. A slot keeps its key when you change its enemy.

The display starts empty on a new character. Use `/talonquill reset` if the display is hard to find.

Next Â· [Create a route](Presets.md) Â· [Bind a key](Commands.md)

[Field guide](Home.md)
