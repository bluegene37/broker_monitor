# Broker Monitor

A small desktop app for macOS and Windows that watches the UniPaaS broker
monitor page so nobody has to. It polls the page in the background, reads
the two "Last hour Failed" tables, applies your rules to every row, and
raises an alarm the moment a broker needs a restart.

Alerts arrive as a desktop notification, an audible alarm that repeats
until someone acknowledges it, a red tray icon, and optionally a card in a
Microsoft Teams channel or group chat.

Restarting the broker stays a manual job. This app only makes sure you
know about it.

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

1. Every 60 seconds the app fetches the monitor page over HTTP.
2. It reads only the tables whose heading is **Last hour Failed requests**
   or **Last hour Failed App In Use requests**. Other tables on the page,
   including **In Progress Requests**, are ignored even though they have
   an elapse column.
3. Each row (App, Prog, Server, Time, Ela., Status) is tested against your
   rules. A row that matches an alert rule is a failing broker.
4. New failures alert once. A failure that is still on the page at the
   next poll stays quiet, and the app remembers what it has alerted across
   restarts, so old rows are never announced twice. (Settings can turn on
   a repeat after a cooldown.) When a row disappears from the table, a
   recovery notice is sent.
5. If the page cannot be fetched three times in a row, an "unreachable"
   alert is raised so a dead monitor is not mistaken for a quiet one.

The page is only reachable from the office network. When you are off the
network the app shows "Unreachable" and keeps retrying.

## Install

