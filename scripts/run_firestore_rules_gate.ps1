$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$port = 8085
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

function Stop-FirestoreEmulator {
  param([int] $Port)

  foreach ($processId in Get-ListeningProcessIds -Port $Port) {
    if (-not $processId -or $processId -eq 0) {
      continue
    }

    $process = Get-CimInstance Win32_Process -Filter "ProcessId = $processId"
    $commandLine = $process.CommandLine
    $isFirestoreEmulator =
      $process.Name -eq 'java.exe' -and
      $commandLine -like '*cloud-firestore-emulator*' -and
      $commandLine -like "*--port $Port*" -and
      $commandLine -like "*--project_id $projectId*"

    if (-not $isFirestoreEmulator) {
      throw "Port $Port is already used by PID $processId ($($process.Name)); refusing to stop a non-Firestore-emulator process."
    }

    Stop-Process -Id $processId -Force
    Start-Sleep -Milliseconds 500
  }
}

Push-Location $repoRoot
try {
  Stop-FirestoreEmulator -Port $port

  & npx.cmd -y firebase-tools@latest emulators:exec --only firestore "mocha test/firestore_rules/h2_price_rules.test.cjs test/firestore_rules/h4_variation_rules.test.cjs test/firestore_rules/h5_data_mismatch_rules.test.cjs test/firestore_rules/plates_rules.test.cjs test/firestore_rules/preferences_rules.test.cjs test/firestore_rules/security_audit_hardening.test.cjs"
  $testExitCode = $LASTEXITCODE
}
finally {
  Stop-FirestoreEmulator -Port $port
  Pop-Location
}

exit $testExitCode
