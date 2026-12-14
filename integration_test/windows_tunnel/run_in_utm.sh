#!/bin/sh
# Runs the Windows tunnel test in a Windows virtual machine of UTM from a Mac, through the
# QEMU guest agent (utmctl exec runs as SYSTEM, with administrator rights):
#
#   UTM_VM=Windows UTM_FLUTTER='C:\path\to\flutter\bin' integration_test/windows_tunnel/run_in_utm.sh [run.ps1 arguments]
#   e.g. ... run_in_utm.sh -HoldMinutes 1 -Cycles 3
#
# It copies the files of the working tree (tracked and new, not the ignored ones) to
# C:\src\duality-windows in the guest, runs integration_test\windows_tunnel\run.ps1 there and copies
# the report and the logs back to build/windows-tunnel-test/. The guest needs Flutter,
# Visual Studio with the C++ desktop workload and Git for Windows. FIREBASE_CPP_SDK_DIR in
# UTM_ENV (PowerShell, e.g. "$env:FIREBASE_CPP_SDK_DIR='C:\src\firebase_cpp_sdk_windows'")
# points the build at an unpacked Firebase C++ SDK instead of downloading it.
set -eu

UTMCTL="${UTMCTL:-/Applications/UTM.app/Contents/MacOS/utmctl}"
VM="${UTM_VM:?set UTM_VM to the name of the virtual machine}"
FLUTTER="${UTM_FLUTTER:?set UTM_FLUTTER to the bin folder of Flutter in the guest}"
EXTRA_ENV="${UTM_ENV:-}"
GUEST_DIR='C:\src\duality-windows'
WORK='C:\src\duality-tunnel-test'
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/build/windows-tunnel-test"
ID="$(date +%s)"

mkdir -p "$OUT"
archive="$(mktemp -d)/src.zip"
(cd "$ROOT" && git ls-files -co --exclude-standard | zip -q -@ "$archive")

"$UTMCTL" file push "$VM" 'C:\Users\Public\duality-tunnel-src.zip' < "$archive"
rm -f "$archive"

driver="$(mktemp)"
cat > "$driver" <<PS1
\$ErrorActionPreference = 'Continue'
\$env:Path = '$FLUTTER;' + \$env:Path
$EXTRA_ENV
try {
    New-Item -ItemType Directory -Force '$GUEST_DIR' | Out-Null
    Expand-Archive -Force 'C:\Users\Public\duality-tunnel-src.zip' '$GUEST_DIR'
    Set-Location '$GUEST_DIR'
    powershell -ExecutionPolicy Bypass -File integration_test\windows_tunnel\run.ps1 -Work '$WORK' $*
    Set-Content 'C:\Users\Public\duality-tunnel-exit.txt' \$LASTEXITCODE
} finally {
    Compress-Archive -Force -Path '$WORK\*' -DestinationPath 'C:\Users\Public\duality-tunnel-result.zip' -ErrorAction SilentlyContinue
    Set-Content 'C:\Users\Public\duality-tunnel-done-$ID.txt' done
}
PS1
"$UTMCTL" file push "$VM" 'C:\Users\Public\duality-tunnel-run.ps1' < "$driver"
rm -f "$driver"
"$UTMCTL" exec "$VM" --cmd cmd.exe /c "start \"\" /b powershell -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\Public\\duality-tunnel-run.ps1 > C:\\Users\\Public\\duality-tunnel-console.txt 2>&1"

echo "running in $VM; console: C:\\Users\\Public\\duality-tunnel-console.txt"
until "$UTMCTL" file pull "$VM" "C:\\Users\\Public\\duality-tunnel-done-$ID.txt" 2>/dev/null | grep -q done; do
    sleep 30
done
"$UTMCTL" file pull "$VM" 'C:\Users\Public\duality-tunnel-console.txt' > "$OUT/console.txt" || true
"$UTMCTL" file pull "$VM" 'C:\Users\Public\duality-tunnel-result.zip' > "$OUT/result.zip" || true
(cd "$OUT" && unzip -q -o result.zip -d result 2>/dev/null) || true
code="$("$UTMCTL" file pull "$VM" 'C:\Users\Public\duality-tunnel-exit.txt' 2>/dev/null | tr -dc '0-9')"
echo "exit code ${code:-unknown}; report and logs in $OUT"
[ "${code:-1}" = 0 ]
