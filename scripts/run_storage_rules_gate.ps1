$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$storagePort = 9199
$firestorePort = 8085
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

function Stop-EmulatorPort {
  param(
    [int] $Port,
    [string] $Kind
  )

  foreach ($processId in Get-ListeningProcessIds -Port $Port) {
    if (-not $processId -or $processId -eq 0) {
      continue
    }

    $process = Get-CimInstance Win32_Process -Filter "ProcessId = $processId"
    $commandLine = $process.CommandLine
    $isEmulator =
      $commandLine -like "*$Kind-emulator*" -or
      ($process.Name -eq 'java.exe' -and $commandLine -like "*--port $Port*" -and $commandLine -like "*$projectId*")

    if (-not $isEmulator) {
      throw "Port $Port is already used by PID $processId ($($process.Name)); refusing to stop a non-emulator process."
    }

    Stop-Process -Id $processId -Force
    Start-Sleep -Milliseconds 500
  }
}

Push-Location $repoRoot
try {
  Stop-EmulatorPort -Port $storagePort -Kind 'storage'
  Stop-EmulatorPort -Port $firestorePort -Kind 'cloud-firestore'

  & npx.cmd -y firebase-tools@latest emulators:exec --only firestore,storage "mocha test/firestore_rules/storage_rules.test.cjs"
  $testExitCode = $LASTEXITCODE
}
finally {
  Stop-EmulatorPort -Port $storagePort -Kind 'storage'
  Stop-EmulatorPort -Port $firestorePort -Kind 'cloud-firestore'
  Pop-Location
}

exit $testExitCode
