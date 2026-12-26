#!/usr/bin/env bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cd "$(dirname "$0")"
anchor=com.apple/000.local-screen-sharing
rules=/etc/pf.anchors/local.screen-sharing
label=local.screen-sharing-pf
plist=/Library/LaunchDaemons/$label.plist

if [[ $EUID != 0 ]]; then
    echo "Run with sudo to install the Screen Sharing firewall." >&2
    exit 1
fi

# Use the stock wildcard without flushing other services' active rules.
pfctl -sr | grep -E '^anchor ' | grep -F 'anchor "com.apple/*"'
pfctl -n -a "$anchor" -f rules.conf
plutil -lint "$label.plist"
helper=/Library/PrivilegedHelperTools/$label.sh
bash -n load.sh
install -o root -g wheel -m 644 rules.conf "$rules"
install -o root -g wheel -m 644 load.sh "$helper"
if launchctl print "system/$label" >/dev/null 2>&1; then
    launchctl bootout "system/$label"
fi
install -o root -g wheel -m 644 "$label.plist" "$plist"
launchctl bootstrap system "$plist"
sleep 2
launchctl print "system/$label" | grep 'last exit code = 0'
pfctl -si | grep 'Status: Enabled'
pfctl -a "$anchor" -sr | grep '5900'
