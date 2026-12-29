#!/usr/bin/env bash
set -euo pipefail

echo "==> Installing required packages..."
if command -v pamac >/dev/null 2>&1; then
    pamac install --no-confirm umu-launcher mangohud lib32-mangohud gamemode lib32-gamemode \
        || pamac build --no-confirm umu-launcher
else
    echo "pamac not found. Install manually: umu-launcher mangohud lib32-mangohud gamemode lib32-gamemode"
    exit 1
fi

echo "==> Adding $USER to the gamemode group..."
sudo usermod -aG gamemode "$USER"

echo "==> Creating directories..."
mkdir -p "$HOME/Games/SharedPrefix" \
         "$HOME/Games/GE-Proton" \
         "$HOME/.config/MangoHud" \
         "$HOME/.local/bin" \
         "$HOME/.local/share/applications"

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