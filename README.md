# Powershell Scripts
Collection of powershell scripts and batch files used in a Windows environment to automate the scheduling, running and management of different business workflows.

## Schedule a task using schtasks.exe in PS or CMD
```
schtasks /Create `
    /TN "Issues and MAPs refresh" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-issues-and-maps-flow.ps1" `
    /SC DAILY `
    /ST 07:30 `
    /F
```
* TN - Task Name that appears in Task Scheduler
* TR - Specifies the Task Run that will execute when the task runs
* SC - Defines the frequency for the task to run
* ST - Defines the time the task should start
* F - Forces the creation of the task and overwrites existing tasks with the same name


## Run a task immediately for testing using schtasks.exe in PS or CMD
```
schtasks /Run /TN "P0 Vulnerability Management Bot"
```

## View a task using schtasks.exe in PS or CMD
```
schtasks /Query /TN "Vulnerability Management Pipeline" /V /FO LIST
```

## Delete a task using schtasks.exe in PS or CMD
```
schtasks /Delete /TN "Vulnerability Management Pipeline" /F
```


## Run the Archer login setup at log on
`start-session-login.ps1` runs `fetch-issues-and-maps-data\login_setup.py` with Python 3.13.
```
schtasks /Create `
    /TN "Session Login" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-session-login.ps1" `
    /SC ONLOGON `
    /F
```
* Runs only while you are logged on, because `login_setup.py` opens a visible Chrome window
* `login_setup.py` ends with `input()`, so it still waits for Enter after you sign in

## Run the ServiceNow cloud vulnerability bot daily at 1 AM
`start-servicenow-bot.ps1` runs the `servicenow-bot` UiPath package (fetch -> process -> upload to SharePoint). Run it by hand first: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-servicenow-bot.ps1`
```
schtasks /Create `
    /TN "ServiceNow Cloud Vulnerabilities Bot" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-servicenow-bot.ps1" `
    /SC DAILY `
    /ST 01:00 `
    /F
```
* Needs `UiRobot.exe`, `Documents\Packages\servicenow-bot.<version>.nupkg` (bump `$Version` in the script on each publish) and the `fetch-cloud-vulnerabilities` / `process-cloud-vulnerabilities` repos under `Documents\Tools`.
* Runs as the creating user and only while that user is logged on (no `/RU`): UiPath and the Playwright session in `storage_state.json` are per-user. The machine must be logged in and unlocked at 01:00; a locked/logged-out session is a failure mode.
* `schtasks /Create` defaults to "do not start a new instance" if the previous run is still going, so overlapping runs are skipped.
* `-ExecutionPolicy Bypass` is used only because the scripts are unsigned; it is a per-process flag, not a machine setting.
* Run on demand: `schtasks /Run /TN "ServiceNow Cloud Vulnerabilities Bot"`

| Exit code | Meaning |
|---|---|
| 0 | Success |
| 1 | Unexpected failure in the launcher |
| 3 | Missing dependency (UiRobot.exe or the .nupkg) |
| 4 | UiRobot could not be launched |
| 5 | Bot ran and failed after exhausting retries |

Task Scheduler shows the exit code under *Last Run Result* (`0x5` = 5). The launcher log is `Documents\Temporary\FIG_App_Logs\servicenow-bot_<yyyyMMdd>.log`; the bot's own logs are in Orchestrator/UiRobot logs and `FIG_App_Logs\app_<yyyyMMdd>.log`. A failed run can be rerun safely: the bot deletes and recreates the day's outputs and the upload replaces the existing file.

## Refresh the Insight session every 3 hours
`start-token-refresh.ps1` runs `token-generator\refresh_token.py <state file> insight`: it opens Insight with the saved session, clicks authenticate, waits 2 minutes, clicks a button, and saves the renewed storage state back to the same file. Run it by hand first: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-token-refresh.ps1`
```
schtasks /Create `
    /TN "Insight Token Refresh" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-token-refresh.ps1" `
    /SC HOURLY `
    /MO 3 `
    /F
