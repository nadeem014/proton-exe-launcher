# GE-Proton Shared Prefix Setup (Manjaro KDE / Arch)

A lightweight setup script for running Windows games standalone on Manjaro KDE (or other Arch-based systems) using **a single GE-Proton build**, **one shared Wine prefix**, **MangoHud** (hidden by default, toggleable), and **GameMode**—without needing Heroic, Lutris, or Steam to manage separate game prefixes.

## What It Sets Up

- **Packages:** Installs `umu-launcher`, `mangohud`, `lib32-mangohud`, `gamemode`, and `lib32-gamemode` via `pamac`.
- **Directories:** Creates `~/Games/SharedPrefix` (single shared Wine prefix) and `~/Games/GE-Proton` (where you store GE-Proton builds).
- **MangoHud Config:** Writes `~/.config/MangoHud/MangoHud.conf` with `no_display` so the overlay stays hidden until you press **`Right Shift + F12`** in-game.
- **Double-Click Launcher:** Creates `~/.local/bin/proton-exe-launcher`, which:
  - Automatically picks the newest `GE-Proton*` folder inside `~/Games/GE-Proton/` (bypassing `umu-run`'s `_get_latest` file-lock hang).
  - Reads an optional `umu-id.txt` from the game's folder for per-game `protonfixes`.
  - Holds GameMode active on the host using `/usr/bin/gamemoderun sleep infinity` for the exact lifetime of the game process.
  - Exports `MANGOHUD=1`.
- **Terminal Helper:** Adds a `protonrun` function to `~/.zshrc` for launching installers or games from the shell.
- **KDE / Dolphin Integration:** Registers `~/.local/share/applications/proton-shared.desktop` and sets it as the default handler for Windows `.exe` and `.msi` MIME types.

## Requirements

- Manjaro Linux (or an Arch-based distro) with `pamac` installed.
- KDE Plasma / Dolphin (for the double-click MIME association; `protonrun` works in any Zsh terminal).
- A downloaded **GE-Proton** release (via ProtonPlus, ProtonUp-Qt, or manual archive extraction) placed inside `~/Games/GE-Proton/`.

## Installation

1. Clone this repository or save `setup-ge-proton.sh`:
   ```bash
   git clone [https://github.com/](https://github.com/)<your-username>/ge-proton-shared-setup.git
   cd ge-proton-shared-setup
   chmod +x setup-ge-proton.sh
