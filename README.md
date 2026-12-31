# GE-Proton Shared Prefix Setup (Manjaro KDE / Arch)

A lightweight setup script for running Windows games standalone on Manjaro KDE (or other Arch-based systems) using **a single GE-Proton build**, **one shared Wine prefix**, **MangoHud** (hidden by default, toggleable), and **GameMode**—without needing Heroic, Lutris, or Steam to manage separate game prefixes.

## What It Sets Up

- **Packages:** Installs `umu-launcher`, `mangohud`, `lib32-mangohud`, `gamemode`, `lib32-gamemode`, and `icoutils` via `pamac`.
- **Directories:** Creates `~/Games/SharedPrefix` (single shared Wine prefix), `~/Games/GE-Proton` (where you store GE-Proton builds), and `~/.local/share/icons/games` (extracted game icons).
- **MangoHud Config:** Writes `~/.config/MangoHud/MangoHud.conf` with `no_display` so the overlay stays hidden until you press **`Right Shift + F12`** in-game.
- **Double-Click Launcher:** Creates `~/.local/bin/proton-exe-launcher`, which:
  - Automatically picks the newest `GE-Proton*` folder inside `~/Games/GE-Proton/` (bypassing `umu-run`'s `_get_latest` file-lock hang).
  - Reads an optional `umu-id.txt` from the game's folder for per-game `protonfixes`.
  - Holds GameMode active on the host using `/usr/bin/gamemoderun sleep infinity` for the exact lifetime of the game process.
  - Exports `MANGOHUD=1`.
- **Shortcut Generator:** Creates `~/.local/bin/add-game-shortcut`, which extracts the highest-resolution icon from a game's `.exe` via `icoutils` and generates a `.desktop` shortcut in both `~/.local/share/applications/` and `~/Desktop/`.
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
   ```
2. Run the script:
   ```bash
   ./setup-ge-proton.sh
   ```
3. **Log out and back in (or reboot)** once so the `gamemode` group membership takes effect.
4. Extract your latest GE-Proton release into `~/Games/GE-Proton/` (for example, `~/Games/GE-Proton/GE-Proton11-xx/`).
5. Reload your shell configuration:
   ```bash
   source ~/.zshrc
   ```

## Usage

### Double-Clicking in Dolphin
Double-click any `.exe` or `.msi` file to launch it inside `~/Games/SharedPrefix` using the newest GE-Proton in `~/Games/GE-Proton/`.

- **If Dolphin still prompts or opens another app:** Right-click the `.exe` → **Properties** → **Change...** (next to Type) → move **GE-Proton (Shared Prefix)** to the top of **Application Preference Order** → **Apply**.
- **If Dolphin tries to run it natively:** Right-click the `.exe` → **Properties** → **Permissions** → uncheck **Is executable**.

### Creating Game Shortcuts with Icons (`add-game-shortcut`)
Run `add-game-shortcut` from inside any game folder with just the `.exe` filename (or pass a full path). If you omit the display name, it defaults to the parent folder's name.

```bash
# From inside the game folder (uses folder name as shortcut name)
cd "/path/to/My Game"
add-game-shortcut Game.exe

# Or pass a full path and optional custom name
add-game-shortcut "/path/to/My Game/Game.exe" "My Game"
```

If `icoutils` cannot find an embedded icon inside the `.exe`, the shortcut falls back to the generic `applications-games` icon.

### From the Terminal (`protonrun`)
```zsh
cd /path/to/game
protonrun Game.exe
```

Override environment variables for a single launch without editing any files:
```zsh
# Run with a specific UMU/Steam Game ID for protonfixes
GAMEID="umu-271590" protonrun GTAV.exe

# Disable MangoHud for a single session
MANGOHUD=0 protonrun Game.exe
```

### Per-Game Fixes (`umu-id.txt`)
By default, `GAMEID` is `0`, which skips game-specific `protonfixes`. If a game needs a fix from the [UMU Database](https://umu.openwinecomponents.org/), create a plain text file named `umu-id.txt` in the same folder as the game's `.exe` containing just its ID (for example, `umu-271590`).

### Updating GE-Proton
Extract the newer `GE-Proton*` folder into `~/Games/GE-Proton/`. Both `proton-exe-launcher` and `protonrun
