# Privacy Policy — Broker Monitor

**Publisher:** genexis.dev  
**Application:** Broker Monitor  

## Overview

Broker Monitor is a local desktop monitoring utility for macOS and Windows.
Your configuration, alert rules, and endpoint lists remain on your device.

## Data Stored Locally

Broker Monitor stores settings, alert rules, client URL lists, and active
incident deduplication state locally on your machine using OS preferences
storage (`SharedPreferences`). No account, sign-in, or cloud sync is used.

## Network Requests

Broker Monitor only makes outbound network requests to:

1. **User-configured broker monitor URLs** to read broker status tables or
   JSON feeds.
2. **User-configured client endpoint URLs** to perform HTTP health checks.
3. **User-configured Microsoft Teams webhook URLs** when Teams alerts are
   explicitly enabled by the user.
4. **Public connectivity canary URLs** only when a fetch fails with a
   network error, to distinguish local internet loss from a remote outage.
5. **GitHub Releases API (`api.github.com`)** in direct macOS builds to check
   for application updates and download `.dmg` releases. This is disabled in
   Microsoft Store builds, where updates are handled exclusively by the
   Microsoft Store.

## Telemetry and Tracking

Broker Monitor collects **zero** analytics, crash telemetry, advertising
identifiers, or usage tracking, and shares no data with third parties.

## Contact

Questions or issues can be reported at:
https://github.com/bluegene37/broker_monitor/issues
