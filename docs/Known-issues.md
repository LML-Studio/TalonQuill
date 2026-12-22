# Known issues in 3.0.1

[Project](../README.md) · [Reproduction setup](Engineering.md) · [Live acceptance](Acceptance.md)

These four results come from isolated Lua 5.1 simulations. Each has an open issue with a control or expected behavior. Native impact still needs a player check.

| Area | What to watch for | Current workaround |
| --- | --- | --- |
| [Preset editor](https://github.com/LML-Studio/TalonQuill/issues/1) | A target error can replace the warning while deletion is still armed. | Close and reopen the editor. Use disposable data for testing. |
| [Audio](https://github.com/LML-Studio/TalonQuill/issues/2) | The first switch from unknown focus to away can merge a new arrival into the earlier alert. | Choose Loud and check background audio. |
| [Chart](https://github.com/LML-Studio/TalonQuill/issues/3) | At 60 seconds the chart can allocate half its width to a zero-duration interval. | Read the elapsed timer and totals directly. |
| [Source icon](https://github.com/LML-Studio/TalonQuill/issues/4) | Capitalization differences can produce a neutral icon even when the coins are correct. | Copy the exact enemy name using Target. |

**Triage order.** Protect saved lists first. Then verify away alerts, timing accuracy and seal matching. After each fix, move the corresponding [probe](../tests/probes.lua) into the baseline suite, repeat the control and record a Forever result. [Open issues](https://github.com/LML-Studio/TalonQuill/issues) carry the current status.
