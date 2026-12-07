# Releasing Broker Monitor

Release guide for **macOS** (signed and notarized `.dmg` published on GitHub Releases)
and **Windows** (unsigned `--store` `.msix` submitted to Microsoft Partner Center).

App identity: `dev.genexis.brokerMonitor` · Publisher: `genexis.dev`

## Versioning

Update these three values in lockstep before tagging a release (enforced by tests):

1. `version:` in [pubspec.yaml](pubspec.yaml) (`X.Y.Z+B`, e.g. `1.0.0+1`)
2. `AppInfo.appVersion` in [lib/src/app_info.dart](lib/src/app_info.dart) (`X.Y.Z`, without `+B`)
3. `msix_config.msix_version` in [pubspec.yaml](pubspec.yaml) (`X.Y.Z.0`, four segments with trailing `0` for Microsoft Store)

## In-app macOS updater contract

Non-Store builds query `https://api.github.com/repos/bluegene37/broker_monitor/releases/latest`
at most once every 24 hours (or on demand via **Check for updates**):

1. Release tags must be semver (`vX.Y.Z`).
2. The GitHub Release must include a `.dmg` asset containing `Broker Monitor.app`.
3. `AppInfo.appVersion` must match the shipped version without `+build`.
4. Microsoft Store builds compile with `--dart-define=STORE_BUILD=true`, which
   disables GitHub update checks and installers at compile time.

## Automated release via GitHub Actions

1. Bump versions and verify locally:
   ```bash
   flutter analyze --no-fatal-infos
   flutter test
   ```
2. Commit, tag, and push:
   ```bash
   git tag v1.0.0
   git push origin main --tags
   ```
3. [`.github/workflows/release.yml`](.github/workflows/release.yml) runs:
   - `macos`: builds, signs, notarizes, and staples `build/macos/BrokerMonitor-<version>.dmg`.
   - `windows-store-msix`: builds with `STORE_BUILD=true` and packages `dist/broker-monitor-<version>-msstore.msix` when Store identity secrets are configured.
   - `release`: attaches `BrokerMonitor-*.dmg` to the GitHub Release.
   - `publish-windows-store`: uploads and submits the `.msix` to Microsoft Partner Center when Store publishing secrets are configured (supports `workflow_dispatch` with `publish_to_store` and `store_draft` inputs).

## Building locally

### macOS DMG

```bash
bash scripts/build_macos_dmg.sh
# Output: build/macos/BrokerMonitor-<version>.dmg
```

For signed and notarized local builds, provide a Developer ID Application
identity (`MACOS_SIGN_IDENTITY`) and either a stored notarytool profile
(`MACOS_NOTARY_PROFILE`), App Store Connect API key (`APPLE_API_KEY_PATH`,
`APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`), or Apple ID credentials
(`APPLE_ID`, `APPLE_APP_PASSWORD`, `APPLE_TEAM_ID`).

### Microsoft Store MSIX (on Windows)

```powershell
$env:MSSTORE_IDENTITY_NAME = "<YOUR_MSSTORE_IDENTITY_NAME>"
$env:MSSTORE_PUBLISHER = "CN=<YOUR-PUBLISHER-GUID>"
.\scripts\build_windows_store_msix.ps1
# Output: dist\broker-monitor-<version>-msstore.msix
```

The `--store` MSIX package is unsigned by design; Microsoft signs it upon
Partner Center ingestion. Do not distribute the unsigned Store MSIX directly.

## Required GitHub Actions Secrets

Configure these under **Settings > Secrets and variables > Actions** in
`bluegene37/broker_monitor`.

### macOS Signing & Notarization

| Secret | Description |
|---|---|
| `MACOS_CERT_BASE64` | Base64-encoded `.p12` containing your `Developer ID Application` certificate and private key |
| `MACOS_CERT_PASSWORD` | Password protecting the `.p12` archive |
| `MACOS_SIGN_IDENTITY` | Optional exact signing identity string (auto-detected from keychain if omitted) |
| `APPLE_API_KEY_BASE64` | Base64-encoded App Store Connect API `.p8` key (recommended for notarization) |
| `APPLE_API_KEY_ID` | App Store Connect API Key ID |
| `APPLE_API_ISSUER_ID` | App Store Connect Issuer UUID |
| `APPLE_ID` | Alternative Apple ID email (used if API key secrets are not set) |
| `APPLE_APP_PASSWORD` | App-specific password for `APPLE_ID` |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID (`<YOUR_TEAM_ID>`) |

### Microsoft Store Packaging & Publishing

| Secret | Description |
|---|---|
| `MSSTORE_IDENTITY_NAME` | Partner Center `Package/Identity/Name` |
| `MSSTORE_PUBLISHER` | Partner Center `Package/Identity/Publisher` (`CN=<YOUR-PUBLISHER-GUID>`) |
| `MSSTORE_DISPLAY_NAME` | Reserved Store display name (`Broker Monitor`) |
| `MSSTORE_PUBLISHER_DISPLAY_NAME` | Partner Center `Package/Properties/PublisherDisplayName` (`genexis.dev`) |
| `AZURE_AD_TENANT_ID` | Azure AD Tenant ID linked to Partner Center |
| `STORE_SELLER_ID` | Partner Center Seller ID |
| `AZURE_AD_CLIENT_ID` | Azure AD App Registration Client ID |
| `AZURE_AD_CLIENT_SECRET` | Azure AD App Registration Client Secret |
| `STORE_PRODUCT_ID` | Microsoft Store Product ID (`9N...`) |
