# Build the zCrawl-LF Pascal demos (Windows PowerShell)
# Usage:
#   $env:Z_CORE_DIR = "<directory holding Z.Core.pas and other Z core units>"
#   powershell -File demos\pascal\build_demo.ps1
# Optional: -Lazbuild "<path to lazbuild.exe>", or set LAZBUILD / DCC64_RSVARS.
# Z core units are copied into demos\pascal\Temp\zcore at build time and are not committed.
param(
    [string]$Lazbuild = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Split-Path -Parent (Split-Path -Parent $root)

if (-not $Lazbuild) {
    if ($env:LAZBUILD) { $Lazbuild = $env:LAZBUILD }
    else {
        $candidate = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'lazarus') -Filter 'lazbuild.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($candidate) { $Lazbuild = $candidate.FullName }
        else { $cmd = Get-Command lazbuild.exe -ErrorAction SilentlyContinue; if ($cmd) { $Lazbuild = $cmd.Source } }
    }
}
if (-not $Lazbuild) { throw 'lazbuild.exe not found; pass -Lazbuild or set LAZBUILD.' }

if (-not (Test-Path "$root\Temp\zcore\Z.Core.pas")) {
    $src = $env:Z_CORE_DIR
    if (-not $src -or -not (Test-Path $src)) { throw 'Set Z_CORE_DIR to the folder containing Z.Core.pas before building.' }
    Write-Host "Sync Z core units from $src to $root\Temp\zcore ..."
    New-Item -ItemType Directory -Force -Path "$root\Temp\zcore" | Out-Null
    Copy-Item (Join-Path $src '*.pas'), (Join-Path $src '*.inc') "$root\Temp\zcore" -Force
    if (Test-Path "$src\Z.MD5_64.obj") { Copy-Item "$src\Z.MD5_*.obj" "$root\Temp\zcore\" -Force }
}
Copy-Item "$repo\clients\pascal\Crawl.*.pas" "$root\Common\" -Force
Copy-Item "$repo\clients\pascal\lf\*.pas" "$root\Common\" -Force

if (Test-Path "$repo\deploy") {
    New-Item -ItemType Directory -Force -Path "$root\Binary" | Out-Null
    Get-ChildItem "$repo\deploy\*.dll" | ForEach-Object {
        if (-not (Test-Path "$root\Binary\$($_.Name)")) { Copy-Item $_.FullName "$root\Binary\" }
    }
}

$projects = @(
    '_1506_zCrawl_CLI\zCrawl_CLI.lpi',
    '_1507_zCrawl_Studio\zCrawl_Studio.lpi',
    '_1559_zCrawl_JobRadar\_1559_zCrawl_JobRadar.lpi',
    '_1560_zCrawl_EventBoard\_1560_zCrawl_EventBoard.lpi',
    '_1561_zCrawl_DocsOutline\_1561_zCrawl_DocsOutline.lpi',
    '_1562_zCrawl_QuoteCards\_1562_zCrawl_QuoteCards.lpi',
    '_1563_zCrawl_TagCloud\_1563_zCrawl_TagCloud.lpi',
    '_1564_zCrawl_Bookshelf\_1564_zCrawl_Bookshelf.lpi',
    '_1565_zCrawl_LinkAtlas\_1565_zCrawl_LinkAtlas.lpi',
    '_1566_zCrawl_BatchPulse\_1566_zCrawl_BatchPulse.lpi',
    '_1567_zCrawl_BlobVault\_1567_zCrawl_BlobVault.lpi',
    '_1568_zCrawl_SpeedLadder\_1568_zCrawl_SpeedLadder.lpi'
)
Push-Location $root
try {
    foreach ($p in $projects) {
        & $Lazbuild $p | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "lazbuild failed: $p" }
    }
    $rsvars = $env:DCC64_RSVARS
    if (-not $rsvars) {
        $studioRoot = Join-Path $env:ProgramFiles(x86) 'Embarcadero\Studio'
        if (Test-Path $studioRoot) {
            $found = Get-ChildItem $studioRoot -Recurse -Filter 'rsvars.bat' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) { $rsvars = $found.FullName }
        }
    }
    if ($rsvars -and (Test-Path $rsvars) -and (Test-Path "$root\_1569_zCrawl_DelphiCompat\zCrawl_Compat.dpr")) {
        $dpr = Join-Path $root '_1569_zCrawl_DelphiCompat'
        New-Item -ItemType Directory -Force -Path "$root\Temp\dcu\_1569_zCrawl_DelphiCompat" | Out-Null
        Copy-Item "$root\Temp\zcore\Z.MD5_*.obj" $dpr -Force -ErrorAction SilentlyContinue
        $cmd = 'call "' + $rsvars + '" >nul && cd /d "' + $dpr + '" && dcc64 -B -Q -U"..\Common;..\Temp\zcore" -I"..\Common;..\Temp\zcore" -NSSystem -E"..\Binary" -NU"..\Temp\dcu\_1569_zCrawl_DelphiCompat" zCrawl_Compat.dpr'
        cmd /c $cmd | Out-Host
        if ($LASTEXITCODE -ne 0) { throw 'dcc64 failed: _1569_zCrawl_DelphiCompat Delphi compatibility demo' }
    } else { Write-Host 'Delphi compiler not found; skipped _1569_zCrawl_DelphiCompat compatibility demo.' }
    Write-Host 'BUILD_OK'
} finally {
    Pop-Location
}
