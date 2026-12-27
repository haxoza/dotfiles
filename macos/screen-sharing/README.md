# Screen Sharing over Tailscale

Opt in on the target Mac with Tailscale connected. Run from the repo root.

```sh
sudo /bin/bash macos/screen-sharing/install.sh
```

Enable Screen Sharing for the intended macOS account. Use the Mac's
`tailscale ip -4` address on TCP 5900. No Serve proxy is needed.
Tailnet policy determines which peers can reach the Mac.

The installer copies root-owned files outside the checkout. Reinstall after edits.
The launch daemon refreshes a dedicated PF anchor under the stock macOS
`com.apple/*` wildcard at load and every 30 seconds. It identifies the Tailscale
tunnel by its two address ranges. It allows TCP 5900 and UDP 5900–5902
(High Performance Screen Sharing) from the matching range on that interface
to its own address. Other incoming TCP 5900 and
UDP 5900–5902 traffic is dropped except on loopback. Local processes,
including SSH forwards, can still connect. This does not hide Bonjour
advertisements or change the addresses on which macOS listens.

PF must be running with the anchor loaded. A boot or external PF reset can
leave a gap before launchd applies the rules. Check after macOS updates.

```sh
sudo pfctl -si
sudo pfctl -a com.apple/000.local-screen-sharing -vvsr
launchctl print system/local.screen-sharing-pf
```

From another device on the same Wi-Fi, try the LAN IP with Tailscale off
(expect timeout), then the Tailscale IPv4 address with Tailscale on (expect
a login). A local connection to the Mac's own LAN IP can use loopback.

## Uninstall

Turn off Screen Sharing first to avoid exposing it on the LAN.

```sh
sudo launchctl bootout system/local.screen-sharing-pf
sudo pfctl -a com.apple/000.local-screen-sharing -F rules
sudo rm /Library/LaunchDaemons/local.screen-sharing-pf.plist \
  /Library/PrivilegedHelperTools/local.screen-sharing-pf.sh \
  /etc/pf.anchors/local.screen-sharing
```

Leave PF enabled for other services. A reboot clears outstanding PF references.
