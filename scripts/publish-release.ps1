param(
    [Parameter(Mandatory = $true)]
    [string]$Tag,

    [ValidateSet("beta", "stable")]
    [string]$Channel = "beta",

    [string]$Repo = "Annonyx/anyx-clients",
    [string]$MirrorBase = "https://web.anyx.win/ota",
    [string]$DesktopSetupPath = "C:\Users\codehack13\.gemini\antigravity\scratch\AnyxDesktop\src-tauri\target\release\bundle\nsis\Anyx_0.11.1_x64-setup.exe",
    [string]$AndroidApkDir = "C:\Users\codehack13\.gemini\antigravity\scratch\MaterialXray\app\build\outputs\apk\optimized",
    [string]$Notes = ""
)

$ErrorActionPreference = "Stop"

$version = $Tag.TrimStart("v", "V")
$rootDir = Split-Path -Parent $PSScriptRoot
$stageDir = Join-Path $rootDir "release-assets\$Tag"
$otaDir = Join-Path $rootDir "ota"

New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
New-Item -ItemType Directory -Force -Path $otaDir | Out-Null

function Get-AssetMeta([string]$srcPath, [string]$destName) {
    if (-not (Test-Path $srcPath)) {
        throw "Missing build artifact: $srcPath"
    }
    $destPath = Join-Path $stageDir $destName
    Copy-Item -Force $srcPath $destPath
    $hash = (Get-FileHash -Algorithm SHA256 $destPath).Hash.ToLower()
    $size = (Get-Item $destPath).Length
    return @{
        fileName  = $destName
        url       = "https://github.com/$Repo/releases/download/$Tag/$destName"
        mirrorUrl = "$MirrorBase/$Tag/$destName"
        sha256    = $hash
        sizeBytes = $size
    }
}

$winAsset = Get-AssetMeta $DesktopSetupPath "Anyx_${version}_x64-setup.exe"

$androidMap = [ordered]@{}
$abiPairs = @(
    @("universal", "app-universal-optimized.apk"),
    @("arm64-v8a", "app-arm64-v8a-optimized.apk"),
    @("armeabi-v7a", "app-armeabi-v7a-optimized.apk"),
    @("x86_64", "app-x86_64-optimized.apk")
)

foreach ($pair in $abiPairs) {
    $abi = $pair[0]
    $srcFile = Join-Path $AndroidApkDir $pair[1]
    if (Test-Path $srcFile) {
        $androidMap[$abi] = Get-AssetMeta $srcFile "Anyx-${version}-${abi}.apk"
    }
}

if ($androidMap.Count -eq 0) {
    throw "No Android APKs found in $AndroidApkDir"
}

if ([string]::IsNullOrWhiteSpace($Notes)) {
    $Notes = "Бета-релиз Anyx $version для Android (APK) и Windows x64 (EXE): единый OTA-канал с проверкой SHA-256 и резервным зеркалом web.anyx.win."
}

$manifest = [ordered]@{
    channel             = $Channel
    version             = $version
    tag                 = $Tag
    publishedAt         = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
    notes               = $Notes
    minSupportedVersion = "0.10.0"
    windows             = [ordered]@{
        x64 = $winAsset
    }
    android             = $androidMap
}

$manifestJson = $manifest | ConvertTo-Json -Depth 6
$channelManifestPath = Join-Path $otaDir "$Channel.json"
[System.IO.File]::WriteAllText($channelManifestPath, $manifestJson, (New-Object System.Text.UTF8Encoding($false)))
Copy-Item -Force $channelManifestPath (Join-Path $stageDir "$Channel.json")
Copy-Item -Force $channelManifestPath (Join-Path $stageDir "latest.json")

# Write SHA256SUMS.txt
$sums = New-Object System.Collections.Generic.List[string]
$sums.Add("$($winAsset.sha256)  $($winAsset.fileName)")
foreach ($k in $androidMap.Keys) {
    $a = $androidMap[$k]
    $sums.Add("$($a.sha256)  $($a.fileName)")
}
$sumsText = ($sums -join "`n") + "`n"
[System.IO.File]::WriteAllText((Join-Path $otaDir "SHA256SUMS.txt"), $sumsText, (New-Object System.Text.UTF8Encoding($false)))
Copy-Item -Force (Join-Path $otaDir "SHA256SUMS.txt") (Join-Path $stageDir "SHA256SUMS.txt")

Write-Host "Prepared OTA release $Tag ($Channel):"
Write-Host "  Manifest: $channelManifestPath"
Write-Host "  Assets:   $stageDir"
Write-Host "  Checksums:"
$sums | ForEach-Object { Write-Host "    $_" }
