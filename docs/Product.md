[TalonQuill](../README.md) / Product brief · [Release checks](Acceptance.md) · [Field guide](wiki/Home.md)

# Which hunt is worth repeating?

**TalonQuill 3.0.1 · WoW Forever**

A player farming a dim cave has two problems. Several creatures share a name, and a bag full of items says little about which enemies earned the haul. TalonQuill gives each visible match a number, then groups confirmed loot by enemy and preset. The player decides where to go next.

## One route, three decisions

| Player question | What to do | What success looks like |
| --- | --- | --- |
| Which one just appeared? | Save up to five exact enemy names in `/talonquill edit`. Enable enemy nameplates. | Two living namesakes have distinct numbers in **Watch** and on accessible plates. A newly announced pack shares an alert. |
| Which one still needs a marker? | Bind **Hunt slot 1** under **Options → Keybindings → Talonquill**. Follow the action on the seal. | Each press performs one step. **Find** searches, **Mark** requests a free icon and **Next** seeks another match. Personal numbers remain useful when all eight shared markers are taken. |
| What did that enemy contribute? | Open `/talonquill report`, select an **Enemy value** bar and inspect the chart and stacks. | The player can reconcile coins and quantities with personal receipts, check price coverage and return to the full hunt with **All**. |

### Take the same keys to a second route

Keep a cave preset and a riverbank preset. Put the highest-priority enemy first in each. Switching presets changes what the first key searches for. Loot already recorded stays with the preset name used at collection. To compare two routes fairly, give each its own login session of similar length and check **History**. A UI reload continues the same session.

[![Loot report showing a timeline, enemy value bars and a sortable ledger. Offline simulation.](images/03-Report-Simulation.png)](wiki/Loot-report.md)

*Offline illustration with sample data. The separate worked example below uses round numbers for easy verification.*

## Read the money correctly

Suppose a 30-minute session yields **2g in coins** and five items. Auctionator supplies optional local auction quotes. The vendor and auction columns are alternative values for the same goods.

| Example stack | Quantity | Vendor per item | Auction per item | Value counted |
| --- | ---: | ---: | ---: | ---: |
| Cloth | 3 | 1g | 2g | 6g at auction |
| Trinkets | 2 | 1g | 50s | 2g at a vendor |

- **Items alone** add up to 5g at a vendor, 7g at auction or 8g by taking the better price for each stack.
- **Gold looted** is 2g, or **4g/h**. Only those coins have been received.
- **Est. total** is 2g + 6g + 2g = **10g**, or **20g/h** before fees. No sale is assumed to have completed.
- **Without Auctionator**, the same receipts yield 2g + 5g = **7g**, or **14g/h**, using the known vendor prices.

The clock includes idle time. Filtering a single enemy keeps the full 30-minute denominator. If cloth contributed 6g, that is **12g/h of the whole session**. It does not predict what an hour spent exclusively on that enemy would yield.

## What can change the decision?

| Source of uncertainty | How to interpret it |
| --- | --- |
| Visibility | Sightings come from nameplates, target and mouseover. An empty watch cannot prove an area is clear. The addon does not predict respawns. |
| Targeting | WoW can visit a different namesake or briefly select a corpse. Check the number before pressing again. In combat, the slot key searches by name and shared marking waits. |
| Receipts | A loot window shows what was available. The ledger needs a matching personal receipt. Ambiguous or late drops can be missing. Trades and completed sales fall outside its scope. |
| Prices | A missing quote reduces price coverage. **Reprice** reads current quotes, including for historical items. The estimated value of an old hunt can change while its counts and coins stay fixed. |

## Release decision

The [acceptance matrix](Acceptance.md) turns each claim into an observable check. The most consequential failures would be marking the wrong creature, crediting another player's drop or losing earlier records. Resolve those before treating a build as verified in game. An attractive preview alone cannot establish any of these outcomes.

[Set up a first watch](wiki/Getting-started.md) · [Understand hunt controls](wiki/Hunting.md) · [Read the ledger](wiki/Loot-report.md) · [Check the manifest](../Talonquill/Talonquill.toc)
