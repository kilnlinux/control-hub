<div align="center">

# Kiln Hub

**Apps, modules, kernels and updates for [Kiln Linux](https://github.com/kilnlinux/Kiln-Linux), in one place.**

A small Qt 6 / Kirigami app that looks and behaves like the rest of KDE Plasma.
It never runs as root and never edits the system itself: every action goes
through `distroctl`, Kiln's command-line tool, so the app and the terminal always
agree.

[MIT](LICENSE) · Qt 6 · QML · Kirigami · pre-alpha

<img src="docs/apps.png" width="760" alt="Kiln Hub's Apps page: a sidebar with Apps, Modules, Kernels and Updates, a search box, category filters and app cards with Install buttons">

</div>

## What it does

| Page | |
|---|---|
| **Apps** | A curated list of apps with search and category filters. Install or remove with one click; the card shows a spinner while it works. |
| **Modules** | Whole features such as Gaming, Printing or Virtualization, as switches. Flipping one first shows exactly what will change, then asks for your password. |
| **Kernels** | What each kernel is for, which one is running, and a warning when you have no fallback. It will not let you remove the kernel you are running or your last one. |
| **Updates** | Checks when the app opens. Lists every package with its old and new version, and runs a full system upgrade (never a partial one). |

### See the change before you make it

Turning a module on or off opens a plan built from `distroctl --dry-run`:
the packages it installs and their size, packages already present, packages it
keeps because something else needs them, and services it starts or stops.
Nothing happens until you confirm.

<img src="docs/module-plan.png" width="640" alt="Dialog titled 'Turn on Gaming?' listing packages to install with size, packages already installed, and a Turn on button">

<details>
<summary>More screenshots</summary>

<img src="docs/kernels.png" width="640" alt="Kernels page with descriptions of linux, linux-lts, linux-zen and linux-hardened and a warning that only one kernel is installed">
<img src="docs/updates.png" width="640" alt="Updates page listing three packages with old and new versions, and Check again and Update now actions">

</details>

These screenshots were rendered off-screen with sample data and Qt's default
style. On Kiln they use Plasma's Breeze style, icons and Kiln's Mars colours.

## How it works

```
Kiln Hub (QML, runs as you)
   │ reads:   distroctl --json module list | app list | kernel list | update check
   │ changes: pkexec distroctl --yes module enable gaming …
   ▼
distroctl (validates every argument, plans, runs pacman/systemctl)
```

- **Reads** run unprivileged and return JSON.
- **Changes** go through `pkexec`, which asks for your password. Kiln's polkit
  policy only allows `/usr/bin/distroctl`, and `distroctl` refuses anything it
  would also refuse on the command line. The GUI cannot ask root to do anything
  more than the CLI could.
- While a change runs, its live output is one click away under **Details**.

## Requirements

- Qt 6.5 or newer (`qt6-base`, `qt6-declarative`)
- Kirigami 6 (`kirigami`) and, for the native Plasma look, `qqc2-desktop-style`
- `polkit` for `pkexec`
- `distroctl` at `/usr/bin/distroctl`, from the
  [Kiln Linux](https://github.com/kilnlinux/Kiln-Linux) repository, along with
  its module and app definitions in `/usr/share/kiln/`

Kiln Hub is built for Kiln Linux. Without `distroctl` it starts, shows an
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
hub/Main.qml     the whole interface (Kirigami)
hub/main.cpp     starts the app, handles --tab
common/runner.*  runs distroctl, streams its output, uses pkexec for changes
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
