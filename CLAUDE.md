# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Switchboard is a native macOS SwiftUI app (Swift 6.0, macOS 13+) for managing `/etc/hosts`. The repo directory is named `Hostfile` and the source folder is `Sources/Hostfile` — that's the legacy product name; everywhere else the app is "Switchboard". When editing/parsing host file markers, this rename matters (see "Hosts file contract" below).

## Commands

```bash
swift build                     # debug build of the executable
bash bundle.sh                  # debug build + wrap in .app bundle at .build/debug/Switchboard.app
bash release.sh                 # universal (arm64+x86_64) release .app + signed .dmg at .build/Switchboard-<version>.dmg
open .build/debug/Switchboard.app
```

There is no test target — `swift test` will do nothing useful. Don't add a test scaffold unless asked.

The release version string lives only in `release.sh` (`VERSION=...`); `bundle.sh` hardcodes `1.0.0` for debug. Bump `release.sh` when cutting a release.

## Architecture

Three-layer MVVM, all in one executable target (`Sources/Hostfile/`):

- **`Models/`** — Codable value types. `HostEntry` owns domain validation plus the IP validator; the IPv4/IPv6 logic lives in `HostEntry.isValidIP(_:)` (static) so `SavedIP` reuses it — keep that the single source of truth. `SavedIP` is a reusable address (optional label) for the IP picker.
- **`Services/`** — two stateless (`Sendable`) services. `HostsFileManager` is the only code that touches `/etc/hosts`, backups, and JSON import/export; all I/O methods throw `HostsFileError`. `IPAddressStore` persists `[SavedIP]` in `UserDefaults`.
- **`Views/ContentView.swift`** — also contains `HostsViewModel` (`@MainActor ObservableObject`), the single source of truth bridging both services and the UI. It owns `entries` *and* `savedIPs`. `HostfileApp.swift` wires it into the `AppDelegate` so `applicationShouldTerminate` can prompt on unsaved changes.

Other views (`EntryRowView`, `EditEntryView`, `ManageIPsView`, `BackupsView`, `AboutView`, etc.) are leaves driven by the view model — they don't talk to the services directly.

## Hosts file contract (read before changing `HostsFileManager`)

- Switchboard only owns the region between `## Switchboard App - Start ##` and `## Switchboard App - End ##`. Everything outside those markers must be preserved byte-for-byte on write.
- A legacy marker pair `## Hostfile App - Start/End ##` is still recognized on read and rewritten with new markers on save. Don't drop this migration path — users upgrading from the old name depend on it.
- Disabled entries are persisted as commented lines (`#<ip>  <domain>`) inside the section so toggles survive restarts. Parsing strips a single leading `#` to recover the disabled state.
- On save, entries are sorted by domain (case-insensitive) before writing — order in the UI is not preserved in the file.

## Privileged writes

Writes go through `NSAppleScript` running `do shell script ... with administrator privileges`. The flow is: write to a tmp file → `cp` into `/etc/hosts` → `chmod 644` → `dscacheutil -flushcache`. If you change this command, remember the AppleScript string interpolates `tmpPath` — preserve the quote-escaping (`'` → `'\''`) or you'll create a shell-injection bug the moment a temp path contains an apostrophe.

User cancellation of the auth prompt surfaces as `HostsFileError.permissionDenied` (detected by matching "cancel" in the error message — fragile but currently the only signal AppleScript gives back).

## Backups

Stored at `~/Library/Application Support/Switchboard/backups/hosts_<yyyy-MM-dd_HH-mm-ss>.bak`. `createBackup` runs before every write *and* before every restore; only the most recent 20 are kept. Filenames are the source of truth for backup timestamps — don't change the format without updating `listBackups`' parser.

## Saved IP addresses

Reusable IPs the user can pick when creating an entry, managed in `ManageIPsView` and persisted by `IPAddressStore` under one `UserDefaults` key.

- `IPAddressStore.load()` returns `nil` when nothing is stored *or* when decoding fails — both cases make the view model (re)seed `defaultIPs`. A genuinely empty list is stored/returned as `[]`, so clearing the list survives a relaunch. Keep this nil-vs-`[]` distinction or you'll either lose the user's empty state or silently drop their list on corrupt data.
- The IP-field picker in `EditEntryView` is a deliberately custom **floating** dropdown: the field's frame is measured (`GeometryReader` + `onChange`, global space) and the panel is rendered as a top-level `.overlay` positioned beneath it. This is intentional so opening it never changes the sheet's height — don't replace it with an inline expander or a native `Menu`. (`onPreferenceChange` was tried for the measurement and did *not* fire reliably here; `onAppear`/`onChange` does.)
