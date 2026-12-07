# Gene - Dec, 8, 2026: Build unsigned Microsoft Store MSIX with STORE_BUILD=true and Partner Center identity.
<#
.SYNOPSIS
    Builds and packages an unsigned Microsoft Store MSIX archive for Broker Monitor.

.DESCRIPTION
    1. Resolves Partner Center Product Identity values from parameters or environment variables.
    2. Compiles Flutter Windows Release with `--dart-define=STORE_BUILD=true` so external GitHub
       update checks are disabled in Store builds.
    3. Verifies `broker_monitor.exe` exists.
    4. Runs `dart run msix:create --store` to output an unsigned MSIX in `dist/`.
#>

[CmdletBinding()]
param(
    [string]$IdentityName = "",
    [string]$Publisher = "",
    [string]$DisplayName = "",
    [string]$PublisherDisplayName = "",
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

$RootDir = Split-Path -Parent $PSScriptRoot
Set-Location $RootDir

$pubspecContent = Get-Content "pubspec.yaml" -Raw
$versionMatch = [regex]::Match($pubspecContent, '(?m)^\s*version:\s*"?(?<ver>[0-9]+\.[0-9]+\.[0-9]+)(\+[0-9]+)?')
if (-not $versionMatch.Success) {
    throw "Could not determine version from pubspec.yaml"
}
$version = $versionMatch.Groups['ver'].Value
$msixVersion = "$version.0"

$displayNameMatch = [regex]::Match($pubspecContent, '(?m)^\s*display_name:\s*"?(?<val>[^"\r\n#]+)"?')
$pubspecDisplayName = if ($displayNameMatch.Success) { $displayNameMatch.Groups['val'].Value.Trim() } else { "Broker Monitor" }

$pubDisplayMatch = [regex]::Match($pubspecContent, '(?m)^\s*publisher_display_name:\s*"?(?<val>[^"\r\n#]+)"?')
$pubspecPublisherDisplayName = if ($pubDisplayMatch.Success) { $pubDisplayMatch.Groups['val'].Value.Trim() } else { "genexis.dev" }

$resolvedIdentityName = if (-not [string]::IsNullOrWhiteSpace($IdentityName)) { $IdentityName } else { $env:MSSTORE_IDENTITY_NAME }
$resolvedPublisher = if (-not [string]::IsNullOrWhiteSpace($Publisher)) { $Publisher } else { $env:MSSTORE_PUBLISHER }
$resolvedDisplayName = if (-not [string]::IsNullOrWhiteSpace($DisplayName)) {
    $DisplayName
} elseif (-not [string]::IsNullOrWhiteSpace($env:MSSTORE_DISPLAY_NAME)) {
    $env:MSSTORE_DISPLAY_NAME
} else {
    $pubspecDisplayName
}
$resolvedPublisherDisplayName = if (-not [string]::IsNullOrWhiteSpace($PublisherDisplayName)) {
    $PublisherDisplayName
} elseif (-not [string]::IsNullOrWhiteSpace($env:MSSTORE_PUBLISHER_DISPLAY_NAME)) {
    $env:MSSTORE_PUBLISHER_DISPLAY_NAME
} else {
    $pubspecPublisherDisplayName
}

if ([string]::IsNullOrWhiteSpace($resolvedIdentityName)) {
    throw "Missing Microsoft Store Identity Name. Pass -IdentityName or set MSSTORE_IDENTITY_NAME."
}
if ([string]::IsNullOrWhiteSpace($resolvedPublisher)) {
    throw "Missing Microsoft Store Publisher. Pass -Publisher or set MSSTORE_PUBLISHER."
}

Write-Host "==> Broker Monitor Store MSIX ($version / MSIX $msixVersion)" -ForegroundColor Cyan

if (-not $SkipBuild) {
    Write-Host "==> Building Flutter Windows Release (STORE_BUILD=true)..." -ForegroundColor Green
    flutter build windows --release --dart-define=STORE_BUILD=true
    if ($LASTEXITCODE -ne 0) {
        throw "flutter build windows --release --dart-define=STORE_BUILD=true failed with exit code $LASTEXITCODE"
    }
} else {
    Write-Host "==> Skipping Flutter build step (-SkipBuild specified)..." -ForegroundColor Yellow
}

$releaseRunnerDir = "build\windows\x64\runner\Release"
$runnerExe = Join-Path $releaseRunnerDir "broker_monitor.exe"
if (-not (Test-Path $runnerExe)) {
    throw "Expected application binary not found at '$runnerExe'."
}

$distDir = Join-Path $RootDir "dist"
if (-not (Test-Path $distDir)) {
    New-Item -ItemType Directory -Path $distDir | Out-Null
}

$outputName = "broker-monitor-$version-msstore"
$expectedMsixPath = Join-Path $distDir "$outputName.msix"
if (Test-Path $expectedMsixPath) {
    Remove-Item -Path $expectedMsixPath -Force
}

Write-Host "==> Packaging unsigned Microsoft Store MSIX..." -ForegroundColor Green
dart run msix:create `
    --store `
    --build-windows false `
    --version "$msixVersion" `
    --display-name "$resolvedDisplayName" `
    --publisher-display-name "$resolvedPublisherDisplayName" `
    --identity-name "$resolvedIdentityName" `
    --publisher "$resolvedPublisher" `
    --logo-path "macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png" `
    --output-path "$distDir" `
    --output-name "$outputName"

if ($LASTEXITCODE -ne 0) {
    throw "dart run msix:create failed with exit code $LASTEXITCODE"
}

if (-not (Test-Path $expectedMsixPath)) {
    throw "Expected Store MSIX package was not produced at '$expectedMsixPath'."
}

$msixInfo = Get-Item $expectedMsixPath
$sizeMb = [Math]::Round($msixInfo.Length / 1MB, 2)
Write-Host "==> Microsoft Store MSIX ready: $expectedMsixPath ($sizeMb MB)" -ForegroundColor Green
