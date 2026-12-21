# Talonquill 3.0.1

Talonquill is an independent addon for World of Warcraft Forever. Watch up to five enemies anywhere, mark living targets, and see what you collected over a hunt.

## Start a watch

1. Turn on enemy nameplates. Click an empty **+** seal or type `/talonquill edit`.
2. Give the preset a name. Enter one to five exact enemy names in your client's language, or select a living hostile creature and press **Target** beside a slot to copy its name.
3. Choose **Save**. **Presets** above the left wing opens the library where you can load, edit, create, copy or delete a preset. Your active watch follows you across zones.
4. In **Options → Keybindings → Talonquill**, assign **Hunt slot 1** through **Hunt slot 5**. Each key follows its seal when you switch presets. Talonquill assigns no default keys.

Talonquill uses the folder Talonquill, the command `/talonquill` and the per-character save `TalonquillDB`. A new character starts with an empty **My watch**. Changing the addon folder alone does not import settings from earlier editions. Set up your keys and first preset once. The client saves your changes and collections on normal logout or UI reload.

## Switch displays

Click the four small diamonds to move forward. Right-click to go back. **Shift-click** jumps to the loot report or back to your last hunting view. The lit diamond indicates which view is active.

| View | Command | What stays on screen |
| --- | --- | --- |
| Watch | `/talonquill watch` | Owl, seals, target list and status |
| Seals | `/talonquill seals` | Just the top with enemy names, actions, counts and keys |
| Minimal | `/talonquill minimal` | Small owl, five seals and counts |
| Loot report | `/talonquill report` | Session, history, charts and item ledger |

Use `/talonquill` to hide or show the display and `/talonquill view` to cycle. Click the owl to fold the list or return to Watch. Drag the owl or report title to move the display. Scroll over it to resize from 70% to 120%. Use `/talonquill scale 80` for 80% or `/talonquill reset` to recover the default placement and scale. The report's **x** returns to the last hunting view. Closing the report in combat restores the hunting controls when combat ends.

## Find and mark

Press the same seal or key repeatedly. Each press performs one action. **Find** searches by exact name. **Mark** requests a free raid marker for a verified match. A flash confirms it. **Next** advances toward another match, favoring unmarked enemies. WoW may step through other creatures on the way. **Rescan** searches again, **Wait** indicates a pending request and **Retry** repeats an unconfirmed mark. **Full** means all eight markers are occupied. Group permissions apply.

WoW can briefly select a corpse during an exact search. That same keypress clears a dead result, restoring the prior living target when possible outside combat. Talonquill never marks a corpse. During combat, slot keys search by name and **Next enemy** cycles. Marking, moving, editing and view changes resume after combat. A suspended editor retains its draft. Three additional bindings operate across the watch or cycle enemies.

The watch lists attackable living creatures found via nameplates, target or mouseover. A colored star indicates a recent unmarked sighting. The selected target has gold diamonds. Local number badges on accessible nameplates match the list even after all raid markers are taken. Click a row to seek that enemy. If another namesake is selected, repeat the row, use **Next enemy**, or click the numbered nameplate. Scroll or use arrows to browse.

## Read your returns

Talonquill records your own confirmed item and coin receipts from creatures matching the active preset. It pairs loot slots with their sources and your localized loot messages, even with the panel hidden. It never takes or sells loot for you. Unidentified or ambiguous sources, unconfirmed group drops and late receipts can be omitted. It excludes unrelated bag contents, trades, quest payments and sale proceeds. Tracking starts when Talonquill is loaded.

- **Session** covers the current login, including idle time. Reloads and zoning keep the same session on Forever. **History** cycles through the last 12 nonempty sessions. Click for older or right-click for newer. **All time** retains totals beyond that history window. Data belongs to the current character.
- **Gold looted** shows actual coin receipts and their hourly rate. **Auction est.** uses Auctionator's local market quotes, when available. **Vendor est.** uses NPC sell values. The coverage counts show how many individual items have a price.
- **Est. total** adds coins to the higher available price for each item multiplied by its quantity. It counts each item once. Estimates are gross, before fees and deposits. They can change as prices update. A dash indicates no quote. Known bound items skip the auction estimate.
- Hourly rates use the entire displayed time range, including when filtering one enemy. After a minute, comparable sessions show the change in estimated value per hour against the previous hunt at the same current prices.
- The mint line shows cumulative estimated value. Gold tracks actual coins. Blue columns show relative item volume per interval. Hover for details. Long hunts combine adjacent time intervals, retaining exact quantities and coins.
- Click an **Enemy value** bar to filter the totals, chart and ledger to that enemy and preset. Click it again or choose **All** to clear. The arrows page through additional sources. Historical entries retain the preset name at collection time.
- Click a column heading to sort, click again to reverse, and scroll or use arrows to page. Row prices cover the whole stack. **Share** shows each stack's contribution to estimated item value. Hover for unit quotes and source counts.
- **Reprice** reads current quotes. Talonquill also refreshes on opening the report, after the auction house closes and on supported Auctionator database updates. It never initiates a scan. Without Auctionator, coins, quantities and vendor estimates still work.

## Sound alerts

Open **Alerts** or `/talonquill alerts`. Enable **Sound in Background** in WoW for background audio. **Alerts !** indicates WoW reports this setting is off. Talonquill leaves system and game volumes untouched.

**Auto** plays one chime in focus, requests three calls while away, or two if the client cannot report focus. **Normal** uses one chime. **Loud** requests three calls and a brief taskbar flash where available. Choose **Test in 5s** or `/talonquill test` and switch windows to test. Right-click **Alerts** to mute. In combat use **Mute** or **Unmute**.

The first local badge or confirmed raid mark on a spawn triggers the alert. Simultaneous sightings share a sound. Adding a raid marker to an announced spawn stays quiet. Confirmed deaths stop pending repeats once the entire group is dead.

## Credits

Original transparent winged owl artwork, seals, synthesized chime and alarm. The bundled fonts use the SIL Open Font License. See [Marcellus license](Media/marcellus-OFL.txt) and [Outfit license](Media/outfit-OFL.txt).
