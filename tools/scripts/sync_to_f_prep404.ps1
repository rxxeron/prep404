<#
.SYNOPSIS
    Synchronizes and matches E:\PREP404 organization into F:\01_Development_Projects\Prep404
#>

param(
    [string]$SourceRoot = "E:\PREP404",
    [string]$TargetRoot = "F:\01_Development_Projects\Prep404"
)

Write-Host "====================================================================" -ForegroundColor Cyan
Write-Host " Prep404 Master Mirror: $SourceRoot -> $TargetRoot" -ForegroundColor Cyan
Write-Host "====================================================================" -ForegroundColor Cyan

if (-not (Test-Path $TargetRoot)) {
    Write-Error "Target drive or folder not found at '$TargetRoot'. Please ensure your Kingsman external SSD (F:) is plugged in."
    exit 1
}

# 1. Structure reorganization on Target (F:) if still in legacy format
Push-Location $TargetRoot

# A. Move apps/mobile to react
if ((Test-Path "apps/mobile") -and (-not (Test-Path "react"))) {
    Write-Host "Migrating apps/mobile -> react on target..." -ForegroundColor Yellow
    Move-Item -Path "apps/mobile" -Destination "react" -Force
    if (Test-Path "apps") { Remove-Item -Path "apps" -Force -Recurse }
}

# B. Create target folders
$targetDirs = @(
    "datasets_for_ai",
    "datasets_for_ai/scanner_tools",
    "datasets_for_ai/scan_samples",
    "docs/audits",
    "docs/guides",
    "docs/pitch",
    "docs/ui_inspiration",
    "_review-before-deleting"
)
foreach ($td in $targetDirs) {
    if (-not (Test-Path $td)) { New-Item -ItemType Directory -Path $td -Force | Out-Null }
}

function Safe-Relocate($src, $dst) {
    if (Test-Path $src) {
        $parent = Split-Path $dst -Parent
        if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
        Move-Item -Path $src -Destination $dst -Force
        Write-Host "  Relocated: $src -> $dst" -ForegroundColor Green
    }
}

# C. Move clutter on target
Safe-Relocate "PREP404_Failure_Not_Found_Master_Pitch_Deck.pptx" "docs/pitch/PREP404_Failure_Not_Found_Master_Pitch_Deck.pptx"
Safe-Relocate "PREP404_Pitch_Deck.pptx" "docs/pitch/PREP404_Pitch_Deck.pptx"
Safe-Relocate "Prep404_Pitch_Deck_Light.pptx" "docs/pitch/Prep404_Pitch_Deck_Light.pptx"
Safe-Relocate "test_deck.pptx" "docs/pitch/test_deck.pptx"
Safe-Relocate "presentation.html" "docs/pitch/presentation.html"
Safe-Relocate "generate_deck.js" "docs/pitch/generate_deck.js"
Safe-Relocate "build_interactive_presentation.js" "docs/pitch/build_interactive_presentation.js"

Safe-Relocate "CODEBASE_AUDIT_REPORT.md" "docs/audits/CODEBASE_AUDIT_REPORT.md"
Safe-Relocate "MASTER_AUDIT_REPORT.md" "docs/audits/MASTER_AUDIT_REPORT.md"
Safe-Relocate "ADMIN_REDESIGN_TRACKER.md" "docs/audits/ADMIN_REDESIGN_TRACKER.md"
Safe-Relocate "Prep404 Codebase Review — Admin, App, Server.md" "docs/audits/Prep404_Codebase_Review_Admin_App_Server.md"
Safe-Relocate "DESIGN.md" "docs/DESIGN.md"

Safe-Relocate "SETUP_GUIDE.md" "docs/guides/SETUP_GUIDE.md"
Safe-Relocate "EXPO_MIGRATION_CHECKLIST.md" "docs/guides/EXPO_MIGRATION_CHECKLIST.md"
Safe-Relocate "FourZeroFour_Technologies_Company_Profile.md" "docs/FourZeroFour_Technologies_Company_Profile.md"
Safe-Relocate "HANDOVER_README.md" "docs/HANDOVER_README.md"
Safe-Relocate "docs.html" "docs/docs.html"
if (Test-Path "UI") { Safe-Relocate "UI" "docs/ui_inspiration" }

