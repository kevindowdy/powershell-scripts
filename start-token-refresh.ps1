# start-token-refresh.ps1
#
# Keeps a saved browser session alive by running token-generator's
# refresh_token.py for the Insight site, then saving the renewed storage state
# back to the same file. Intended to run from Task Scheduler every 3 hours.
#
# Requires: Windows PowerShell 5.1 or PowerShell 7+, Python with the
# token-generator requirements installed, Google Chrome, and an existing
# storage-state file created by the token-generator login script.
#
# Exit codes (0-4 are passed through from refresh_token.py):
#   0  Session refreshed and saved
#   1  Unexpected failure (nothing saved)
#   2  Invalid configuration (bad/missing storage state file, Chrome missing, refresh not configured)
#   3  Session expired or revoked - a person must sign in again (nothing saved)
#   4  Refresh interaction failed (nothing saved)
#   10 Missing dependency (Python or refresh_token.py not found)
#   11 Python could not be launched

[CmdletBinding()]
param(
    # Storage-state file to load and overwrite. Default is the test file from the multi-day session test;
    # pass the production file explicitly.
    [string]$StorageStatePath = "$env:USERPROFILE\Documents\Temporary\FIG_Storage_State\test_storage_state.json",

    # Which refresh refresh_token.py runs.
    [string]$Refresh = "insight",

    # Root of the token-generator checkout (refresh_token.py lives here).
    [string]$TokenGeneratorPath = "$env:USERPROFILE\Documents\Tools\token-generator",

    # Python interpreter that has the token-generator requirements installed.
    # Resolved from PATH when not given; Task Scheduler's PATH can differ from yours, so pass a full path if unsure.
    [string]$PythonExecutablePath,

    [string]$LogDirectory = "$env:USERPROFILE\Documents\Temporary\FIG_App_Logs"
)

$ErrorActionPreference = 'Stop'

$AutomationName = "token-refresh-$Refresh"
$LogPath = Join-Path $LogDirectory ("token-refresh_{0}.log" -f (Get-Date -Format 'yyyyMMdd'))

function Write-AutomationLog {
    <#
    .SYNOPSIS
    Appends one key=value log line (and echoes it to the console).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Event,
        [string]$Detail = "",
        [ValidateSet('INFO', 'ERROR')][string]$Level = 'INFO'
    )
    $Line = "{0} {1,-5} automation={2} host={3} event={4}" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz'), $Level, $AutomationName, $env:COMPUTERNAME, $Event
    if ($Detail) { $Line += " $Detail" }
    Write-Host $Line
    try {
        Add-Content -LiteralPath $LogPath -Value $Line -Encoding UTF8
    }
    catch {
        # Logging must never mask the real result; the console line above still exists.
        Write-Host "WARN could not write log file ${LogPath}: $($_.Exception.Message)"
    }
}

function Resolve-PythonExecutable {
    <#
    .SYNOPSIS
    Returns the Python path to use, or $null when none can be found.
    #>
    [CmdletBinding()]
    param([string]$ExplicitPath)
    if ($ExplicitPath) {
        if (Test-Path -LiteralPath $ExplicitPath -PathType Leaf) { return $ExplicitPath }
        return $null
    }
    $Command = Get-Command python.exe, python -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($Command) { return $Command.Source }
    return $null
}

function Invoke-TokenRefresh {
    <#
    .SYNOPSIS
    Runs refresh_token.py, appends its output to the log, and returns its exit code.

    .DESCRIPTION
    Output is captured to temp files (stderr carries the tool's log lines) and copied into the
    launcher log, so a Task Scheduler run leaves a complete record. The tool never prints cookie values.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Python,
        [Parameter(Mandatory)][string]$ScriptPath,
        [Parameter(Mandatory)][string]$StatePath,
        [Parameter(Mandatory)][string]$RefreshName
    )
    $OutFile = [System.IO.Path]::GetTempFileName()
    $ErrFile = [System.IO.Path]::GetTempFileName()
    try {
        # Quote every argument: paths under a profile directory can contain spaces.
        $Arguments = @("-u", "`"$ScriptPath`"", "`"$StatePath`"", $RefreshName)
        $Process = Start-Process -FilePath $Python -ArgumentList $Arguments `
            -WorkingDirectory (Split-Path -Parent $ScriptPath) `
            -NoNewWindow -Wait -PassThru `
            -RedirectStandardOutput $OutFile -RedirectStandardError $ErrFile
        foreach ($File in @($OutFile, $ErrFile)) {
            Get-Content -LiteralPath $File | ForEach-Object { Add-Content -LiteralPath $LogPath -Value "  refresh_token: $_" -Encoding UTF8 }
        }
        return $Process.ExitCode
    }
    finally {
        Remove-Item -LiteralPath $OutFile, $ErrFile -Force -ErrorAction SilentlyContinue
    }
}

try {
    New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
    Write-AutomationLog -Event "started" -Detail "refresh=$Refresh state_file=$StorageStatePath"

    $ScriptPath = Join-Path $TokenGeneratorPath "refresh_token.py"
    if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
        Write-AutomationLog -Event "missing_dependency" -Level ERROR -Detail "what=refresh_token.py path=$ScriptPath exit_code=10"
        exit 10
    }
    $Python = Resolve-PythonExecutable -ExplicitPath $PythonExecutablePath
    if (-not $Python) {
        Write-AutomationLog -Event "missing_dependency" -Level ERROR -Detail "what=python exit_code=10"
        exit 10
    }

    Write-AutomationLog -Event "refresh_started" -Detail "python=$Python"
    try {
        $ExitCode = Invoke-TokenRefresh -Python $Python -ScriptPath $ScriptPath -StatePath $StorageStatePath -RefreshName $Refresh
    }
    catch {
        Write-AutomationLog -Event "launch_failed" -Level ERROR -Detail "error=$($_.Exception.Message) exit_code=11"
        exit 11
    }

    if ($ExitCode -eq 0) {
        Write-AutomationLog -Event "completed" -Detail "exit_code=0"
    }
    elseif ($ExitCode -eq 3) {
        # Distinct message: this is the one failure that needs a human, not a retry.
        Write-AutomationLog -Event "reauthentication_required" -Level ERROR -Detail "exit_code=3"
    }
    else {
        Write-AutomationLog -Event "failed" -Level ERROR -Detail "exit_code=$ExitCode"
    }
    exit $ExitCode
}
catch {
    Write-AutomationLog -Event "unexpected_failure" -Level ERROR -Detail "error=$($_.Exception.Message) exit_code=1"
    exit 1
}