```
* Parameters (all optional): `-StorageStatePath` (default `Documents\Temporary\FIG_Storage_State\test_storage_state.json`, the test-plan copy; pass the production file explicitly), `-Refresh` (`insight`), `-TokenGeneratorPath` (`Documents\Tools\token-generator`), `-PythonExecutablePath` (found on PATH), `-LogDirectory`. Append them to `/TR` to override.
* Needs the `token-generator` checkout with its requirements installed for that Python, Google Chrome, and an existing storage-state file from the token-generator login script. `INSIGHT_URL` and `INSIGHT_AUTH_BUTTON_NAME` must be set in `refresh_token.py` first (exit 2 until then).
* Runs as the creating user while logged on (no `/RU`); the state file must be readable and writable by that account. Do not run it from a different account than the one that consumes the file.
* Default "do not start a new instance" skips overlapping runs; each run takes about 2.5 minutes. After a reboot the next 3-hour slot runs it (it does not run at logon).
* Safe to run twice: each run only replaces the file after a successful refresh. A failed run leaves the last good file untouched.

| Exit code | Meaning |
|---|---|
| 0 | Refreshed and saved |
| 1 | Unexpected failure (nothing saved) |
| 2 | Invalid configuration (state file missing/invalid, Chrome missing, refresh not configured) |
| 3 | Session expired or revoked: **sign in again manually**, then copy the new state file into place |
| 4 | Refresh interaction failed (button not found, timeout) |
| 10 | Missing dependency (Python or `refresh_token.py`) |
| 11 | Python could not be launched |

Log: `Documents\Temporary\FIG_App_Logs\token-refresh_<yyyyMMdd>.log` (launcher lines plus the tool's output, prefixed `refresh_token:`; no cookie values). Check `schtasks /Query /TN "Insight Token Refresh" /V /FO LIST` for *Last Run Result* (`0x3` = session expired).

### Multi-day test plan
1. Sign in with `login_setup.py`; copy the generated state to `test_storage_state.json`.
2. Create the task above (every 3 hours).
3. Wednesday, Thursday, Friday: confirm the test state still authenticates to Insight. Record each day, and the first run that logs `reauthentication_required` (exit 3).
4. After three days the session is good for at least 7 days; keep monitoring.

## Run the Saltminer bot daily at 3 AM
`start-saltminer-data-pipeline.ps1` runs the `saltminer-bot` UiPath package. Run it by hand first: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-saltminer-data-pipeline.ps1`
```
schtasks /Create `
    /TN "Saltminer Bot" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-saltminer-data-pipeline.ps1" `
    /SC DAILY `
    /ST 03:00 `
    /F
```
* Needs `UiRobot.exe` and `Documents\Packages\saltminer-bot.<version>.nupkg` (bump `$Version` in the script on each publish).
* Same account, logged-on, overlap and `-ExecutionPolicy Bypass` notes as the ServiceNow task above. Run on demand: `schtasks /Run /TN "Saltminer Bot"`

## Run the MFA tracking bot daily at 6 AM
`start-mfa-tracking-bot.ps1` runs the `mfa-tracking-bot` UiPath package (refreshes the SharePoint `MFA Compliance Tracker` list). Run it by hand first: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\start-mfa-tracking-bot.ps1`
```
schtasks /Create `
    /TN "MFA Tracking Bot" `
    /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $env:USERPROFILE\Documents\Tools\powershell-scripts\start-mfa-tracking-bot.ps1" `
    /SC DAILY `
    /ST 06:00 `
    /F
```
* Needs `UiRobot.exe`, `Documents\Packages\mfa-tracking-bot.<version>.nupkg` (bump `$Version` in the script on each publish) and the `fetch-mfa-data` / `refresh-mfa-tracker` repos under `Documents\Tools`.
* Bots run one after another (ServiceNow 01:00, Saltminer 03:00, MFA 06:00) so they do not overlap: all use UiPath in the same logged-on session.
* Same account, logged-on, overlap and `-ExecutionPolicy Bypass` notes as the ServiceNow task above. Run on demand: `schtasks /Run /TN "MFA Tracking Bot"`

## Current bot versions
Each launcher pins the package version it runs; bump `$Version` when a new package is published to `Documents\Packages`.

| Launcher | Package | Version |
|---|---|---|
| `start-servicenow-bot.ps1` | `servicenow-bot` | 1.3.0 |
| `start-saltminer-data-pipeline.ps1` | `saltminer-bot` | 3.2.0 |
| `start-mfa-tracking-bot.ps1` | `mfa-tracking-bot` | 1.2.0 |

Tests (Windows, Pester 5): `Invoke-Pester -Output Detailed`
