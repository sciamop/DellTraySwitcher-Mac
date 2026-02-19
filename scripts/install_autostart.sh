#!/usr/bin/env zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$HOME/Applications/DellTraySwitcher-Mac"
LAUNCH_AGENT_ID="com.sciamop2.delltrayswitcher.mac"
LAUNCH_AGENT_PATH="$HOME/Library/LaunchAgents/${LAUNCH_AGENT_ID}.plist"

echo "Building release binary..."
cd "$PROJECT_DIR"
swift build -c release

echo "Installing app files to $APP_DIR ..."
mkdir -p "$APP_DIR"
cp ".build/release/DellTraySwitcherMac" "$APP_DIR/DellTraySwitcherMac"
cp "config.json" "$APP_DIR/config.json"
cp "dellicon.png" "$APP_DIR/dellicon.png"
chmod +x "$APP_DIR/DellTraySwitcherMac"

echo "Writing LaunchAgent: $LAUNCH_AGENT_PATH"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$LAUNCH_AGENT_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${LAUNCH_AGENT_ID}</string>
  <key>ProgramArguments</key>
  <array>
    <string>${APP_DIR}/DellTraySwitcherMac</string>
  </array>
  <key>WorkingDirectory</key>
  <string>${APP_DIR}</string>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>/tmp/${LAUNCH_AGENT_ID}.out.log</string>
  <key>StandardErrorPath</key>
  <string>/tmp/${LAUNCH_AGENT_ID}.err.log</string>
</dict>
</plist>
PLIST

echo "Reloading LaunchAgent..."
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT_PATH" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENT_PATH"
launchctl kickstart -k "gui/$(id -u)/${LAUNCH_AGENT_ID}"

echo
echo "Installed and running."
echo "Config file: $APP_DIR/config.json"
echo "Logs: /tmp/${LAUNCH_AGENT_ID}.out.log and /tmp/${LAUNCH_AGENT_ID}.err.log"
