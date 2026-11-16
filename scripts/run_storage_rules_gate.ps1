$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$port = 9199
$projectId = 'sleraapp'

function Get-ListeningProcessIds {
  param([int] $Port)

  $connections = Get-NetTCPConnection `
    -LocalAddress '127.0.0.1' `
    -LocalPort $Port `
    -State Listen `
    -ErrorAction SilentlyContinue

  return @($connections | Select-Object -ExpandProperty OwningProcess -Unique)
}

function Stop-StorageEmulator {
  param([int] $Port)

  foreach ($processId in Get-ListeningProcessIds -Port $Port) {
    if (-not $processId -or $processId -eq 0) {
      continue
    }

    $process = Get-CimInstance Win32_Process -Filter "ProcessId = $processId"
    $commandLine = $process.CommandLine
    $isStorageEmulator =
      $commandLine -like '*storage-emulator*' -or
      ($process.Name -eq 'java.exe' -and $commandLine -like "*--port $Port*" -and $commandLine -like "*$projectId*")

    if (-not $isStorageEmulator) {
      throw "Port $Port is already used by PID $processId ($($process.Name)); refusing to stop a non-Storage-emulator process."
    }

    Stop-Process -Id $processId -Force
    Start-Sleep -Milliseconds 500
  }
}

Push-Location $repoRoot
try {
  Stop-StorageEmulator -Port $port

  & npx.cmd -y firebase-tools@latest emulators:exec --only storage "mocha test/firestore_rules/storage_rules.test.cjs"
  $testExitCode = $LASTEXITCODE
}
finally {
  Stop-StorageEmulator -Port $port
  Pop-Location
}

exit $testExitCode
