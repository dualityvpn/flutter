# The Windows tunnel test in one command (README, "Windows"). From the repository root, in an
# elevated PowerShell (the test creates the tunnel adapter, routes and DNS servers):
#
#   powershell -ExecutionPolicy Bypass -File integration_test\windows_tunnel\run.ps1
#   powershell -ExecutionPolicy Bypass -File integration_test\windows_tunnel\run.ps1 -HoldMinutes 1 -Cycles 3 -Only a,b,g
#
# It needs Flutter, Visual Studio with "Desktop development with C++", and Git for Windows (its
# sh runs deps/fetch.sh). It puts the tunnel binaries in place (windows\tunnel), builds the
# test build of the app (integration_test/windows_tunnel/app_main.dart) and runs the scenarios of
# scenarios.dart against a local Xray server. The network is restored at the end, also when a
# scenario fails. Exit code 0 when no scenario failed; the report and the logs are in -Work.
param(
    [int]$HoldMinutes = 10,
    [int]$Cycles = 20,
    [string]$Only = '',
    [ValidateSet('route', 'adapter')] [string]$NetworkChange = 'route',
    [string]$Work = "$env:TEMP\duality-tunnel-test",
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path "$PSScriptRoot\..\..")

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this from an elevated PowerShell (Run as administrator).'
}

if (-not (Test-Path windows\tunnel\xray.exe)) {
    $sh = "$env:ProgramFiles\Git\bin\sh.exe"
    if (-not (Test-Path $sh)) { throw "Git for Windows is needed for deps/fetch.sh ($sh)." }
    & $sh -c 'FETCH_TARGET=windows sh deps/fetch.sh'
    if ($LASTEXITCODE -ne 0) { throw 'deps/fetch.sh failed' }
}

flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }

if (-not $SkipBuild) {
    flutter build windows --debug -t integration_test/windows_tunnel/app_main.dart
    if ($LASTEXITCODE -ne 0) { throw 'the test build failed' }
}
$app = Get-ChildItem build\windows\*\runner\Debug\duality.exe | Select-Object -First 1
if (-not $app) { throw 'no test build: build\windows\*\runner\Debug\duality.exe' }

if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
New-Item -ItemType Directory -Force $Work | Out-Null
dart run integration_test/windows_tunnel/harness.dart "--bin=windows\tunnel" "--work=$Work" "--app=$($app.FullName)" `
    "--hold-minutes=$HoldMinutes" "--cycles=$Cycles" "--only=$Only" "--network-change=$NetworkChange"
$code = $LASTEXITCODE
Copy-Item "$Work\tunnel\logs\*" $Work -ErrorAction SilentlyContinue
Copy-Item "$env:LOCALAPPDATA\Duality VPN\logs\tunnel.log" "$Work\app-tunnel.log" -ErrorAction SilentlyContinue
Copy-Item "$env:LOCALAPPDATA\Duality VPN\logs\xray.log" "$Work\app-xray.log" -ErrorAction SilentlyContinue
Write-Host "report: $Work\report.json"
exit $code
