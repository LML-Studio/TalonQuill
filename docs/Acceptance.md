[TalonQuill](../README.md) / Release checks · [Product brief](Product.md) · [Field guide](wiki/Home.md)

# What would prove this build works?

**3.0.1 · WoW Forever 1.60.1 · Interface 16001**

| Evidence | What it establishes |
| --- | --- |
| **Package checked** | The 32 files in the prepared installation ZIP passed CRC checks and matched the local Forever installation byte for byte. Client build on disk was `1.60.1.71542`. |
| **Illustrations reviewed separately** | The [gallery](Gallery.md) uses sample data and offline rendering. It can explain controls and report layout. |
| **Native acceptance pending** | All scenarios below require a player in WoW Forever. A matching installation, offline tests or a rendered panel cannot establish live targeting, sound, combat permissions or loot accuracy. |

## Set up a reproducible run

Use a test character and back up existing character data before changing editions. Install only the [Talonquill folder](../Talonquill), with [the manifest](../Talonquill/Talonquill.toc) one level inside it. Start without Auctionator, then repeat the price checks with a known local quote. Use the client’s own enemy names. Record the exact build and addon revision for **each** run.

For a short solo check, start with **W1 → W2 → L1 → L4**. This covers setup, targeting, a personal receipt and persistence. A solo pass leaves the raid, mixed-loot, sound and presentation cases open.

## Watch and control

| ID | Player action | Expected observation |
| --- | --- | --- |
| **W1** | On a fresh character, open `/talonquill edit`. Try duplicate names, then save two valid presets. Bind **Hunt slot 1** in **Options → Keybindings → Talonquill**. Switch presets. | **My watch** starts empty. Duplicate names are rejected. The first key follows slot 1 in each preset. |
| **W2** | Find two living namesakes and a corpse. With accessible nameplates, compare badge numbers and rows. Use separate key presses to find, mark and advance. | Each living match has its own number. A dead search result clears on that press. No corpse or unrelated unit gets a marker. WoW may cycle through other units on the way. |
| **W3** | Start with an existing mark on one namesake. Select the other and request a free icon. Repeat with all eight icons occupied. In a raid, repeat without marking privileges. | The existing mark stays put. A confirmed mark flashes its seal. **Full** or **Locked** explains the respective constraint on an unmarked target. Accessible personal badges remain visible. |
| **W4** | Enter combat while editing a preset. Use slot search and **Cycle to next enemy**. Leave combat. In a second pull, close an open report during combat. | No new shared mark or protected-action error. The draft survives. Hunting controls return after combat when the report was closed. |
| **W5** | With sound on, compare **Normal**, **Loud** and **Auto** using `/talonquill test`. Try foreground and background playback when **Sound in Background** is enabled. Observe a pack, then mark a spawn already announced. | Normal requests one chime. Loud requests three calls. Auto requests one in focus, three away, two when focus is unknown. Arrivals in one burst share sound. A later mark on the same announced spawn stays quiet. Record what was actually audible. |
| **W6** | Out of combat, cycle **Watch → Seals → Minimal → Loot report** in both directions. Shift-click the diamonds twice from Minimal. Try scales 70 and 120, move the panel, then use `/talonquill reset`. | Views change in order. Shift-click returns to Minimal. Labels and click targets remain usable. Reset restores placement and scale without clearing the watch. |

## Loot and retention

