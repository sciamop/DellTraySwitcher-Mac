#!/usr/bin/env zsh
set -euo pipefail

LAUNCH_AGENT_ID="com.sciamop2.delltrayswitcher.mac"
LAUNCH_AGENT_PATH="$HOME/Library/LaunchAgents/${LAUNCH_AGENT_ID}.plist"
APP_DIR="$HOME/Applications/DellTraySwitcher-Mac"

echo "Stopping LaunchAgent if loaded..."
launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT_PATH" 2>/dev/null || true

echo "Removing LaunchAgent plist..."
rm -f "$LAUNCH_AGENT_PATH"

echo "Removing installed app directory..."
rm -rf "$APP_DIR"

echo "Uninstalled."
