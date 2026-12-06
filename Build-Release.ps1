[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [switch]$IncludeUnreleased
)
$ErrorActionPreference = 'Stop'
$addon = Join-Path $PSScriptRoot 'WIM_Max'
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'WIM_Max.toc')) {
    $addon = $PSScriptRoot
    if (!$OutputDirectory) { $OutputDirectory = Join-Path $PSScriptRoot 'dist' }
} elseif (!$OutputDirectory) {
    $OutputDirectory = Split-Path -Parent $PSScriptRoot
}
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
# Publish this release and its history, leaving newer development entries out.
$releaseHistory = $history.Substring($sections[0].Index).Trim()

function ConvertTo-LuaString([string]$value) {
    '"' + $value.Replace('\','\\').Replace('"','\"').Replace("`n",'\n').Replace("`t",'\t') + '"'
}

# Store the complete entries in the addon. Markdown stays the source for both
# the public release notes and the in-game version browser.
$browserHistory = if ($IncludeUnreleased) { $history } else { $releaseHistory }
$entries = [regex]::Matches($browserHistory, '(?ms)^## (?<version>\S+)(?<draft> \(Unreleased\))?[ \t]*\n(?<body>.*?)(?=^## |\z)')
$lua = [Collections.Generic.List[string]]::new()
$lua.Add('-- Generated from CHANGELOG.md by Build-Release.ps1.')
$lua.Add('local _, addon = ...')
$lua.Add('addon.releaseHistory = {')
$culture = [Globalization.CultureInfo]::InvariantCulture
foreach ($entry in $entries) {
    $number = $entry.Groups['version'].Value
    $body = $entry.Groups['body'].Value.Trim()
    $lua.Add('    {')
    $lua.Add('        version = ' + (ConvertTo-LuaString $number) + ',')
    if ($entry.Groups['draft'].Success) {
        if (!$IncludeUnreleased) { throw "Unexpected draft in release history: $number" }
    } else {
        $stamp = [regex]::Match($body, '^([0-9]{4}-[0-9]{2}-[0-9]{2})(?: \((r\d+)\))?[ \t]*(?:\n|$)')
        if (!$stamp.Success) { throw "Missing publication date for $number in CHANGELOG.md" }
        $date = [datetime]::ParseExact($stamp.Groups[1].Value, 'yyyy-MM-dd', $culture)
        $lua.Add('        date = ' + (ConvertTo-LuaString $date.ToString('MMMM d, yyyy', $culture)) + ',')
        if ($stamp.Groups[2].Success) {
            $lua.Add('        build = ' + (ConvertTo-LuaString $stamp.Groups[2].Value) + ',')
        }
        $body = $body.Substring($stamp.Length).Trim()
    }

    $lua.Add('        blocks = {')
    # A heading occupies one line. Paragraphs and list items may wrap.
    $blocks = [regex]::Matches($body, '(?m)^(?:### (?<heading>[^\n]+)|(?<bullet>[-*] )?(?<text>[^\n]+(?:\n(?![ \t]*$|### |[-*] )[^\n]+)*))')
    foreach ($block in $blocks) {
        if ($block.Groups['heading'].Success) {
            $kind = 'heading'
            $line = $block.Groups['heading'].Value
        } else {
            $kind = if ($block.Groups['bullet'].Success) { 'bullet' } else { 'text' }
            $line = $block.Groups['text'].Value -replace '\s*\n\s*',' '
        }
        $line = $line.Trim().Replace('|', '||')
        $line = $line -replace '\*\*(.+?)\*\*','|cffffd98a$1|r' -replace '`([^`]+)`','$1'
        $lua.Add('            {"' + $kind + '", ' + (ConvertTo-LuaString $line) + '},')
    }
    $lua.Add('        },')
    $lua.Add('    },')
}
$lua.Add('}')
$utf8 = [Text.UTF8Encoding]::new($false)
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'RELEASE_NOTES.md'), "$releaseHistory`n", $utf8)
[IO.File]::WriteAllText((Join-Path $addon 'release_notes.lua'), (($lua -join "`n") + "`n"), $utf8)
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