| ID | Player action | Expected observation |
| --- | --- | --- |
| **L1** | Note starting totals, hide the panel, collect a watched drop and coins, then loot an unrelated enemy. Repeat with auto-loot. Compare changes with personal loot messages. | The watched, attributable receipts count once. Unwatched items, offered but uncollected loot and vendor sale proceeds add nothing. |
| **L2** | In a group, collect overlapping item stacks from watched and unwatched sources. Include a drop taken by someone else. Repeat with a second client language if available. | Count only the player's attributable quantity. Another player's receipt adds nothing. Record omissions separately when the source split or receipt timing is uncertain. |
| **L3** | Compare a stack's vendor value before and after enabling Auctionator. Check a market quote above vendor, one below, a known bind-on-pickup item and a missing quote. Choose **Reprice**. | The report uses one best available unit price per item. No auction value is assigned to known bind-on-pickup items. Missing quotes reduce coverage. Coins and quantities stay fixed. No new auction scan starts. |
| **L4** | Record a drop, change preset, zone and run `/reload`. Log out normally, log back in, then inspect a different character. | The same session survives zoning and reload. A fresh login archives the nonempty hunt once. Its original preset name remains. Totals and presets stay separate by character. |
| **L5** | Compare **All** with a single **Enemy value** bar. Hover the chart, sort item rows both ways and clear the filter. Include idle time. | The chart and ledger follow the filter. Hourly values use the whole period. Sorting changes order only. Clearing the filter restores the original counts. Use the [worked example](Product.md#read-the-money-correctly) to check the arithmetic. |
| **L6** | Across 13 completed hunts with loot, record quantities and coins. Include an empty login and a hunt exceeding 24 minutes. Check **History** and **All time**. | History keeps the newest 12 nonempty hunts. Older receipts remain in all-time totals. Wider chart intervals preserve quantities and coins. |

## Record a decision

Use **Pass**, **Fail** or **Blocked** per case. Leave unrun cases pending. If a required permission, price or locale is unavailable, record that condition. A failure in one build stays tied to that build until a retest.

**Highest priority** goes to wrong-target marks, blocked secure actions, loot credited to the wrong player, duplicated receipts and lost character history. Capture a minimal reproduction before recommending the affected build to players. Attach only cropped, anonymized evidence. Keep complete chat logs and character saves private.

~~~text
Case ID / outcome
Date / Forever build / addon version and commit
Locale / UI scale / solo, party or raid role
Auctionator version or absent / sound and focus state if relevant
Starting state / exact actions
Expected observation / actual observation
Before and after counts or coins / sanitized evidence
Issue link / retest revision and result
~~~

[Report a problem](https://github.com/LML-Studio/TalonQuill/issues/new/choose) · [Troubleshooting](wiki/Troubleshooting.md)

## Artifact check

The staged 3.0.1 ZIP was downloaded from GitHub into a clean directory. CRC, exact filenames, the 32 file contents and the [recorded SHA-256](Release.md) matched. All 135 baseline checks passed on that extraction. This verifies the package. Public release availability and native play are separate checks.

## Before leaving preview

The preview is for testers. Use the following order for triage. Roles describe who should verify a fix. They do not assign a contributor.

| Priority and owner role | Issue and offline probe | Workaround | Forever retest and exit condition |
| --- | --- | --- | --- |
| P1 · Preset maintainer | [Deletion warning](https://github.com/LML-Studio/TalonQuill/issues/1) · `delete_intent` | Reopen the editor after a target error. | W1 + L4 · A fresh confirmation is required. The saved list and its history survive the cancelled action and relog. |
| P2 · Audio maintainer | [First away alert](https://github.com/LML-Studio/TalonQuill/issues/2) · `first_away` | Select Loud. | W5 · Verify focus availability, three calls on the first supported away transition, correct grouping and mute. |
| P2 · Report maintainer | [Minute boundary](https://github.com/LML-Studio/TalonQuill/issues/3) · `partial_bin` | Read totals and elapsed time. | L5 · Inspect 59, 60 and 61 seconds. No zero-duration block. All receipts remain counted. |
| P3 · Report maintainer | [Name capitalization](https://github.com/LML-Studio/TalonQuill/issues/4) · `source_seal` | Copy the exact target name. | W2 + L5 · Check the icon against the recorded preset with mixed case, a switched preset and a missing slot. |

**Stable release gate.** Verify the published asset checksum and clean extraction against the tagged files. Promote the four corrected probes into passing tests. Record all 12 native cases on the exact release build. Block broad distribution for wrong-target marks, lost character data, incorrect personal loot attribution or outstanding required checks. Repeat affected cases after changes and link the evidence from the issue. A maintainer should record the decision and revision in the release notes.

[Known issues](Known-issues.md) · [How to reproduce them](Engineering.md) · [Verify the ZIP](Release.md)
