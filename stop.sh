#!/usr/bin/env bash
# Stop all Cairn server/dispatcher process trees.
#
# Usage:
#   ./stop.sh

set -euo pipefail

log() { echo "[cairn] $*"; }

if command -v powershell.exe >/dev/null 2>&1; then
    log "Stopping Cairn processes on Windows ..."
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command '
$ErrorActionPreference = "SilentlyContinue"

$pattern = "cairn dispatch|cairn serve|uv run --project.*Cairn|Desktop\\Cairn\\cairn\\.venv\\Scripts\\cairn|Desktop\\Cairn\\cairn"
$processes = Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match $pattern -and $_.ProcessId -ne $PID }

if (-not $processes) {
    Write-Output "[cairn] No Cairn processes found."
    exit 0
}

$byId = @{}
foreach ($proc in $processes) {
    $byId[[int]$proc.ProcessId] = $proc
}

$roots = @()
foreach ($proc in $processes) {
    if (-not $byId.ContainsKey([int]$proc.ParentProcessId)) {
        $roots += $proc
    }
}

if (-not $roots) {
    $roots = $processes
}

foreach ($proc in ($roots | Sort-Object ProcessId -Unique)) {
    Write-Output "[cairn] Killing process tree PID $($proc.ProcessId) ($($proc.Name))"
    & taskkill /F /T /PID $proc.ProcessId | ForEach-Object { Write-Output $_ }
}

$remaining = Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match $pattern -and $_.ProcessId -ne $PID }

if ($remaining) {
    Write-Output "[cairn] Warning: some matching processes remain:"
    $remaining | Select-Object ProcessId, ParentProcessId, Name, CommandLine | Format-Table -AutoSize | Out-String
    exit 1
}

Write-Output "[cairn] All Cairn processes stopped."
'
    exit $?
fi

log "Stopping Cairn processes on Unix-like system ..."

if command -v pkill >/dev/null 2>&1; then
    pkill -f "cairn dispatch|cairn serve|uv run --project.*Cairn" 2>/dev/null || true
    log "All matching Cairn processes stopped."
    exit 0
fi

echo "Error: neither powershell.exe nor pkill is available."
exit 1
