<p align="center">
  <img src="icon.png" width="112" alt="Daybook icon">
</p>

<h1 align="center">Daybook</h1>

<p align="center">A fast, private daily to-do log for macOS.<br>Jot down today's tasks, tick them off, and look back at how your days actually went.</p>

<p align="center">
  <img src="today.png" alt="Daybook Today view" width="820">
</p>

## Why

Most to-do apps are built for projects. Daybook is built for days. Open it, type what needs doing today, press Return. Each day becomes a permanent entry you can look back on, search, and learn from.

Everything stays on your Mac. No account, no sync service, no network calls.

## Features

**Today**
- Cursor is in the input box on launch: type a task, press Return
- Tick off, edit (double-click) and delete tasks, with undo
- Yesterday's unfinished tasks are offered back to you; carried tasks are tagged so you can see what keeps slipping

**History**
- Six-month heatmap shaded by how much of each day you finished
- Click any day to see exactly what you planned and completed
- Search across every task you've ever logged

**Insights**
- 7- and 30-day completion rates, tasks finished, days logged
- Average tasks finished per weekday
- "Keeps slipping": open tasks carried forward the most

| History | Insights |
|---|---|
| ![History](history.png) | ![Insights](insights.png) |

## Install

Requires macOS 11 or later and Apple's command-line developer tools.

```bash
git clone https://github.com/<your-username>/daybook.git
cd daybook
bash build.sh
```

If the build says developer tools are missing, run `xcode-select --install`, then run `bash build.sh` again.

The script compiles the app, installs it to `~/Applications/Daybook.app`, and opens it. To pin it, right-click the Dock icon and choose **Options → Keep in Dock**.

## Your data

| What | Where |
|---|---|
| Your log | `~/Library/Application Support/Daybook/daybook.json` |
| Daily backups (last 30 days) | `~/Library/Application Support/Daybook/Backups/` |

**Show data in Finder** in the sidebar opens that folder. **Export data** and **Import data** move your history between Macs or versions. Rebuilding or updating the app never touches your data.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `⌘1` / `⌘2` / `⌘3` | Today / History / Insights |
| `Return` | Add task, or save an edit |
| `Esc` | Cancel an edit |

## How it works

Daybook is a small native Swift app (`main.swift`) that hosts a single-file web interface (`index.html`) in a `WKWebView`. The interface talks to the Swift side through a message bridge for loading, saving, import and export. There are no dependencies and no build system beyond `swiftc`.

```
daybook/
├── build.sh        # builds and installs Daybook.app
├── main.swift      # native window, menus, file storage, backups
├── index.html      # the entire interface (HTML, CSS, JS)
├── icon.png        # 1024px app icon, converted to .icns at build time
└── *.png           # screenshots used in this README
```

To work on the interface without rebuilding, open `index.html` in a browser. It falls back to the browser's local storage when it isn't running inside the app.

## License

[MIT](LICENSE)
