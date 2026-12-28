---
name: dragon-codex-boot
description: Install, verify, diagnose, or roll back the unofficial Dragon Codex Boot 0.2.0 cold-start animation patch for Windows x64 and the Microsoft Store version of Codex.
---

Use this skill for the existing Windows Dragon Codex Boot launcher. For manual installation, see the [project guide](https://github.com/qichiyo/dragon-codex-boot-cold-start-patch/blob/main/使用说明.md).

- For a status check, resolve the user's Dragon Codex Boot folder. Test `%LOCALAPPDATA%\Programs\DragonCodexBoot` first, then ask for the actual folder if needed. Check for `VERSION` 0.2.0, `DragonCodexBoot.exe`, and `launcher.json`. Check whether the current user's Startup folder contains `Dragon Codex Boot Watcher.lnk`, whether a watcher from that installation is running, and whether `MaximizePlayer`, `MaximizeCodex`, `WaitForCodexRoutes`, and `ColdStartOnly` are enabled. Read recent `logs/watcher.log` and `logs/launcher.log` entries if troubleshooting. Report event names and timings without sharing Codex session data.
- For an authorized install or rollback, confirm the target is Windows x64 and the resolved existing launcher folder. Run bundled `scripts/Patch.ps1` with Windows PowerShell and explicit `-AppDirectory` and `-Action Install` or `-Action Restore`. Pass paths as arguments. Use the script's backup and restore flow. Installation adds a current-user login shortcut and starts its watcher. Keep the bundled executable and script together. Do not close Codex just to test a cold start during an active task.
- After install, verify that the watcher is running and the startup shortcut points to the intended launcher. In the animation log, `waiting-for-codex-ui` followed by `codex-routes-mounted`, `resuming-to-handoff` and `handoff-codex maximized=True` verifies a delayed handoff. Opening a new window in an existing process should not produce a new watcher trigger. A future Codex version may change its log format. The launcher allows Esc and releases the window after 60 seconds if readiness is unavailable.

Example PowerShell invocation from the skill folder:

```powershell
& "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File '.\scripts\Patch.ps1' -Action Install -AppDirectory 'C:\path\to\DragonCodexBoot'
```
