# Broker Monitor

[![CI](https://github.com/bluegene37/broker_monitor/actions/workflows/ci.yml/badge.svg)](https://github.com/bluegene37/broker_monitor/actions/workflows/ci.yml)
[![Release](https://github.com/bluegene37/broker_monitor/actions/workflows/release.yml/badge.svg)](https://github.com/bluegene37/broker_monitor/actions/workflows/release.yml)
[![Platform](https://img.shields.io/badge/Platform-macOS%20%7C%20Windows-2563EB?style=flat-square)](#install)

A desktop app for macOS and Windows that watches UniPaaS broker monitor
pages and client endpoints in the background, evaluates customizable rules,
and raises alerts the moment a broker needs a restart or an endpoint goes
down.

Alerts arrive as desktop notifications, an audible alarm that repeats until
acknowledged, a red tray icon, and optional Microsoft Teams Adaptive Cards.

## Contents

- [How it works](#how-it-works)
- [Install](#install)
- [First run](#first-run)
- [Rules](#rules)
- [Alarm](#alarm)
- [Teams alerts](#teams-alerts)
- [Settings reference](#settings-reference)
- [Troubleshooting](#troubleshooting)
- [Development](#development)

## How it works

1. Every 60 seconds (configurable) the app fetches your configured broker
   monitor page over HTTP or parses a WebBrokerMonitorV2 JSON endpoint.
2. By default it reads tables matching **Last hour Failed requests**,
   **Last hour Failed App In Use requests**, and **Long Requests (>10 secs)**.
3. Each row (`App`, `Prog`, `Server`, `Time`, `Ela.`, `Status`) is tested
   against your rule set.
4. New failures alert once and remember alerted incidents across restarts
   (with optional repeat cooldowns). When rows clear, a recovery notice is
   dispatched.
5. If the monitor page fails to load three times in a row, an unreachable
   alert is raised so a dead monitor is not mistaken for a quiet one.
6. The **Client URLs** module runs HTTP health checks on your configured
   endpoint URLs and can verify base URL availability before alerting on
   broker failures.

## Install

| Platform | Distribution | Notes |
|---|---|---|
| **macOS** | [GitHub Releases](https://github.com/bluegene37/broker_monitor/releases/latest) (`BrokerMonitor-<version>.dmg`) | Signed and notarized `.dmg`. Includes built-in update checks and in-place DMG updates. |
| **Windows** | Microsoft Store | Packaged as a Store-signed MSIX (Store handles app updates automatically). |

### macOS

1. Download the latest `BrokerMonitor-<version>.dmg` from
   [GitHub Releases](https://github.com/bluegene37/broker_monitor/releases/latest).
2. Open the `.dmg` and drag **Broker Monitor** into **Applications**.
3. Launch **Broker Monitor** and allow notifications when macOS prompts, or
   enable them under **System Settings > Notifications > Broker Monitor**.
4. Future releases can be downloaded and installed directly from inside the
   app via the **Check for updates** toolbar button or automatic update prompt.

### Windows

Install **Broker Monitor** from the Microsoft Store. Updates are delivered
automatically through the Microsoft Store.

### Tray behavior

Closing the window does not quit the app. It keeps polling in the menu bar
(macOS) or notification area (Windows). Click the tray icon to bring the
window back, or use its menu to poll now, acknowledge alarms, or quit.

## First run

1. Open **Settings** (gear icon) and enter your **Primary Broker URL**
   (for example `https://broker-monitor.example.com/`) plus an optional
   **Secondary Broker URL (Fallback)**.
2. Click **Poll now** (refresh icon). The status bar will show the last poll
   result and **All watched rows** will list rows from matching tables.
3. Open **Client URLs > Edit URLs** to paste the client base URLs you want
   to monitor (one per line, optionally with `| Alias1, Alias2` to map
   broker `App` names).
4. Open **Rules** (list icon) to review or customize the default alert rules.
5. Optionally configure **Teams Webhooks & Chats** in **Settings** and click
   **Test Webhook**.

## Rules

Rules decide which rows trigger alerts and what actions fire. Open them from
the list icon in the toolbar. For detailed rule options and examples, see the
[Rules Guide](docs/RULES.md).

A rule has:

| Part | Meaning |
|---|---|
| Name | Shown in notifications and as the Teams card title |
| Kind | **Alert** raises alerts. **Ignore** drops matching rows before any alert rule sees them (useful for muting a server during maintenance). |
| Conditions | Field, operator, value. **All** conditions must match. Create multiple rules if you need OR logic. |
| Severity | `critical`, `warning`, or `info`. Controls badge colour and whether the alarm repeats. |
| Actions | Desktop notification, Sound, Teams. Each can be toggled per rule. |
| Client URL verification | Optional check verifying the matched client base URL is also down before alerting. |
| Repeat after | Minutes before an ongoing failure alerts again. Blank uses the global setting. |

**Sharing rules.** Export writes your rule set to a JSON file; Import replaces
the current rules after confirmation so a team can share one configuration.

## Alarm

Critical rules with **Sound** enabled play a tone when triggered and repeat
it every 60 seconds until someone clicks **Acknowledge alarm** in the toolbar
or tray menu. Acknowledging silences the current failing set only; new
failures raise the alarm again.

Warning and info rules play the tone once without repeating.

## Teams alerts

Alerts post to Microsoft Teams through a Workflows webhook. You can configure
one or more named webhooks in **Settings** and enable/disable them per chat.

### Create the webhook

1. In Teams, open the channel or group chat, click `...` and choose
   **Workflows**.
2. Search for **webhook** and pick **Post to a channel when a webhook
   request is received** (or **Post to a chat when a webhook request is
   received**).
3. Name the flow, choose the destination team/channel, and click **Add
   workflow**.
4. Copy the generated webhook URL and keep it private.

### Connect the app

1. Open **Settings > Teams Webhooks & Chats**, click **Add Webhook**, and
   paste the URL.
2. Enable **Post to Teams** and click **Test Webhook** to verify delivery.

If Teams returns `WorkflowTriggerIsNotEnabled`, open
`https://make.powerautomate.com`, find the flow under **My flows**, and turn
it back on.

## Settings reference

| Setting | Default | Notes |
|---|---|---|
| Primary Broker URL | blank | HTTP/HTTPS URL of your UniPaaS broker monitor page |
| Secondary Broker URL (Fallback) | blank | Optional fallback URL tried automatically when primary fails or stalls |
| Poll every | 60 s | Minimum 10 |
| Request timeout | 90 s | Keep generous for slow monitor pages |
| Repeat alerts for ongoing failures | off | On: re-alert after cooldown |
| Repeat after | 15 min | Global cooldown when repeats are on |
| Table headings to read | Last hour Failed requests, Last hour Failed App In Use requests, Long Requests (>10 secs) | Comma-separated substrings, case-insensitive |
| Table indexes to watch | blank | Optional zero-based table index filter |
| Play alarm sound | on | Master switch |
| Repeat until acknowledged | on, every 60 s | Critical rules only |
| Desktop notifications | on | OS-native alerts |
| Post to Teams | off | Requires at least one enabled webhook |
| Alert when Broker URL is unreachable or down | on | Triggers Desktop, Teams, alarm sound, and tray after consecutive failed polls (also toggleable on dashboard via **URL Alerts**) |
| Alert after (consecutive failed polls) | 3 | Minimum 1; configured under Settings > Broker Monitoring & URLs |

**Backup & Restore.** Open **Settings > Backup & Restore** to export or
import all Settings, Rules, and Client URLs in a single
`broker-monitor-config.json` file. Secret Teams webhook URLs are omitted from
exports and preserved locally when matching chats exist on import.

## Troubleshooting

- **Status says "No broker monitor URL configured".** Open **Settings** and
  enter your Primary Broker URL, or switch off **Broker Tables** in the
  toolbar if you only want Client URL monitoring.
- **Status says "No matching tables found on the page".** Save the page HTML
  from your browser and load it with the **Preview** button (file icon) to
  inspect parsed tables and adjust **Table headings to read** in Settings.
- **Rows appear but nothing alerts.** Check enabled toggles under **Rules**
  and use the rule editor's live test panel.
- **A rule shows "Invalid".** Usually a malformed regular expression; invalid
  rules are skipped until fixed.

## Development

Flutter desktop app. Requires Flutter stable with macOS or Windows desktop
support enabled.

```bash
flutter pub get
flutter run -d macos
flutter run -d windows
```

Run static analysis and unit/widget tests:

```bash
flutter analyze --no-fatal-infos
flutter test
```

See [RELEASING.md](RELEASING.md) for local DMG / Microsoft Store MSIX packaging,
code signing, notarization, and GitHub Actions release secrets, and
[PRIVACY.md](PRIVACY.md) for the privacy policy.

### Project layout

| Path | Purpose |
|---|---|
| `lib/src/app_info.dart` | Central app name, version, publisher, and `STORE_BUILD` flag |
| `lib/src/parser/` | HTML table and WebBrokerMonitorV2 JSON parser |
| `lib/src/rules/` | Rule model, evaluator, JSON store, and default rules |
| `lib/src/alerts/` | Alert state machine (new, ongoing, recovered, unreachable) |
| `lib/src/alarm/` | Repeat-until-acknowledged scheduler and sound playback |
| `lib/src/client_monitor/` | Synthetic client URL monitoring and internet canary checks |
| `lib/src/notify/` | Desktop notifications and Teams Adaptive Cards |
| `lib/src/update/` | GitHub Releases checker and macOS in-place DMG installer |
| `lib/src/ui/` | Dashboard, Client URLs view, Rules page, Settings, Update UI |
| `scripts/` | macOS signing/DMG (`build_macos_dmg.sh`) and Store MSIX (`build_windows_store_msix.ps1`) scripts |
| `.github/workflows/` | GitHub Actions CI and Release workflows |
