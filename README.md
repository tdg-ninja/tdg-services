# TDG Services

A macOS menu bar app + desktop widget that monitors personal automation services.

## What it does

- **Menu bar app** — click the `⊞` icon to see all service statuses in a popover
- **Desktop widget** — always-visible dashboard on the desktop (macOS 14+ Sonoma)
- Services write JSON status files; the app and widget read them automatically

## Architecture

```
External services (node, python, etc.)
  └─ write → ~/.tdg-services/status/<name>.json
  └─ write → ~/Library/Group Containers/XCB4X8L55L.com.tdgendor.tdg-services/status/<name>.json

TDGServices (menu bar app, not sandboxed)
  └─ reads ~/.tdg-services/status/
  └─ syncs to group container on open/refresh

TDGServicesWidget (sandboxed WidgetKit extension)
  └─ reads group container, refreshes every 5 min
```

## Services

| Service | Repo | Status file |
|---------|------|-------------|
| note-extractor | [note-extractor](https://github.com/tdg-ninja/note-extractor) | `note-extractor.json` |

---

## Setting up on a new Mac

### 1. Prerequisites

```bash
# Xcode (full, not just Command Line Tools) — install from App Store
# Then:
brew install xcodegen
```

Verify Xcode is installed:
```bash
xcodebuild -version
```

### 2. Clone the repo

```bash
git clone https://github.com/tdg-ninja/tdg-services ~/Documents/GitHub/tdg-services
cd ~/Documents/GitHub/tdg-services
```

### 3. Find your Team ID

Your Apple Developer Team ID is embedded in the App Group identifier. If you've previously installed this app, check:

```bash
ls ~/Library/Group\ Containers/ | grep tdgendor
# e.g. XCB4X8L55L.com.tdgendor.tdg-services
#      ^^^^^^^^^^
#      This prefix is your Team ID
```

If this is a fresh machine (no prior install), find it from your signing certificate:

```bash
security find-identity -v -p codesigning | grep "Apple Development"
# Apple Development: your@email.com (TEAMID_HERE)
```

> **Note:** For a Personal Team (free Apple ID), the Team ID in `security find-identity` may differ from the one Xcode uses for App Groups. The authoritative source is the prefix in `~/Library/Group Containers/` after the first build.

### 4. Update the Team ID in ServiceStatus.swift

Open `Shared/ServiceStatus.swift` and update the constant at the top:

```swift
private let kAppGroup = "YOUR_TEAM_ID.com.tdgendor.tdg-services"
```

Replace `XCB4X8L55L` with your actual Team ID.

### 5. Generate the Xcode project

```bash
xcodegen generate
```

This creates `TDGServices.xcodeproj` from `project.yml`. Re-run this any time `project.yml` changes.

### 6. Open in Xcode and set signing

```bash
open TDGServices.xcodeproj
```

In Xcode:
1. Click the **TDGServices** project (blue icon) in the left sidebar
2. Select the **TDGServices** target → **Signing & Capabilities** tab
3. Set **Team** to your Apple ID / developer account
4. Repeat for the **TDGServicesWidget** target

If your Apple ID isn't listed: **Xcode → Settings → Accounts → + → Apple ID**

### 7. Build and run

Select the **TDGServices** scheme (not TDGServicesWidget) and press `Cmd+R`.

> ⚠️ **Important:** Always run via Xcode's `Cmd+R` — do NOT build from the command line and copy to `/Applications`. Manual copies break code signing and the widget extension won't register.

The `⊞` menu bar icon should appear. Click it to confirm the popover works.

### 8. Create the status directory

```bash
mkdir -p ~/.tdg-services/status
```

The Group Container is created automatically on first run.

### 9. Add the desktop widget

Right-click the desktop → **Edit Widgets** → search "TDG Services" → add it.

> If it doesn't appear: click the menu bar icon once (triggers group container sync), then try the widget picker again.

---

## Adding a new service

Any process can become a monitored service by writing a JSON status file.

### Status file format

Write to **both** locations on each run:
- `~/.tdg-services/status/<service-name>.json`
- `~/Library/Group Containers/XCB4X8L55L.com.tdgendor.tdg-services/status/<service-name>.json`

```json
{
  "name": "my-service",
  "status": "ok",
  "last_run": "2026-03-29T10:00:00Z",
  "last_error": null,
  "run_count": 42,
  "updated_at": "2026-03-29T10:00:05Z"
}
```

Status values: `ok` | `error` | `running`

### TypeScript helper (copy from note-extractor)

The `src/status.ts` in [note-extractor](https://github.com/tdg-ninja/note-extractor) is a reusable pattern:

```typescript
import { writeStatus } from "./status.js";

writeStatus("running");
try {
  // ... do work ...
  writeStatus("ok");
} catch (err) {
  writeStatus("error", err instanceof Error ? err.message : String(err));
  process.exit(1);
}
```

The helper automatically finds the group container by scanning `~/Library/Group Containers/` for a directory ending in `com.tdgendor.tdg-services` — no hardcoded paths needed in external services.

---

## Keeping the app running after logout/reboot

To auto-launch TDGServices on login:

**System Settings → General → Login Items** → click `+` → navigate to `/Applications/TDGServices.app`

Or run once and enable "Open at Login" (right-click Dock icon if it appears, or add via Login Items).

---

## Project structure

```
tdg-services/
  project.yml              # xcodegen config — source of truth for the Xcode project
  Shared/
    ServiceStatus.swift    # Data model shared by both targets
  TDGServices/             # Menu bar app (not sandboxed)
    TDGServicesApp.swift
    StatusView.swift
    TDGServices.entitlements
  TDGServicesWidget/       # WidgetKit extension (sandboxed)
    TDGServicesWidget.swift
    TDGServicesWidgetBundle.swift
    TDGServicesWidget.entitlements
```

`TDGServices.xcodeproj` is **generated** — do not edit it directly. Edit `project.yml` and re-run `xcodegen generate`.

---

## Troubleshooting

**Widget doesn't appear in widget picker**
- Make sure you ran via Xcode `Cmd+R`, not a manual app copy
- Click the menu bar icon once to trigger a group container sync
- Try: right-click desktop → Edit Widgets → search "TDG"

**Widget shows "No services found"**
- Check `~/Library/Group Containers/XCB4X8L55L.com.tdgendor.tdg-services/status/` has JSON files
- Click Refresh in the menu bar popover to re-sync

**Menu bar icon doesn't appear**
- Make sure the TDGServices scheme is selected (not TDGServicesWidget) before pressing `Cmd+R`

**Team ID changed (new machine)**
- Update `kAppGroup` in `Shared/ServiceStatus.swift`
- Update the group container path in `note-extractor/src/status.ts` (it auto-discovers, so usually no change needed)
- Re-run `xcodegen generate`, rebuild in Xcode
