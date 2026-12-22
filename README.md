<div align="center">

# Kiln Hub

**Apps, modules, kernels and updates for [Kiln Linux](https://github.com/kilnlinux/Kiln-Linux), in one place.**

A small Qt 6 / Kirigami app in the Kiln look: glass, minimal, Material 3.
It never runs as root and never edits the system itself: every action goes
through `kilnctl`, Kiln's command-line tool, so the app and the terminal always
agree.

[MIT](LICENSE) · Qt 6 · QML · Kirigami · pre-alpha

<img src="docs/apps.png" width="760" alt="Kiln Hub's Apps page: a sidebar with Apps, Modules, Kernels and Updates, a search box, category filters and app cards with Install buttons">

</div>

## What it does

| Page | |
|---|---|
| **Apps** | A curated list of apps with search and category filters. Install or remove with one click; the card shows a spinner while it works. |
| **Modules** | Whole features such as Gaming, Printing or Virtualization, as switches. Flipping one first shows exactly what will change, then asks for your password. |
| **Kernels** | What each kernel is for, which one is running, and a warning when you have no fallback. It will not let you remove the kernel you are running or your last one. Also here: a power profile switch (Power Saver, Balanced, Performance) and what is active now: kernel, compressed swap, CPU scheduler and low-memory guard. |
| **Updates** | Checks when the app opens. Lists every package with its old and new version, and runs a full system upgrade (never a partial one). |

### See the change before you make it

Turning a module on or off opens a plan built from `kilnctl --dry-run`:
the packages it installs and their size, packages already present, packages it
keeps because something else needs them, and services it starts or stops.
Nothing happens until you confirm.

<img src="docs/module-plan.png" width="640" alt="Dialog titled 'Turn on Virtualization?' listing the package it installs with its size, packages already installed, the service it starts, and Cancel and Turn on buttons">

<details>
<summary>More screenshots</summary>

<img src="docs/kernels.png" width="640" alt="Kernels page with descriptions of linux, linux-lts, linux-zen and linux-hardened and a warning that only one kernel is installed">
<img src="docs/updates.png" width="640" alt="Updates page listing two packages with old and new versions, and Check again and Update now buttons">

</details>

These screenshots were rendered off-screen with real `kilnctl --json` output.
The Apps screenshot shows the glass window over a blurred Kiln wallpaper; the
others show the solid window used when the compositor cannot blur.

## How it works

```
Kiln Hub (QML, runs as you)
   │ reads:   kilnctl --json module list | app list | kernel list | update check
   │          kilnctl --json profile list | performance
   │ profile: kilnctl profile set balanced … (no password needed)
   │ changes: pkexec kilnctl --yes module enable gaming …
   ▼
kilnctl (validates every argument, plans, runs pacman/systemctl)
```

- **Reads** run unprivileged and return JSON.
- **Changes** go through `pkexec`, which asks for your password. Kiln's polkit
  policy only allows `/usr/bin/kilnctl`, and `kilnctl` refuses anything it
  would also refuse on the command line. The GUI cannot ask root to do anything
  more than the CLI could.
- While a change runs, its live output is one click away under **Details**.

## Requirements

- Qt 6.5 or newer (`qt6-base`, `qt6-declarative`)
- Kirigami 6 (`kirigami`) and, for the native Plasma look, `qqc2-desktop-style`
- Optional: KDE Frameworks WindowSystem 6 (`kwindowsystem`) at build time, for
  the blurred glass window on KWin. Without it, or without a compositor that
  blurs, the window is solid.
- `polkit` for `pkexec`
- `kilnctl` at `/usr/bin/kilnctl`, from the
  [Kiln Linux](https://github.com/kilnlinux/Kiln-Linux) repository, along with
  its module and app definitions in `/usr/share/kiln/`

Kiln Hub is built for Kiln Linux. Without `kilnctl` it starts, shows an
error banner and has nothing to list.

## Build

```sh
cmake -S . -B build -G Ninja
cmake --build build
./build/kiln-hub                 # or: ./build/kiln-hub --tab modules
sudo cmake --install build       # installs to /usr/local by default
```

`--tab apps|modules|kernels|updates` opens a page directly; Kiln's Welcome app
uses it.

## Layout

```
hub/Main.qml     the pages, the sidebar and the dialogs
hub/Tokens.qml   every colour, radius and size (the Kiln look, one place)
hub/*.qml        buttons, chips, rows and other small controls
hub/look.*       KWin blur behind the window, icon theme lookups
hub/main.cpp     starts the app, handles --tab
common/runner.*  runs kilnctl, streams its output, uses pkexec for changes
data/            desktop entry
docs/            screenshots
```

## Status

Pre-alpha, like Kiln itself. The app runs on the Kiln live ISO. Installing and
removing through it has not been tested end to end yet. Bugs and ideas go to the
[Kiln Linux issue tracker](https://github.com/kilnlinux/Kiln-Linux/issues).

## License

[MIT](LICENSE). Kiln Hub uses Qt and KDE Frameworks (Kirigami), which keep
their own licences (LGPL). Kiln Linux is not affiliated with or endorsed by KDE.
