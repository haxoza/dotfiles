#!/usr/bin/env bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
anchor=com.apple/000.local-screen-sharing

# Tailscale's utun number can change on reconnect. Require its IPv6 prefix
# and a CGNAT address on the same interface. Fail closed while disconnected.
tunnel=$(ifconfig -a | awk '
    /^[^[:space:]]/ { iface=$1; sub(/:$/, "", iface) }
    iface ~ /^utun[0-9]+$/ && $1=="inet" && $2 ~ /^100\./ {
        split($2, octets, ".")
        if (octets[2]>=64 && octets[2]<=127) v4[iface]=$2
    }
    iface ~ /^utun[0-9]+$/ && $1=="inet6" && $2 ~ /^fd7a:115c:a1e0:/ { v6[iface]=$2 }
    END { for (i in v4) if (i in v6) { print i, v4[i], v6[i]; exit } }
')
{
    if [[ -n "$tunnel" ]]; then
        read -r iface ipv4 ipv6 <<< "$tunnel"
        echo "pass in quick on $iface inet proto tcp from 100.64.0.0/10 to $ipv4 port 5900"
        echo "pass in quick on $iface inet6 proto tcp from fd7a:115c:a1e0::/48 to $ipv6 port 5900"
        echo "pass in quick on $iface inet proto udp from 100.64.0.0/10 to $ipv4 port 5900:5902"
        echo "pass in quick on $iface inet6 proto udp from fd7a:115c:a1e0::/48 to $ipv6 port 5900:5902"
    fi
    cat /etc/pf.anchors/local.screen-sharing
} | pfctl -a "$anchor" -f -
if ! pfctl -si | grep 'Status: Enabled' >/dev/null; then
    pfctl -E
fi
