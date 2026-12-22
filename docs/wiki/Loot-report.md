# Loot report

[Field guide](Home.md) / Loot report

[![Simulated ledger with sample prices](../images/guide-5.png)](../images/03-Report-Simulation.png)

Shift-click the four diamonds or use `/talonquill report`. Click an enemy bar to filter the chart and ledger. Click **All** to clear the filter. Select a column header to sort, then select it again to reverse the order.

- **Gold looted** counts confirmed coin receipts.
- **Auction est.** uses Auctionator's local price data when available.
- **Vendor est.** uses NPC sell prices.
- **Est. total** adds coins to the higher available unit quote for each item multiplied by its quantity. For example, 2g in coins and three items worth 1g each at a vendor or 2g each at auction give an estimated 8g total. No deposits, fees or completed sales are tracked.

The gold line shows cumulative coins. The mint line shows cumulative estimated value. Blue bars indicate relative item volume. Hover a row or interval for details.

The selected period includes logged-in idle time. Reloading preserves the session. The next login starts a new session. **History** retains the last 12 sessions that produced loot. **All time** keeps older totals. Historical valuations can change as current prices change.

TalonQuill matches personal loot messages to observed sources. Unconfirmed, ambiguous or late receipts may be skipped. **Reprice** uses cached market data without starting a scan.

## Compare prices without a scan

[![Simulated ledger without Auctionator](../images/guide-6.png)](../images/06-Vendor-Simulation.png)

The two examples use the same sample haul. With no market data the estimate drops from **16.96g** to **3.18g** while **2.12g** in coins stays fixed. A missing price is different from a zero-value item. Known bound items skip auction estimates.

Click **History** for an older hunt and right-click to move forward. Price updates can change a past estimate. Use the elapsed timer for short hunts while the [one-minute scale issue](https://github.com/LML-Studio/TalonQuill/issues/3) is open.

[Worked calculation](../Product.md) · [Troubleshooting](Troubleshooting.md)
