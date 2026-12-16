<div align="center">
  <img src="assets/app-icon.png" alt="Not100 icon" width="96" height="96">
  <h1>Not100 — MacBook Battery Limiter</h1>
  <p><strong>Stop cooking your plugged-in MacBook battery at 100%. Native AppleSMC limits, Heat Guard &amp; Outage Protection.</strong></p>
  <p>
    <a href="https://not100.pages.dev/"><strong>Website</strong></a> ·
    <a href="https://github.com/not100mac/Not100/releases/latest/download/Not100-1.2.3.dmg"><strong>Download v1.2.3 (.dmg)</strong></a> ·
    <a href="https://github.com/not100mac/Not100/issues"><strong>Report a Bug</strong></a>
  </p>
</div>

<p align="center">
  <img src="assets/dashboard-overview.png" alt="Not100 Dashboard Overview showing 45 percent hold limit, 3-way wattage flow, cell health, sailing window slider, and active safeguards" width="860">
</p>

## About This Repository

**Not100** is a native SwiftUI &amp; IOKit macOS utility (`macOS 14+`, Apple Silicon M1–M5). Following the same release structure as AlDente's public repo, this repository hosts:
* **Compiled Releases:** Download `Not100-1.2.3.dmg` from [Releases](https://github.com/not100mac/Not100/releases) or [not100.pages.dev](https://not100.pages.dev/).
* **Open Helper Tools:** The AppleSMC wrapper &amp; shell automation daemons live in `helper/` and `install.sh`.
* **Issues &amp; Discussions:** Bug reports, hardware feedback, and feature requests.

*(The Pro licensing &amp; SwiftUI app source is closed-source; all core charge-limiting functionality works free forever in the distributed build.)*

---

## Features: Free vs Pro

| Capability | Free | Pro (7-Day Free Trial / Lifetime) |
| :--- | :---: | :---: |
| **AppleSMC Charge Limit (40%–100%)** | ✅ | ✅ |
| **Sailing Mode Hysteresis &amp; Watchdog Daemon** | ✅ | ✅ |
| **One-Time Top Up to 100% &amp; Discharge** | ✅ | ✅ |
| **Clamshell &amp; Sleep/Wake Charge Guard** | ✅ | ✅ |
| **Customizable Global Keyboard Shortcuts** | ✅ | ✅ |
| **Live AC → System Wattage, Charger Info &amp; Cell Health** | ✅ | ✅ |
| **Heat Guard Auto-Pause (&gt;= 35 °C) &amp; Custom Alerts** | Status only | ✅ |
| **Grid Outage Auto-Buffer &amp; Calibration Reminders** | Outage log | ✅ |
| **Auto-Discharge on Target Drop &amp; Auto Low Power Mode** | — | ✅ |
| **Top-Up Auto-Resume &amp; Safe Discharge Floor** | — | ✅ |
| **Editable Weekday Schedules &amp; Apple Shortcuts** | — | ✅ |
| **Top Energy Apps &amp; Background App Throttling** | — | ✅ |
| **Guided Calibration &amp; MagSafe LED Control** | — | ✅ |
| **Activation Limit** | Unlimited Free | **Up to 3 Macs** (transferable via Deactivate) |

*Start a **7-day Pro Trial (no email required)** directly inside **Not100 → Dashboard → Settings**, or **[Buy Pro Lifetime ($15 · Up to 3 Macs) on Gumroad](https://manalimanjare.gumroad.com/l/not100)**.*

---

## Installation (Apple Silicon M1–M5 · macOS 14+)

### 1. Install `Not100.app`
Install via Homebrew (recommended — `--no-quarantine` avoids Gatekeeper prompts on first launch &amp; updates):
```bash
brew install --cask --no-quarantine not100mac/tap/not100
```
Or download [**`Not100-1.2.3.dmg`**](https://github.com/not100mac/Not100/releases/latest/download/Not100-1.2.3.dmg) and drag **`Not100.app`** into **`/Applications`** (choose **Replace** when updating).

Because `v1.2.3` is a direct community GitHub build without Apple's paid notarization stamp yet, browser downloads may trigger *"Apple could not verify Not100.app"* on first launch (click **Done** — **never** the blue *Move to Trash* button — then clear it in 5 seconds):
* **GUI:** *System Settings → Privacy &amp; Security → Open Anyway*
* **Terminal:**
  ```bash
  xattr -r -d com.apple.quarantine /Applications/Not100.app
  ```

### 2. Enable the AppleSMC &amp; Watchdog Helper (one-time)
Click **Install Helper** inside **Not100 → Dashboard → Settings &amp; Setup** for a native one-click macOS administrator prompt (no Terminal needed), or inspect and run directly:
```bash
curl -fsSL https://raw.githubusercontent.com/not100mac/Not100/main/install.sh | bash
```
*(Prompts once for your administrator password to install `/usr/local/bin/battery`, `/usr/local/bin/smc`, LaunchAgents, and passwordless `sudoers` rules.)*

### Clean Uninstall
To completely remove Not100, re-enable normal macOS charging, and unload all helper LaunchAgents &amp; binaries:
```bash
curl -fsSL https://raw.githubusercontent.com/not100mac/Not100/main/uninstall.sh | bash
```
*(If you activated a Pro license, click **Deactivate Mac** inside **Not100 → Settings** first to free your slot.)*

---

## Offline Licensing &amp; Privacy
* Zero analytics trackers.
* Trial &amp; Pro license keys verify once online and work offline afterward with zero telemetry.
* Each lifetime key activates on **up to 3 Macs** and can be transferred anytime with **Deactivate Mac**.

## Credits
The low-level CLI and `smc` helper build upon MIT-licensed open-source work from [`actuallymentor/battery`](https://github.com/actuallymentor/battery) and [`SMCKit`](https://github.com/beltex/SMCKit).
