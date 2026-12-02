#!/bin/bash
set -euo pipefail
LABEL=com.bportnoy.chat-link-guard
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist" "$HOME/.local/bin/chat-link-guard"
echo "chat-link-guard removed."
