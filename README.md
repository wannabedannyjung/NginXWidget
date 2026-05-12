# NginxWidget

A lightweight WPF widget for controlling a local Nginx instance on Windows — start, stop, reload, restart, and validate the config from a small always-on-top panel.

> Languages: **English** (this file) · [한국어](README.ko.md)

[![Download latest](https://img.shields.io/badge/download-latest-blue)](https://github.com/wannabedannyjung/NginXWidget/releases/latest/download/NginxWidget.exe)

## Screenshots

| Full mode | Compact (widget) mode |
| --- | --- |
| ![Full mode](docs/images/full.png) | ![Compact mode](docs/images/compact.png) |

## Features

- **Direct nginx control** — Start, Stop, Reload, Restart, Check Config buttons that mirror `nginx -c`, `-s reload`, `-t`, and a hard-reset (process kill + fresh start).
- **Live status** — A 2-second polling indicator shows whether `nginx.exe` is running and how many processes are alive.
- **Color-coded log** — In-window log with `OK / INFO / WARN / FAIL / STEP / SKIP` levels that mirror the original `run.bat` color levels.
- **Compact widget mode** — Double-click the caption to collapse to an icon-only widget (Start / Stop / Restart icons and status only). Double-click again to restore. The caption keeps the title and version in both modes so they remain visually consistent.
- **Always on top, frameless** — Pinned to the top-right of the working area by default, draggable by the caption.
- **Single-file self-contained exe** — `NginxWidget.exe` ships as one ~68 MB file (.NET 8, win-x64). No runtime install required.
- **`run.bat` embedded as a resource** — On first launch, if `run.bat` is missing next to the exe, the widget extracts the embedded copy so the legacy CLI menu stays available.

## Download

- **Latest release (direct exe)**: <https://github.com/wannabedannyjung/NginXWidget/releases/latest/download/NginxWidget.exe>
- **All releases**: <https://github.com/wannabedannyjung/NginXWidget/releases>

Drop `NginxWidget.exe` into your Nginx home folder (or anywhere) and run it.

## Configuration

The Nginx paths are hard-coded in `nginx-widget/MainWindow.xaml.cs`:

```csharp
private const string NginxHome = @"C:\Project\nginx-1.30.0";
private static readonly string NginxExe  = Path.Combine(NginxHome, "nginx.exe");
private static readonly string NginxConf = Path.Combine(NginxHome, "conf", "nginx.conf");
```

If your Nginx lives elsewhere, edit these constants and rebuild.

## Building from source

Requirements: .NET SDK 8.0+ on Windows.

```bat
cd nginx-widget
build.bat
```

`build.bat` does:

1. Cleans `publish/`.
2. `dotnet publish` with `PublishSingleFile=true`, `--self-contained true`, `-r win-x64`, compression enabled.
3. Copies the resulting exe to:
   - `C:\Project\nginx-1.30.0\NginxWidget.exe` (deploy target — kills any running widget first)
   - `C:\Project\NginxWidget\NginxWidget.exe` (project root)

Output exe: `nginx-widget/publish/NginxWidget.exe` (~68 MB single-file, self-contained).

## How `run.bat` embedding works

- `nginx-widget/NginxWidget.csproj` includes `..\run.bat` as `<EmbeddedResource>` with `LogicalName=run.bat`.
- On startup, `App.OnStartup` calls `EnsureRunBat()` which checks `AppContext.BaseDirectory\run.bat`. If absent, it pulls the resource via `Assembly.GetManifestResourceStream("run.bat")` and writes it next to the exe. Failures are silent (never blocks startup).

## Compact mode

Double-clicking the caption toggles `ToggleCompactMode()` in `MainWindow.xaml.cs`:

- Hides `ReloadBtn`, `CheckBtn`, `LogBorder`, `FooterBorder`.
- Swaps the visible action buttons to icon-only labels (▶ / ■ / ⟲) with reduced padding.
- Collapses the log row (`LogRow.Height = 0`) and switches to `SizeToContent = WidthAndHeight`.
- Re-anchors the window's right edge so the widget shrinks toward its existing right edge.

Restoring reverses every step and returns the window to its saved width / height / position.

`ResizeMode` is fixed at `NoResize` in both modes — this removes the 1-pixel WPF resize border that would otherwise appear as a faint line above the caption when switching between modes.

## Project layout

```
NginxWidget/
├── NginxWidget.exe          # Pre-built single-file binary (also published as a Release)
├── run.bat                  # Embedded into the exe at build time
├── nginx-widget/            # WPF project source (.NET 8)
│   ├── App.xaml / .cs       # OnStartup → extracts embedded run.bat if missing
│   ├── MainWindow.xaml / .cs
│   ├── NginxWidget.csproj
│   ├── build.bat
│   └── app.ico
└── docs/
    ├── images/              # README screenshots
    ├── capture.ps1          # Screenshot helper
    └── toggle.ps1           # Compact-mode toggle helper (sends a double-click)
```

## License

No license file is provided. All rights reserved by the author unless stated otherwise.
