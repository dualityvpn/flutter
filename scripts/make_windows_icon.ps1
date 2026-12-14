# Writes the Windows app icon (windows/runner/resources/app_icon.ico) from a square PNG.
#
#   powershell -ExecutionPolicy Bypass -File scripts/make_windows_icon.ps1 [-Source <png>] [-Target <ico>]
#
# The source defaults to the launcher icon that deps/fetch.sh puts in place for Android
# (android/app/src/main/ic_launcher-playstore.png): the real artwork from the private assets, or
# its stand-in from deps/placeholders/. The committed app_icon.ico is made from the stand-in; the
# release workflow (deploy-windows.yml) makes it from the real icon before the build and does
# not commit it. Uses only .NET (System.Drawing), which every Windows has: each size is drawn
# with high-quality scaling and stored as PNG inside the .ico (Windows Vista and later).
param(
    [string]$Source = 'android/app/src/main/ic_launcher-playstore.png',
    [string]$Target = 'windows/runner/resources/app_icon.ico'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$sizes = 16, 20, 24, 32, 40, 48, 64, 96, 128, 256
$image = [System.Drawing.Image]::FromFile((Resolve-Path $Source))
try {
    $entries = foreach ($size in $sizes) {
        $bitmap = New-Object System.Drawing.Bitmap $size, $size
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.DrawImage($image, 0, 0, $size, $size)
        $graphics.Dispose()
        $stream = New-Object System.IO.MemoryStream
        $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
        $bitmap.Dispose()
        [pscustomobject]@{ Size = $size; Bytes = $stream.ToArray() }
    }
} finally {
    $image.Dispose()
}

# ICONDIR, one ICONDIRENTRY per size, then the PNG data.
$out = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter $out
$writer.Write([UInt16]0); $writer.Write([UInt16]1); $writer.Write([UInt16]$entries.Count)
$offset = 6 + 16 * $entries.Count
foreach ($entry in $entries) {
    $dimension = if ($entry.Size -ge 256) { 0 } else { $entry.Size }
    $writer.Write([Byte]$dimension); $writer.Write([Byte]$dimension)
    $writer.Write([Byte]0); $writer.Write([Byte]0)
    $writer.Write([UInt16]1); $writer.Write([UInt16]32)
    $writer.Write([UInt32]$entry.Bytes.Length); $writer.Write([UInt32]$offset)
    $offset += $entry.Bytes.Length
}
foreach ($entry in $entries) { $writer.Write($entry.Bytes) }
$writer.Flush()
[System.IO.File]::WriteAllBytes((Join-Path (Get-Location) $Target), $out.ToArray())
Write-Host "wrote $Target ($($out.Length) bytes, sizes $($sizes -join ', ')) from $Source"
