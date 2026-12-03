# TypingStats

[简体中文](README.md) | English

A local typing tracker that lives in the macOS menu bar. It counts how much you type each day, and bundles a few everyday tools: clipboard history, a timestamp converter, an input source lock, a launchd job manager and a network speed test.

Keystroke tracking **counts only and never records content**. Data stays on your Mac and in your own iCloud Drive.

## Features

### Typing stats
- **System-wide counting**: counts letter and digit key presses in every app, including self-drawn ones like terminals and WeChat. Punctuation, space, Return, arrow keys, Delete and key auto-repeat are ignored.
- **Character estimate**: characters = keystrokes ÷ keystrokes per character (default 2.0, adjustable from 1.0 to 6.0; around 2–3 for Chinese pinyin, 1 for plain English).
- **Menu bar**: shows today's count (e.g. `1.2k`). The panel shows this Mac vs. other devices, CPU temperature and memory usage.
- **Today dashboard**: today's total, change vs. yesterday, and hourly / 7-day / 30-day charts stacked by device.
- **History**: 7 / 30 / 90-day bar charts with totals and daily averages.
- **Per-app ranking**: today's typing by app. Apps can be excluded from counting.
- **iCloud sync**: merges stats from all your Macs through iCloud Drive. Totals cover all devices by default.
- **Export**: full history as CSV or JSON.

### Tools
| Tool | Where | What it does |
|---|---|---|
| Clipboard history | `⌃⌥⌘V` / main window "剪贴板" | Keeps the last 100 text and image items. In the picker, `↑↓` selects, `Return` pastes, `1`–`8` pastes directly. |
| Timestamp converter | `⌃⌥⌘T` | Converts between Unix timestamps (seconds / milliseconds) and dates. Prefills from the clipboard and pastes the result back into the previous app. |
| Persistent timestamp window | Menu bar → 时间戳转换 | Live conversion, click or Return to copy without closing; supports dragging, always-on-top, and position restoration. |
| Input source lock | Menu bar panel / Settings | Switches back to your chosen input source when something changes it, at most once every 2 seconds. |
| launchd jobs | Main window "定时任务" | Create and edit daily or fixed-interval schedules for local CLIs. View schedules, next run times and logs, and enable, disable or run a job once. |
| Network speed test | Main window "更多 → 网络测速" | Runs macOS's built-in `networkQuality` for throughput, latency and RPM. |

Both global shortcuts can be re-recorded in Settings → 通用. Main window pages use `⌘1`–`⌘6`.

> The interface is currently in Simplified Chinese only.

## Requirements

- macOS 14 Sonoma or later
- Accessibility permission (for keystroke counting, global shortcuts and auto-paste)

## Installation

1. Download `TypingStats-<version>.dmg` from [Releases](https://github.com/Jinduoxia666/TypingStats/releases), open it and drag TypingStats into Applications.
2. Release builds are not notarized, so macOS blocks the first launch. Either run the command below, or click "Open Anyway" in System Settings → Privacy & Security:
   ```bash
   xattr -dr com.apple.quarantine /Applications/TypingStats.app
   ```
3. Launch it, click the warning icon in the menu bar and choose "授予权限" (Grant permission).
4. Turn on TypingStats in System Settings → Privacy & Security → Accessibility. Counting starts automatically, no restart needed.

> Release builds are Apple Silicon only. Once signing secrets are configured, new releases use a fixed development certificate but remain unnotarized. Upgrading from an old ad-hoc build or changing signing identity may require removing the old Accessibility entry and granting permission again. See the [CI signing setup](README.md#github-actions-开发证书签名).

## Building from source

Full app builds require Xcode and XcodeGen (`brew install xcodegen`). `make app`, `make run`, and `make dmg` build and embed the WidgetKit extension; `swift build` builds only the host executable.

The desktop calculator is available in macOS Edit Widgets after launching the bundled app. Search for TypingStats, then add the small or large calculator. Edit the widget to choose Cream, Mint, or Cocoa. Click its buttons to calculate; keyboard input is available only in the separate calculator window. Widget instances share one saved calculation, independent of the window.

Expressions retain their complete history and use standard operator precedence (`9 + 9 × 2 = 27`). The window scrolls long expressions. Basic/scientific mode switching preserves the calculation and exposes parentheses, powers, roots, trigonometry, logarithms, reciprocals, π and e, with DEG/RAD angle selection. The large widget shows both keypads; the small widget switches between them.

Requires Xcode 15 or later (Swift 5.9).

```bash
make build       # swift build -c release
make app         # build and sign .build/TypingStats.app
make run         # build and launch (stops any running instance first)
make test        # run tests
make dmg         # build .build/TypingStats-<version>-<timestamp>.dmg
make reset-perm  # reset the Accessibility grant
```

Builds are ad-hoc signed by default, so you may have to re-grant Accessibility after each rebuild. To sign with a stable certificate and keep the grant across rebuilds, create `signing.local.mk` in the repo root (it's in `.gitignore`):

```make
SIGN_ID := Apple Development: Your Name (TEAMID)
```

Or pass it once: `make app SIGN_ID="…"`. List available certificates with `security find-identity -v -p codesigning`.

## Privacy

- Keystroke tracking only checks whether a key is a letter or digit and increments a counter. Which key you pressed and what you typed are never stored.
- The app talks to no servers. The only network traffic comes from iCloud Drive syncing the stats snapshots, and from speed tests you start yourself.
- Clipboard history stores copied text and images as-is, on this Mac only. It is not synced and can be cleared at any time.

## Data locations

| Data | Path |
|---|---|
| Stats database | `~/Library/Application Support/TypingStats/typingstats.sqlite` |
| Clipboard history | `~/Library/Application Support/TypingStats/clipboard-history.json`, `ClipboardImages/` |
| Sync snapshots | `~/Library/Mobile Documents/com~apple~CloudDocs/TypingStats/<device-id>.json` |

## Known limitations

- Character counts are estimates: mixed Chinese/English input, word predictions, and Wubi or double-pinyin layouts skew the result.
- Pasted text, dictation and handwriting input are not counted.
- iCloud sync lags by a few seconds to a few minutes.

See [需求说明书.md](需求说明书.md) (Chinese) for the full requirements and design notes.
