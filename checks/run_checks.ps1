param(
    [Parameter(Mandatory = $true)][string]$LuauDirectory,
    [Parameter(Mandatory = $true)][string]$WorkDirectory,
    [switch]$ExportLayout
)
$ErrorActionPreference = 'Stop'
$sourcePath = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\client_visuals_aim.lua'))
$compiler = [IO.Path]::GetFullPath((Join-Path $LuauDirectory 'luau-compile.exe'))
$interpreter = [IO.Path]::GetFullPath((Join-Path $LuauDirectory 'luau.exe'))
# The Windows Luau CLI cannot open this workspace's Unicode absolute paths.
# Use ASCII filenames relative to their containing directories.
Push-Location ([IO.Path]::GetDirectoryName($sourcePath))
try {
    & $compiler --null 'client_visuals_aim.lua'
    if ($LASTEXITCODE -ne 0) { throw "Luau compile failed: $LASTEXITCODE" }
} finally { Pop-Location }
$sourceText = [IO.File]::ReadAllText($sourcePath)
$testText = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'mock_checks.luau'))
if ($sourceText.Contains(']====]')) { throw 'Source contains the test wrapper delimiter' }
[IO.Directory]::CreateDirectory([IO.Path]::GetFullPath($WorkDirectory)) | Out-Null
$joinedPath = Join-Path ([IO.Path]::GetFullPath($WorkDirectory)) 'client_visuals_joined_checks.luau'
$joinedText = 'local EXPORT_LAYOUT = ' + $ExportLayout.IsPresent.ToString().ToLowerInvariant() + "`nlocal SOURCE = [====[`n" + $sourceText + "`n]====]`n" + $testText
[IO.File]::WriteAllText($joinedPath, $joinedText, [Text.UTF8Encoding]::new($false))
Push-Location ([IO.Path]::GetDirectoryName($joinedPath))
try {
    $resultLines = @(& $interpreter 'client_visuals_joined_checks.luau')
    $interpreterExit = $LASTEXITCODE
    foreach ($line in $resultLines) {
        if ($line.StartsWith('__MENU_LAYOUT__')) {
            $layoutPath = Join-Path ([IO.Path]::GetDirectoryName($joinedPath)) 'menu-layout.json'
            [IO.File]::WriteAllText($layoutPath, $line.Substring(15), [Text.UTF8Encoding]::new($false))
            Write-Output "Synthetic layout exported: $layoutPath"
        } elseif ($line.StartsWith('__LOOT_LAYOUT__')) {
            $layoutPath = Join-Path ([IO.Path]::GetDirectoryName($joinedPath)) 'loot-menu-layout.json'
            [IO.File]::WriteAllText($layoutPath, $line.Substring(15), [Text.UTF8Encoding]::new($false))
            Write-Output "Synthetic loot layout exported: $layoutPath"
        } elseif ($line.StartsWith('__PLAYERS_LAYOUT__')) {
            $layoutPath = Join-Path ([IO.Path]::GetDirectoryName($joinedPath)) 'players-menu-layout.json'
            [IO.File]::WriteAllText($layoutPath, $line.Substring(18), [Text.UTF8Encoding]::new($false))
            Write-Output "Synthetic player layout exported: $layoutPath"
        } elseif ($line.StartsWith('__MENUSET_LAYOUT__')) {
            $layoutPath = Join-Path ([IO.Path]::GetDirectoryName($joinedPath)) 'menu-settings-layout.json'
            [IO.File]::WriteAllText($layoutPath, $line.Substring(18), [Text.UTF8Encoding]::new($false))
            Write-Output "Synthetic Menu layout exported: $layoutPath"
        } elseif ($line.StartsWith('__CONFIG_LAYOUT__')) {
            $layoutPath = Join-Path ([IO.Path]::GetDirectoryName($joinedPath)) 'configs-menu-layout.json'
            [IO.File]::WriteAllText($layoutPath, $line.Substring(17), [Text.UTF8Encoding]::new($false))
            Write-Output "Synthetic Configs layout exported: $layoutPath"
        } else { Write-Output $line }
    }
    if ($interpreterExit -ne 0) { throw "Synthetic behavioral checks failed: $interpreterExit" }
} finally { Pop-Location }
Write-Output ('Source SHA256: ' + (Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash)
