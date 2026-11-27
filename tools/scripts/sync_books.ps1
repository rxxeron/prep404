<#
.SYNOPSIS
    Syncs the Books library between D:\Books and the portable removable drive.
.DESCRIPTION
    Ensures that D:\Books and the portable drive (E:\Books, F:\Books, etc.) remain in exact synchronization.
.PARAMETER Mode
    'TwoWay' (default): Syncs missing and updated files in both directions.
    'MirrorToPortable': Mirrors D:\Books to the portable drive.
    'MirrorToInternal': Mirrors the portable drive to D:\Books.
.PARAMETER PortablePath
    Optional override for the portable drive Books folder (defaults to auto-detecting E:\Books, F:\Books, etc.)
#>
param(
    [ValidateSet('TwoWay', 'MirrorToPortable', 'MirrorToInternal')]
    [string]$Mode = 'TwoWay',
    [string]$PortablePath = ''
)

$srcD = "D:\Books"

# Auto-detect portable drive if not explicitly specified
if (-not $PortablePath) {
    $candidateDrives = @("E", "F", "G", "H", "D")
    foreach ($dl in $candidateDrives) {
        $candidate = "$($dl):\Books"
        if ($dl -ne "D" -and (Test-Path $candidate)) {
            $PortablePath = $candidate
            break
        }
    }
    # Fallback to E:\Books
    if (-not $PortablePath) {
        $PortablePath = "E:\Books"
    }
}

if (-not (Test-Path $srcD)) {
    Write-Error "Internal directory $srcD does not exist!"
    exit 1
}

if (-not (Test-Path $PortablePath)) {
    Write-Host "`n[NOTICE] Portable drive not found at '$PortablePath'." -ForegroundColor Yellow
    Write-Host "Please plug in your portable removable drive or specify the path: .\sync_books.ps1 -PortablePath 'F:\Books'`n" -ForegroundColor DarkGray
    exit 0
}

Write-Host "====================================================" -ForegroundColor Cyan
Write-Host " Prep404 Books Sync Utility (Portable Drive Support)" -ForegroundColor Cyan
Write-Host " Internal : $srcD" -ForegroundColor Gray
Write-Host " Portable : $PortablePath" -ForegroundColor Gray
Write-Host " Mode     : $Mode" -ForegroundColor Gray
Write-Host "====================================================" -ForegroundColor Cyan

function Run-Sync($source, $dest, $mirror=$false) {
    $args = @($source, $dest, "/E", "/R:2", "/W:2", "/NP", "/NDL", "/NFL")
    if ($mirror) {
        $args += "/MIR"
    } else {
        $args += "/XO" # Exclude older files so newer doesn't get overwritten
    }
    Write-Host "Syncing: $source -> $dest ..." -ForegroundColor Yellow
    $process = Start-Process -FilePath "robocopy.exe" -ArgumentList $args -NoNewWindow -Wait -PassThru
    if ($process.ExitCode -le 7) {
        Write-Host "  Success (code $($process.ExitCode))" -ForegroundColor Green
    } else {
        Write-Host "  Errors encountered (code $($process.ExitCode))" -ForegroundColor Red
    }
}

switch ($Mode) {
    'TwoWay' {
        Run-Sync $srcD $PortablePath $false
        Run-Sync $PortablePath $srcD $false
    }
    'MirrorToPortable' {
        Run-Sync $srcD $PortablePath $true
    }
    'MirrorToInternal' {
        Run-Sync $PortablePath $srcD $true
    }
}

$dCount = (Get-ChildItem -Path $srcD -Recurse -File).Count
$pCount = (Get-ChildItem -Path $PortablePath -Recurse -File).Count
$dSize = (Get-ChildItem -Path $srcD -Recurse | Measure-Object -Property Length -Sum).Sum
$pSize = (Get-ChildItem -Path $PortablePath -Recurse | Measure-Object -Property Length -Sum).Sum

Write-Host "`n--- Summary ---" -ForegroundColor Cyan
Write-Host "Internal (D:\Books) : $dCount files ($([math]::Round($dSize/1MB, 2)) MB)"
Write-Host "Portable ($PortablePath): $pCount files ($([math]::Round($pSize/1MB, 2)) MB)"

if ($dCount -eq $pCount -and $dSize -eq $pSize) {
    Write-Host "Status: PERFECTLY IN SYNC!" -ForegroundColor Green
} else {
    Write-Host "Status: Discrepancy detected, please verify." -ForegroundColor Yellow
}
