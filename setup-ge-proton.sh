#!/usr/bin/env bash
set -euo pipefail

echo "==> Installing required packages..."
if command -v pamac >/dev/null 2>&1; then
    pamac install --no-confirm umu-launcher mangohud lib32-mangohud gamemode lib32-gamemode icoutils \
        || pamac build --no-confirm umu-launcher
else
    echo "pamac not found. Install manually: umu-launcher mangohud lib32-mangohud gamemode lib32-gamemode icoutils"
    exit 1
fi

echo "==> Adding $USER to the gamemode group..."
sudo usermod -aG gamemode "$USER"

echo "==> Creating directories..."
mkdir -p "$HOME/Games/SharedPrefix" \
         "$HOME/Games/GE-Proton" \
         "$HOME/.config/MangoHud" \
         "$HOME/.local/bin" \
         "$HOME/.local/share/applications" \
         "$HOME/.local/share/icons/games"

echo "==> Writing MangoHud configuration..."
cat > "$HOME/.config/MangoHud/MangoHud.conf" <<'EOF'
# Start hidden; press Right Shift + F12 in-game to toggle on/off
no_display

fps
frametime=0
gpu_stats
gpu_temp
cpu_stats
cpu_temp
vram
ram
EOF

echo "==> Creating ~/.local/bin/proton-exe-launcher..."
cat > "$HOME/.local/bin/proton-exe-launcher" <<'EOF'
#!/usr/bin/env bash

GAME_DIR="$(dirname "$1")"
cd "$GAME_DIR" || exit 1

# Automatically pick the newest GE-Proton folder inside ~/Games/GE-Proton
LATEST_PROTON=$(ls -td "$HOME/Games/GE-Proton"/GE-Proton* 2>/dev/null | head -n 1)

if [ -z "$LATEST_PROTON" ]; then
    echo "ERROR: No GE-Proton folder found in $HOME/Games/GE-Proton/" >&2
    exit 1
fi

# Read GAMEID from a local umu-id.txt file if present
if [ -f "$GAME_DIR/umu-id.txt" ]; then
    GAMEID=$(tr -d '[:space:]' < "$GAME_DIR/umu-id.txt")
else
    GAMEID="${GAMEID:-0}"
fi

export WINEPREFIX="$HOME/Games/SharedPrefix"
export PROTONPATH="$LATEST_PROTON"
export GAMEID
export MANGOHUD=1

# Hold GameMode active on the host for the lifetime of the game
/usr/bin/gamemoderun sleep infinity &
GM_PID=$!
trap 'kill "$GM_PID" 2>/dev/null; pkill -P "$GM_PID" 2>/dev/null' EXIT

/usr/bin/umu-run "$1"
EOF
chmod +x "$HOME/.local/bin/proton-exe-launcher"

echo "==> Creating ~/.local/bin/add-game-shortcut..."
cat > "$HOME/.local/bin/add-game-shortcut" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
    echo "Usage: add-game-shortcut <exe-name-or-path> [Game Name]"
    exit 1
fi

INPUT="$1"

