[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidatePattern('^v\d+\.\d+\.\d+(-rc\.\d+)?(\+\d+)?$')][string]$ReleaseTag,
    [string]$RunnerDirectory = 'build/windows/x64/runner/Release',
    [string]$OutputDirectory = 'build/packages'
)
$ErrorActionPreference = 'Stop'

function Assert-PeX64([string]$Path) {
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Path))
    try {
        if ($reader.ReadUInt16() -ne 0x5A4D) { throw "Missing DOS header: $Path" }
        $reader.BaseStream.Position = 0x3C
        $reader.BaseStream.Position = $reader.ReadUInt32()
        if ($reader.ReadUInt32() -ne 0x00004550 -or $reader.ReadUInt16() -ne 0x8664) {
            throw "Expected a PE x64 binary: $Path"
        }
    } finally {
        $reader.Dispose()
    }
}

$runner = (Resolve-Path -LiteralPath $RunnerDirectory).Path
foreach ($binary in @('kgmusic.exe', 'flutter_windows.dll', 'kugou_bridge.dll')) {
    Assert-PeX64 (Join-Path $runner $binary)
}
$forbidden = @(Get-ChildItem -LiteralPath $runner -File -Recurse | Where-Object {
    $_.Name -match '^(libmpv|avcodec|avdevice|avfilter|avformat|avutil|swresample|swscale).*\.dll$'
})
if ($forbidden.Count -gt 0) {
    throw "Unexpected bundled libmpv/FFmpeg binaries: $($forbidden.Name -join ', ')"
}
foreach ($notice in @('LICENSE','NOTICE','THIRD_PARTY_NOTICES.md','THIRD_PARTY_RUST_NOTICES.txt')) {
    if (-not (Test-Path -PathType Leaf -LiteralPath (Join-Path $runner "data/flutter_assets/$notice"))) {
        throw "Windows legal notice was not bundled: $notice"
    }
}
$null = New-Item -ItemType Directory -Force -Path $OutputDirectory
$zip = Join-Path (Resolve-Path -LiteralPath $OutputDirectory).Path "KGMusic-$ReleaseTag-windows-x64.zip"
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
[IO.Compression.ZipFile]::CreateFromDirectory($runner, $zip, [IO.Compression.CompressionLevel]::Optimal, $false)
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    foreach ($entry in @('kgmusic.exe','flutter_windows.dll','kugou_bridge.dll','data/flutter_assets/NOTICE')) {
        $found = @($archive.Entries | Where-Object { ($_.FullName -replace '\\','/') -eq $entry })
        if ($found.Count -ne 1 -or $found[0].Length -le 0) { throw "Missing packaged file: $entry" }
    }
} finally {
    $archive.Dispose()
}
Write-Output "Verified portable Windows x64 ZIP: $zip"
