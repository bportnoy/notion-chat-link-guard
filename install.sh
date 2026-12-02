#!/bin/bash
# Builds chat-link-guard and starts it at login with a LaunchAgent.
set -euo pipefail
cd "$(dirname "$0")"

LABEL=com.bportnoy.chat-link-guard
BIN="$HOME/.local/bin/chat-link-guard"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/chat-link-guard.log"

swift build -c release
mkdir -p "$(dirname "$BIN")" "$(dirname "$PLIST")"
install -m 755 .build/release/chat-link-guard "$BIN"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>$LABEL</string>
	<key>ProgramArguments</key><array><string>$BIN</string></array>
	<key>RunAtLoad</key><true/>
	<key>KeepAlive</key><true/>
	<key>ProcessType</key><string>Interactive</string>
	<key>StandardOutPath</key><string>$LOG</string>
	<key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
PLIST

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "chat-link-guard is running. Log: $LOG"
