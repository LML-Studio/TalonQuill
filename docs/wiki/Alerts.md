# Hear a new arrival

[Field guide](Home.md) / Alerts

[![Simulated sound controls in Auto mode](../images/05-Alerts-Simulation.png)](../images/05-Alerts-Simulation.png)

The first personal badge or confirmed raid marker on a spawn can trigger an alert. If a badge already announced that creature, a later shared marker stays quiet. A group arriving together can share one alert.

| Mode | Behavior |
| --- | --- |
| Normal | One chime |
| Loud | Three calls, plus a taskbar flash where supported |
| Auto | One chime in focus, three calls away, two calls when focus is unknown |

Open `/talonquill alerts`, choose a mode and use **Test in 5s**. Switch windows before the countdown ends. If you need background playback, check WoW's **Sound in Background** option. The addon leaves your volume unchanged.

Right-click **Alerts** to mute or use **Mute** in combat. If **Auto** misses the first away alert, use **Loud** for a consistent plan. [Known first-transition issue](https://github.com/LML-Studio/TalonQuill/issues/2). Native focus reporting varies by client capability and still needs verification.

Next · [Understand the loot report](Loot-report.md)