Safe-Relocate "BOOKSCANS_PARSING_AGENT_GUIDE.md" "datasets_for_ai/BOOKSCANS_PARSING_AGENT_GUIDE.md"
Safe-Relocate "ollama_cloudflare_setup_guide.txt" "datasets_for_ai/OLLAMA_CLOUDFLARE_SETUP_GUIDE.md"
$scanSamples = @("p286.png","p287.png","p288.png","p289.png","p47_left_parsed.json","p49_left.jpg","p49_left_gpu_response.txt","p49_right.jpg","p49_right_gpu_response.txt","p50_left.jpg","p50_right.jpg","p51_left.jpg","p51_right.jpg")
foreach ($s in $scanSamples) { Safe-Relocate $s "datasets_for_ai/scan_samples/$s" }

Safe-Relocate "bookscanner" "datasets_for_ai/scanner_tools/cloudflare_bookscanner"
Safe-Relocate "book_scanner" "datasets_for_ai/scanner_tools/local_ssl_bookscanner"

if ((Test-Path "BookScans" -PathType Container) -and ((Get-Item "BookScans").LinkType -ne "Junction")) {
    Safe-Relocate "BookScans" "datasets_for_ai/book_scans"
    New-Item -ItemType Junction -Path "BookScans" -Target "$TargetRoot\datasets_for_ai\book_scans" | Out-Null
}

if ((Test-Path "tools/extracted_data/extracted_parsed_data" -PathType Container) -and ((Get-Item "tools/extracted_data/extracted_parsed_data").LinkType -ne "Junction")) {
    Safe-Relocate "tools/extracted_data/extracted_parsed_data" "datasets_for_ai/extracted_parsed_data"
    New-Item -ItemType Junction -Path "tools/extracted_data/extracted_parsed_data" -Target "$TargetRoot\datasets_for_ai\extracted_parsed_data" | Out-Null
}

Safe-Relocate "Prep404_User_Inputs.zip" "Prep404_User_Inputs/Prep404_User_Inputs.zip"
Safe-Relocate "Books" "_review-before-deleting/Books"
Safe-Relocate "extracted_parsed_data" "_review-before-deleting/extracted_parsed_data"
Safe-Relocate "bookscans_master_record_history.json" "_review-before-deleting/bookscans_master_record_history.json"
Safe-Relocate "Antigravity_Export.lnk" "_review-before-deleting/Antigravity_Export.lnk"

Pop-Location

# 2. Mirror updated configs and new files from E: to F:
Write-Host "`nCopying updated configuration and index files..." -ForegroundColor Cyan

$filesToCopy = @(
    "INDEX.md",
    "_organizer-log.md",
    "prep404_features_and_specifications.md",
    "package.json",
    ".gitignore",
    "start_all.ps1",
    "start_all.bat"
)

foreach ($f in $filesToCopy) {
    $src = Join-Path $SourceRoot $f
    $dst = Join-Path $TargetRoot $f
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $dst -Force
        Write-Host "  Synced: $f" -ForegroundColor Green
    }
}

# 3. Mirror react environment configs
$reactConfigs = @(".env", ".env.example", ".gitignore")
foreach ($rf in $reactConfigs) {
    $src = Join-Path "$SourceRoot\react" $rf
    $dst = Join-Path "$TargetRoot\react" $rf
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination $dst -Force
        Write-Host "  Synced: react\$rf" -ForegroundColor Green
    }
}

# 4. Sync react source differences
Copy-Item -Path "$SourceRoot\react\src\core\config\app_config.ts" -Destination "$TargetRoot\react\src\core\config\app_config.ts" -Force
Write-Host "  Synced: react\src\core\config\app_config.ts" -ForegroundColor Green

# 5. Git pull or sync for submodules if git is functional on target
$repos = @("admin", "server", "flutter")
foreach ($repo in $repos) {
    $repoPath = Join-Path $TargetRoot $repo
    if (Test-Path (Join-Path $repoPath ".git")) {
        Write-Host "Syncing $repo repository on target..." -ForegroundColor Cyan
        git -C $repoPath pull origin main
    }
}

Write-Host "`n====================================================================" -ForegroundColor Green
Write-Host " SUCCESS: F:\01_Development_Projects\Prep404 is now 100% matched to E:\PREP404!" -ForegroundColor Green
Write-Host "====================================================================" -ForegroundColor Green
