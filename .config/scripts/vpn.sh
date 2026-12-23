#!/usr/bin/env bash
# VPN toggle for openfortivpn@<name> (default vodafone) and Mullvad (name
# "mullvad"), used by the Quickshell network menu and the bar VPN drop-down.
# Usage: vpn.sh toggle|status [name]  (name = /etc/openfortivpn/<name>.conf, or mullvad)
# status prints a systemctl is-active state (active, activating, inactive...),
# or "missing" when there's no such config, so machines without one hide it.
# Mullvad's states are mapped onto the same words.
#
# toggle while connecting cancels. A failed connect stops the unit: the
# packaged unit has Restart=on-failure, and with a 90 s handshake timeout it
# never hits the start limit, so it would otherwise retry forever.
#
# Linux: passwordless start/stop relies on the polkit rule in
# /etc/polkit-1/rules.d/50-openfortivpn.rules.
# macOS: there's no systemd, so macos/openfortivpn-ctl runs openfortivpn
# through sudo; set it up once with: sudo ~/.config/scripts/macos/install-vpn

NAME="${2:-vodafone}"
UNIT="openfortivpn@$NAME.service"
# Run from a terminal on macOS there may be no notify-send (Laumei provides
# one to the bar); the toggle still works without it.
notify() { command -v notify-send >/dev/null && notify-send "$@"; }

# Plain-words reason for a failed connect, from the VPN's own log on stdin
# (only this attempt's lines). Shown in the notification.
explain() {
	log=$(cat)
	m() { grep -qiE "$1" <<<"$log"; }
	if m 'certificate validation failed'; then echo "The gateway's security certificate isn't trusted (did it change?)"
	elif m 'check the password'; then echo "Login rejected: wrong username or password"
	elif m 'tunnel mode is allowed'; then echo "Login worked, but the gateway refused the tunnel (realm or account permissions)"
	elif m 'SAML|Failed to get PIN|cookie'; then echo "The sign-in step (SAML / 2FA) failed"
	elif m 'Could not load configuration file'; then echo "The VPN config file is missing or unreadable"
	elif m 'resolve|Name or service not known|getaddrinfo'; then echo "Can't find the gateway: DNS lookup failed"
	elif m 'Connection refused'; then echo "The gateway refused the connection"
	elif m 'No route to host|Network is unreachable'; then echo "No route to the gateway: check your internet connection"
	elif m 'timed out|timeout'; then echo "The gateway didn't answer (blocked from this network or country?)"
	else
		e=$(grep -m1 -oE '(ERROR|error):? .*' <<<"$log" | sed -E 's/^(ERROR|error):? +//')
		echo "${e:0:160}" | grep . || echo "Connection failed, and the VPN gave no reason"
	fi
}

# Set by a cancel, so the blocked connect that it ends reports nothing.
CANCELLED="${XDG_RUNTIME_DIR:-/tmp}/vpn-cancelled-$NAME"

if [ "$NAME" = mullvad ]; then
	vpn_status() {
		command -v mullvad >/dev/null || { echo missing; return; }
		case "$(mullvad status -j 2>/dev/null | jq -r .state 2>/dev/null)" in
		connected) echo active ;;
		connecting) echo activating ;;
		disconnecting) echo deactivating ;;
		disconnected) echo inactive ;;
		*) echo failed ;;
		esac
	}
	# Bounded: an expired account or a blocked network would otherwise wait forever.
	vpn_start() { timeout 30 mullvad connect --wait >/dev/null 2>&1; }
	vpn_stop() { mullvad disconnect >/dev/null 2>&1; }
	vpn_why() {
		exp=$(mullvad account get 2>/dev/null | sed -n 's/^ *Expires at: *//p')
		if [ -n "$exp" ] && [ "$(date -d "$exp" +%s 2>/dev/null || echo 0)" -lt "$(date +%s)" ]; then
			echo "Subscription expired on ${exp%% *}: add time at mullvad.net"
		else
			mullvad status -j 2>/dev/null | jq -r '[.details | .. | strings] | join(" ")' | explain
		fi
	}
elif [ "$(uname)" = Darwin ]; then
	vpn_status() {
		pid=$(cat "/var/run/openfortivpn/$NAME.pid" 2>/dev/null)
		# ps, not kill -0: openfortivpn runs as root.
		if [ -n "$pid" ] && ps -p "$pid" >/dev/null 2>&1; then
			if grep -q 'Tunnel is up and running' "/var/run/openfortivpn/$NAME.log" 2>/dev/null; then
				echo active
			else
				echo activating
			fi
		else
			echo inactive
		fi
	}
	vpn_start() { sudo -n /usr/local/libexec/openfortivpn-ctl start "$NAME" 2>/dev/null; }
	vpn_stop() { sudo -n /usr/local/libexec/openfortivpn-ctl stop "$NAME"; }
	vpn_why() { cat "/var/run/openfortivpn/$NAME.log" 2>/dev/null | explain; }
else
	vpn_status() { systemctl is-active "$UNIT"; }
	# start blocks until the tunnel is up (Type=notify) or the unit fails
	vpn_start() { systemctl start "$UNIT" 2>/dev/null; }
	vpn_stop() { systemctl stop "$UNIT"; }
	vpn_why() { journalctl -u "$UNIT" --since "@$T0" -o cat 2>/dev/null | explain; }
fi

case "$1" in
toggle)
	case "$(vpn_status)" in
	active)
		vpn_stop
		notify -a "VPN" "󰖂 VPN: $NAME" "Disconnected"
		;;
	activating)
		touch "$CANCELLED"
		vpn_stop
		notify -a "VPN" "󰖂 VPN: $NAME" "Cancelled"
		;;
	*)
		rm -f "$CANCELLED"
		T0=$(date +%s)
		if vpn_start && [ "$(vpn_status)" = active ]; then
			notify -a "VPN" "󰖂 VPN: $NAME" "Connected"
		elif [ -e "$CANCELLED" ]; then
			rm -f "$CANCELLED"
		else
			why=$(vpn_why)
			vpn_stop # no retry loop, and Mullvad stops blocking traffic
			notify -u critical -a "VPN" "󰖂 VPN: $NAME" "$why"
		fi
		;;
	esac
	;;
status)
	if [ "$NAME" = mullvad ] || [ -e "/etc/openfortivpn/$NAME.conf" ]; then vpn_status; else echo missing; fi
	;;
*)
	echo "usage: vpn.sh toggle|status [name]" >&2
	exit 1
	;;
esac
