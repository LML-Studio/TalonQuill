# Talonquill

When two enemies share a name, it can be hard to tell which one you already marked. Talonquill gives nearby matches a number on their nameplates and in a clickable list. Pick the one you want, follow its number, and check what it dropped after the fight.

**For WoW Forever 1.60.1.** Talonquill works on its own. Install Auctionator if you also want auction house estimates.

## Set up your first watch

1. Turn on enemy nameplates and type `/talonquill edit`.
2. Name your preset. Enter up to five exact enemy names in your client's language, or select a living hostile creature and click **Target** beside a slot.
3. Save the preset. In **Options → Keybindings → Talonquill**, assign a key to each **Hunt slot** you want to use. No keys are assigned by default.

Switch routes from **Presets**. Your keys follow the slots when you load another list.

## Find, mark and move on

Click an animal seal or press its key. Each press performs one step. Find a match, request a free raid marker, then advance toward another enemy, giving priority to unmarked matches.

Talonquill can see enemies exposed through nameplates, your target or your mouseover. Number badges are personal. Raid markers use WoW's eight icons and respect group permissions. WoW may cycle through other enemies or briefly select a corpse during a name search. Talonquill clears dead search results and skips them for marking. In combat, use a slot to search by name or **Next enemy** to cycle. Marking resumes after combat.

Open `/talonquill alerts` for a single chime, a louder sequence or **Auto**. Auto uses window focus when the client reports it. Enable **Sound in Background** in WoW and try `/talonquill test` for a five-second countdown. Nearby arrivals can share an alert.

## Pick a view

Click the four diamonds to cycle forward, right-click to go back, or Shift-click to jump between the loot report and your previous hunting view.

- **Watch** shows the full list, markers and target status.
- **Seals** keeps enemy names, actions, counts and keys above the list area.
- **Minimal** keeps the small owl, five seals and counts.
- **Loot report** opens a chart, an enemy breakdown and a sortable item ledger.

Drag the owl or report title to move the display. Scroll over it to resize. Use `/talonquill` to show or hide the display, or `/talonquill reset` to restore its position and scale.

## Read your haul

Open `/talonquill report` and click an enemy bar to filter the chart and ledger. Compare your current session with the last 12 sessions that produced loot, or check all-time totals. Presets and records are saved per character. A UI reload keeps the session going. A new login starts another one.

**Gold looted** counts coins you received. **Estimated total** adds the higher available vendor or Auctionator unit price for each item, multiplied by its quantity. The report shows both rates per hour using the full logged-in time for the selected period, including idle time. Estimates use current quotes, even for past hunts. They exclude fees and do not track completed sales.

Talonquill matches personal loot messages with loot sources from your active watch. Ambiguous, unconfirmed or late loot may be omitted. Talonquill never picks up loot, starts an auction scan or sells items for you.

## Preview and testing notes

The gallery shows offline UI simulations with sample data, illustrative keys and placeholder item icons. The owl and seal illustrations were created with generative AI for this project. The packaged fonts Marcellus and Outfit are distributed under the SIL Open Font License 1.1.

The packaged files match the installed copy. Gameplay, alerts, loot attribution, Auctionator prices and persistence still need confirmation in WoW Forever for this version.