Each platform is built on its own operating system. Ask whoever maintains
the app for the current build, or build it yourself (see
[Development](#development)).

### macOS

1. Open `BrokerMonitor.dmg` (or unzip `Broker Monitor.app`) and drag **Broker Monitor** into **Applications**.
2. The first launch may be blocked because the app is not notarised.
   Right-click the app, choose **Open**, then confirm in the dialog. You
   only need to do this once.
3. Allow notifications when macOS asks, or turn them on later under
   System Settings > Notifications > Broker Monitor.

### Windows

1. Run `BrokerMonitorSetup.exe` to install **Broker Monitor** to your system with desktop and start menu shortcuts (or unzip the release folder to `C:\Tools\BrokerMonitor\`).
2. Run `broker_monitor.exe` (or launch from Start Menu / Desktop). If SmartScreen warns, choose **More info**, then **Run anyway**.
3. To start it with Windows, check the startup option in the installer or drop a shortcut to the `.exe` into `shell:startup`.

### Where it lives

Closing the window does not quit the app. It keeps polling in the tray
(the menu bar on macOS, the notification area on Windows). Click the icon
to bring the window back. Use the tray menu to poll now, acknowledge the
alarm, or quit.

## First run

1. Open **Settings** (gear icon) and check the **Monitor URL**. The
   default points at the team's broker monitor page; change it here if
   the page ever moves.
2. Click **Poll now** (refresh icon). The status line should say "Last
   poll ... s ago" and the "All watched rows" section should list the rows
   from the two Failed tables.
3. Open **Rules** (list icon). One rule is created for you:

       Failed broker - restart needed
       Table contains 'failed' AND Elapse is at or below 1
       critical, all actions on

   That is the team's existing "restart when Ela. is 0 or 1" convention.
4. Optionally set up Teams (below) and click **Send test to Teams**.

You are done. Leave the app running.

## Rules

Rules decide which rows alert and what happens when they do. Open them
from the list icon in the toolbar. For a comprehensive team reference and recipes, see [Rules Guide](docs/RULES.md).

A rule has:

| Part | Meaning |
|---|---|
| Name | Shown in notifications and as the Teams card title |
| Kind | **Alert** raises alerts. **Ignore** drops matching rows before any alert rule sees them (use it to mute a server during maintenance). |
| Conditions | Field, operator, value. **All** conditions must match. Make two rules if you need OR. |
| Severity | critical, warning, or info. Controls colour and whether the alarm repeats. |
| Actions | Desktop notification, Sound, Teams. Each can be switched off per rule. |
| Repeat after | Minutes before an ongoing failure alerts again. Blank uses the global setting. |

Fields are the six columns: Table, App, Program, Server, Time, Status,
plus Elapse as a number. Text operators (contains, equals, starts with,
regex, and their negations) ignore case. Elapse operators are at or
below, below, exactly, at or above, above, and "is empty / not a number".

Examples:

- Alert on timeouts: `Status equals TIMEOUT`, severity warning.
- Mute WEB3 while it is being patched: kind Ignore, `Server equals WEB3`.
- A broker that never finished: `Elapse is empty / not a number`.
- Only one application: `App contains ProPest AND Elapse is at or below 1`.

The editor has a **test panel** at the bottom. It runs the rule you are
editing against the rows from the last poll, or against a preview file if
one is open, and lists what would match. Check it before you save.

**Sharing rules.** Export writes the whole rule set to a JSON file; Import
replaces the current rules with the file's contents after a confirmation.
Keep one exported file for the team so every install alerts the same way.

## Alarm

Critical rules with **Sound** on play a short tone when they fire and
repeat it every 60 seconds until someone clicks **Acknowledge alarm**, in
the toolbar or the tray menu. Acknowledging silences the current set of
failing brokers only. If a different broker starts failing, the alarm
comes back.

Warning and info rules play the tone once and do not repeat.

The master switch, the repeat toggle, and the interval are under
Settings > Alarm.

## Teams alerts

Alerts post to Teams through a Workflows webhook. One webhook is used for
all rules; each rule chooses whether it posts.

### Create the webhook

1. In Teams, open the channel and click the three dots next to its name,
   then **Workflows**. For a group chat, open the chat and choose Workflows
   from its three-dot menu instead.
2. Search for "webhook" and pick **Post to a channel when a webhook
   request is received** (or **Post to a chat when a webhook request is
   received**).
3. Sign in if asked, name the flow, choose the team and channel, and click
   **Add workflow**.
4. Copy the URL Teams shows. It is only shown once, and anyone holding it
   can post to that channel, so keep it private and never commit it.

### Connect the app

1. Settings > paste the URL into **Teams webhook URL**.
2. Switch on **Post to Teams**.
3. Click **Send test to Teams**. A card titled "Failed broker - restart
   needed" should appear within a few seconds.

### If the test fails with "WorkflowTriggerIsNotEnabled"

The flow exists but is switched off ("Suspended"). Go to
https://make.powerautomate.com, open **My flows**, find the flow, and
choose **Turn on**. If that fails, **Edit** the flow, click the "Post
card" step, sign the Teams connection in again, **Save**, then turn it on.
The webhook URL does not change.

Cards are titled with the rule name, coloured by severity, and carry one
block per broker with Program, Server, App, Elapse, Status, and Table,
plus an **Open monitor** button.

## Settings reference

| Setting | Default | Notes |
|---|---|---|
| Monitor URL | the team's broker monitor page | Change here if the page moves |
| Poll every | 60 s | Minimum 10 |
| Request timeout | 90 s | The page is slow; keep this generous |
| Repeat alerts for ongoing failures | off | On: alert again after the cooldown below |
| Repeat after | 15 min | Only when repeats are on; a rule can override |
| Table headings to read | Last hour Failed requests, Last hour Failed App In Use requests | Comma-separated, any may match, case-insensitive |
| Table indexes to watch | blank | Advanced: restrict by table position |
| Play alarm sound | on | Master switch |
| Repeat until acknowledged | on, every 60 s | Critical rules only |
| Desktop notifications | on | |
| Post to Teams | off | Turns on once a webhook is entered |
| Alert when the page is unreachable | on | After 3 failed fetches |

## Troubleshooting

**Status says "No matching tables found on the page".** The page layout
changed or the URL points somewhere else. Open the page in a browser, use
View Source, save it as `.html`, and load it with the **Preview** button
(file icon). The preview shows exactly what the parser reads. Adjust
"Table headings to read" in Settings if the headings were renamed.

**Rows appear but nothing alerts.** Open Rules and check the switch on
each rule. The status line says "No alert rules are enabled" when they
are all off. Use the editor's test panel to see what a rule matches.

**A rule shows "Invalid".** Usually a bad regular expression. Invalid
rules are skipped and listed in a banner on the home page until fixed.

**No sound.** Check Settings > Play alarm sound, the rule's Sound action,
and that the rule is critical if you expected it to repeat.

**Teams returns 400 or 401.** See the Teams section above. A 404 usually
means the URL was truncated when pasting.

**Unreachable at home.** Expected. The page only resolves on the office
network or VPN.

The **Activity log** at the bottom of the home page records every poll,
alert, and delivery failure with a timestamp.

## Development

Flutter desktop app. Requires Flutter 3.47 or newer with the macOS or
Windows desktop target enabled.

```
flutter pub get
flutter run -d macos
flutter run -d windows
```

Run the analyzer and the unit tests with the usual Flutter commands
(`analyze` and `test`). The tests cover the page parser, rule model and
evaluator, rules storage, alert engine, alarm scheduler, settings, and the
Teams card builder. There are no network calls in the tests.

### Release builds & Installers

#### macOS

1. Build the release bundle:
   ```bash
   flutter build macos --release
   ```
2. Package into a distributable DMG installer:
   ```bash
   ./tools/create_dmg.sh
   ```
   This generates `build/macos/BrokerMonitor.dmg` containing **Broker Monitor** and an `/Applications` drag-and-drop shortcut.

#### Windows

1. Build the release binaries:
   ```bash
   flutter build windows --release
   ```
2. Compile the installer using [Inno Setup 6](https://jrsoftware.org/isinfo.php):
   - Open `windows/installer/broker_monitor.iss` in Inno Setup Compiler and click **Compile** (or run `iscc windows/installer/broker_monitor.iss`).
   - The installer output is saved to `build\windows\installer\BrokerMonitorSetup.exe`.
   - The installer sets up Start Menu and Desktop shortcuts, embeds the official app icon, and offers an optional auto-startup configuration.

### Project layout

| Path | Purpose |
|---|---|
| `lib/src/parser/` | HTML table parser, heading filter |
| `lib/src/rules/` | Rule model, evaluator, JSON store and default rule |
| `lib/src/alerts/` | Alert state machine (new, ongoing, recovered, unreachable) |
| `lib/src/alarm/` | Repeat-until-acknowledged scheduler and sound playback |
| `lib/src/notify/` | Desktop notifications and Teams Adaptive Cards |
| `lib/src/monitor_controller.dart` | Poll loop that wires everything together |
| `lib/src/ui/` | Home page, Rules page, rule editor, Settings dialog, Splash screen |
| `lib/src/tray_service.dart` | Tray icon and menu |
| `assets/tray/`, `assets/sound/` | Tray icons, sound files, and app icon |
| `tools/make_icon.py` | Regenerates the app icon for macOS, Windows, and in-app assets |
| `tools/create_dmg.sh` | Builds distributable macOS `.dmg` installer disk image |
| `windows/installer/` | Inno Setup script for Windows installer (`.iss`) |

### App icon

```bash
python3 tools/make_icon.py
```

Renders the icon with Pillow and writes every macOS size into the asset
catalog, the Windows `.ico`, and `assets/app_icon.png` for Flutter in-app display.
Colours and stroke widths are constants at the top of the script.
