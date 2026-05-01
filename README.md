<p align="center">
  <img src=".github/logo.png" width="128" alt="Switchboard icon" />
</p>

<h1 align="center">Switchboard</h1>

<p align="center">
  A lightweight macOS app for managing your <code>/etc/hosts</code> file.<br>
  Add, edit, toggle, and organize host entries through a clean native interface — no more editing config files by hand.
</p>

<p align="center">
  <a href="../../releases">Releases</a> &middot; <a href="../../issues">Issues</a>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/release/maxswinkels/switchboard?label=release" alt="Release" />
  <img src="https://img.shields.io/badge/platform-macOS%2013%2B-blue" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/swift-6.0-orange" alt="Swift 6.0" />
  <img src="https://img.shields.io/github/license/maxswinkels/switchboard" alt="License" />
</p>

<p align="center">
  <img src=".github/screenshot.png" width="520" alt="Switchboard" />
</p>

---

## Install

### Download

Download the latest `.dmg` from [Releases](../../releases), open it, and drag Switchboard to your Applications folder.

> [!TIP]
> On first launch, right-click the app and select **Open** to bypass Gatekeeper.

### Build from source

```bash
git clone https://github.com/maxswinkels/switchboard.git
cd Switchboard
bash bundle.sh
open .build/debug/Switchboard.app
```

## Features

- **Toggle entries on/off** — disabled entries are preserved and survive restarts
- **Add, edit, delete** host entries with IP and domain validation
- **Auto-backup** — creates a timestamped backup before every write (keeps the last 20)
- **Backup manager** — browse, preview, restore, or delete backups
- **Import / Export** — save and load entries as JSON
- **Search, reorder, and duplicate** entries
- **DNS cache flush** — automatically flushes after saving
- **Admin privileges** — only prompts for your password when writing to `/etc/hosts`

Switchboard manages its own section in `/etc/hosts` using markers. Everything outside its section is left completely untouched.

<details>
<summary>Keyboard Shortcuts</summary>

| Shortcut | Action |
|----------|--------|
| `Cmd + N` | Add new entry |
| `Cmd + S` | Save to `/etc/hosts` |
| `Cmd + Shift + E` | Export entries |
| `Cmd + Shift + I` | Import entries |
| `Cmd + Shift + B` | Manage backups |

</details>

## Contributing

Pull requests are welcome. Please open an issue first to discuss what you'd like to change.

Requires macOS 13 (Ventura) or later and Swift 6.0+ (included with Xcode 16+).

## License

[MIT](LICENSE)

## Author

**Max Swinkels**
