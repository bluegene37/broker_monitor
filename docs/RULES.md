# Broker Monitor - Rules Guide

This document explains how alerting rules work in **Broker Monitor**, how to configure them, and best practices for the team.

---

## 1. Why We Filter by Elapse (`Ela.`)

In UniPaaS broker monitor pages, multiple types of failed requests appear in the **Last hour Failed requests** tables:

| Elapse (`Ela.`) | What Happened | Action Needed |
| :--- | :--- | :--- |
| **`0` (or `1`) second** | **Immediate Broker Crash / Dead Broker**<br>The broker instance terminated immediately when receiving a request or was already down. | 🚨 **Alert & Restart Broker** |
| **`10+` seconds** | **Normal Request Timeout / App Error**<br>The broker processed the request but hit a database/network timeout or application error. The broker is still alive. | ℹ️ Do not restart; investigate app logs if recurring. |

> **Key Rule:** We only alert on immediate failures (`Ela. = 0` or `<= 1`). Higher elapsed times (`10`, `11`, etc.) are ignored by default.

---

## 2. The Default Team Rule

Every new installation starts with this default rule:

* **Name:** `Failed broker - restart needed`
* **Kind:** `Alert`
* **Severity:** `Critical`
* **Conditions (All must match):**
  1. `Table` contains `'failed'`
  2. `Elapse` is at or below `1` *(or `0` if strictly alerting on zero)*
* **Actions:**
  * 🔔 **Desktop Notification:** On
  * 🔊 **Sound Alarm:** On *(Repeats every 60s until acknowledged)*
  * 💬 **Teams Webhook:** On
  * 🔴 **Tray Icon:** Switches from green to red

---

## 3. Rule Components

To view or edit rules, click the **Rules** icon (📋) in the app toolbar.

### A. Rule Kinds
* **Alert:** Triggers notifications, sounds, and Teams alerts when matched.
* **Ignore:** Silently drops matching rows **before** any alert rule evaluates them. Use this during server maintenance or when muting noisy test apps.

### B. Severities
| Severity | UI Color | Sound Behavior | Use Case |
| :--- | :--- | :--- | :--- |
| **Critical** | Red | Repeats every 60s until someone clicks **Acknowledge alarm** | Broker down / restart required |
| **Warning** | Amber / Orange | Chimes once, does not repeat | Transient issue, timeouts |
| **Info** | Blue | Quiet entry in log, optional single chime | Background tracking |

### C. Available Fields & Match Operators
All conditions in a rule use **AND** logic (every condition must match for the rule to trigger).

| Field | Description | Supported Operators |
| :--- | :--- | :--- |
| **Table** | The heading of the table (e.g. `Last hour Failed requests`) | `contains`, `does not contain`, `equals`, `does not equal`, `starts with`, `matches regex` |
| **App** | Application / company name (e.g. `ProPest`, `mitsubishirail`) | `contains`, `equals`, `starts with`, `matches regex` |
| **Program** | Program or service called (e.g. `WebEmailFileLite`, `master`) | `contains`, `equals`, `starts with`, `matches regex` |
| **Server** | Specific web or broker node (e.g. `WEB3`, `WEB18`) | `contains`, `equals`, `does not equal` |
| **Time** | Timestamp of the event (`HH:mm:ss`) | `contains`, `starts with`, `matches regex` |
| **Elapse** | Numeric elapsed time in seconds | `is at or below`, `is below`, `is exactly`, `is at or above`, `is above`, `is empty / not a number` |
| **Status** | Status text (e.g. `FAIL`, `TIMEOUT`) | `equals`, `contains`, `does not equal` |

*(All text operators are case-insensitive).*

---

## 4. Common Recipes

### 1. Alert Strictly on 0 Seconds (Zero Elapse Only)
If you want to ensure `1s` never triggers:
* **Table** contains `failed`
* **Elapse** is exactly `0` *(or `is at or below 0`)*

### 2. Muting a Server During Maintenance
To prevent alarms while a web node is being restarted or patched:
* **Kind:** `Ignore`
* **Condition:** `Server equals WEB3`

### 3. Monitoring a High-Priority App Separately
To post to a dedicated channel or give a specific app immediate visibility:
* **Kind:** `Alert`
* **Severity:** `Critical`
* **Condition 1:** `App equals ProPest`
* **Condition 2:** `Elapse is at or below 0`

### 4. Catching Frozen / Hanging Brokers
If a broker crashed without writing an elapsed duration:
* **Condition:** `Elapse is empty / not a number`

---

## 5. Testing & Sharing Rules

* **Test Against Live Data:** At the bottom of the **Edit Rule** dialog, the test panel displays how many rows from the last poll (or opened HTML preview) match your draft conditions in real-time.
* **Exporting Rules:** Click the **Export** icon (⬇️) in the Rules page to save rules to a `broker-monitor-rules.json` file.
* **Importing Rules:** Click the **Import** icon (⬆️) to load shared team rules across all machines.
