cat > ~/.local/bin/add-game-shortcut <<'EOF'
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

chmod +x ~/.local/bin/add-game-shortcut