[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference = 'Stop'
$addon = $PSScriptRoot
$toc = Get-Content -LiteralPath (Join-Path $addon 'WIM_Max.toc')
function Read-Metadata($key) {
    $values = @($toc | ForEach-Object { if ($_ -match "^## ${key}:\s*(\S+)\s*$") { $Matches[1] } })
    if ($values.Count -ne 1) { throw "Expected one $key field in WIM_Max.toc" }
    $values[0]
}
$version = Read-Metadata 'Version'
$build = Read-Metadata 'X-Build'
$history = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'CHANGELOG.md')).Replace("`r`n", "`n")
$pattern = '(?ms)^## ' + [regex]::Escape($version) + '[ \t]*\n(.*?)(?=^## |\z)'
$sections = [regex]::Matches($history, $pattern)
if ($sections.Count -ne 1) { throw "Expected one changelog section for $version" }
$notes = $sections[0].Groups[1].Value.Trim()
$summary = [regex]::Match($notes, '(?ms)^### Highlights[ \t]*\n(.*?)(?=^### |\z)').Groups[1].Value.Trim()
if (!$summary) { throw "Missing Highlights for $version" }
$utf8 = [Text.UTF8Encoding]::new($false)
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'RELEASE_NOTES.md'), "$notes`n", $utf8)
$escaped = $summary.Replace('\','\\').Replace('"','\"').Replace("`n",'\n').Replace("`t",'\t')
$lua = "-- Generated from CHANGELOG.md by Build-Release.ps1.`nlocal _, addon = ...`naddon.releaseHighlights = `"$escaped`"`n"
[IO.File]::WriteAllText((Join-Path $addon 'release_notes.lua'), $lua, $utf8)
$destination = Join-Path $OutputDirectory "WIM-Max-$version-$build.zip"
[IO.Directory]::CreateDirectory($OutputDirectory) | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temporary = Join-Path $OutputDirectory ([guid]::NewGuid().ToString() + '.tmp')
try {
    $archive = [IO.Compression.ZipFile]::Open($temporary, 'Create')
    try {
        $names = @('WIM_Max.toc', 'README.txt') + @($toc | Where-Object { $_ -match '\.lua$' })
        $files = @(foreach ($name in $names) { Get-Item -LiteralPath (Join-Path $addon $name) })
        $files += @(Get-ChildItem -LiteralPath (Join-Path $addon 'Textures') -Recurse -File)
        foreach ($file in $files) {
            $entry = 'WIM_Max/' + $file.FullName.Substring($addon.Length + 1).Replace('\', '/')
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $entry) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
    Move-Item -LiteralPath $temporary -Destination $destination -Force
    Get-Item -LiteralPath $destination
} finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
}