# Resolve relative filename from current directory (or full path if provided)
if [[ "$INPUT" == /* ]]; then
    EXE_PATH="$(realpath -e "$INPUT" 2>/dev/null || true)"
else
    EXE_PATH="$(realpath -e "$PWD/$INPUT" 2>/dev/null || true)"
fi

if [ -z "$EXE_PATH" ] || [ ! -f "$EXE_PATH" ]; then
    echo "ERROR: File not found: $INPUT" >&2
    exit 1
fi

GAME_DIR="$(dirname "$EXE_PATH")"
EXE_BASE="$(basename "$EXE_PATH" .exe)"

# Use provided name or default to the parent folder's name
GAME_NAME="${2:-$(basename "$GAME_DIR")}"

# Sanitize a filename slug for the icon and .desktop file
SLUG="$(echo "$GAME_NAME" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g; s/--*/-/g; s/^-//; s/-$//')"
[ -z "$SLUG" ] && SLUG="$(echo "$EXE_BASE" | tr '[:upper:]' '[:lower:]')"

ICON_DIR="$HOME/.local/share/icons/games"
APP_DIR="$HOME/.local/share/applications"
LAUNCHER="$HOME/.local/bin/proton-exe-launcher"
DESKTOP_FILE="$APP_DIR/${SLUG}.desktop"
TMP_DIR="$(mktemp -d)"

mkdir -p "$ICON_DIR" "$APP_DIR"
trap 'rm -rf "$TMP_DIR"' EXIT

# Extract icon using icoutils (wrestool + icotool)
ICON_ENTRY="applications-games"
if command -v wrestool >/dev/null 2>&1 && command -v icotool >/dev/null 2>&1; then
    if wrestool -x -t 14 "$EXE_PATH" -o "$TMP_DIR/icon.ico" 2>/dev/null && [ -s "$TMP_DIR/icon.ico" ]; then
        icotool -x "$TMP_DIR/icon.ico" -o "$TMP_DIR/" 2>/dev/null || true
        BEST_PNG="$(ls -S "$TMP_DIR"/*.png 2>/dev/null | head -n 1 || true)"
        if [ -n "$BEST_PNG" ]; then
            cp "$BEST_PNG" "$ICON_DIR/${SLUG}.png"
            ICON_ENTRY="$ICON_DIR/${SLUG}.png"
            echo "==> Extracted icon: $ICON_ENTRY"
        fi
    fi
fi

if [ "$ICON_ENTRY" = "applications-games" ]; then
    echo "==> No embedded icon found (or icoutils missing); using default game icon."
fi

# Create the .desktop shortcut
cat > "$DESKTOP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$GAME_NAME
Exec=$LAUNCHER "$EXE_PATH"
Path=$GAME_DIR
Icon=$ICON_ENTRY
Terminal=false
Categories=Game;
DESKTOP

chmod +x "$DESKTOP_FILE"
update-desktop-database "$APP_DIR"

# Also place a copy on the Desktop if it exists
if [ -d "$HOME/Desktop" ]; then
    cp "$DESKTOP_FILE" "$HOME/Desktop/"
    chmod +x "$HOME/Desktop/${SLUG}.desktop"
    echo "==> Copied shortcut to ~/Desktop/${SLUG}.desktop"
fi

echo "==> Created shortcut: $DESKTOP_FILE"
echo "==> Target: $EXE_PATH"
EOF
chmod +x "$HOME/.local/bin/add-game-shortcut"

echo "==> Adding protonrun function to ~/.zshrc..."
if [ -f "$HOME/.zshrc" ] && grep -q '^protonrun()' "$HOME/.zshrc"; then
    echo "    protonrun() already exists in ~/.zshrc, skipping."
else
    cat >> "$HOME/.zshrc" <<'EOF'

protonrun() {
    local latest_proton
    latest_proton=$(ls -td "$HOME/Games/GE-Proton"/GE-Proton* 2>/dev/null | head -n 1)

    if [ -z "$latest_proton" ]; then
        echo "ERROR: No GE-Proton folder found in $HOME/Games/GE-Proton/" >&2
        return 1
    fi

    (
        /usr/bin/gamemoderun sleep infinity &
        local gm_pid=$!
        trap 'kill "$gm_pid" 2>/dev/null; pkill -P "$gm_pid" 2>/dev/null' EXIT

        WINEPREFIX="$HOME/Games/SharedPrefix" \
        PROTONPATH="$latest_proton" \
        GAMEID="${GAMEID:-0}" \
        MANGOHUD="${MANGOHUD:-1}" \
        /usr/bin/umu-run "$@"
    )
}
EOF
fi

echo "==> Creating desktop entry and setting .exe MIME defaults..."
cat > "$HOME/.local/share/applications/proton-shared.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=GE-Proton (Shared Prefix)
Exec=$HOME/.local/bin/proton-exe-launcher %f
MimeType=application/vnd.microsoft.portable-executable;application/x-ms-dos-executable;application/x-msdownload;application/x-msi;
NoDisplay=false
Terminal=false
EOF

xdg-mime default proton-shared.desktop application/vnd.microsoft.portable-executable
xdg-mime default proton-shared.desktop application/x-ms-dos-executable
xdg-mime default proton-shared.desktop application/x-msdownload
xdg-mime default proton-shared.desktop application/x-msi
update-desktop-database "$HOME/.local/share/applications/"

echo ""
echo "Done! Next steps:"
echo "  1. Log out and back in (or reboot) so the gamemode group takes effect."
echo "  2. Extract your latest GE-Proton release into ~/Games/GE-Proton/."
echo "  3. Run 'source ~/.zshrc' to load protonrun in your current terminal."
echo "  4. In Dolphin, if double-clicking an .exe still prompts, move 'GE-Proton (Shared Prefix)'"
echo "     to the top under Properties -> Change... and uncheck 'Is executable' if set."
echo "  5. Use 'add-game-shortcut Game.exe' from any game folder to create a menu/desktop shortcut with its icon."