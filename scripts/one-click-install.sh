#!/bin/sh
# luci-app-h69k-overview-pipe · one-click runtime deps + app install
# Run ON the router as root. Safe: does not network reload / dial / touch OC nft.
#
# Usage:
#   sh one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.2_all.ipk
#   sh one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.2_files.tgz
#   sh one-click-install.sh --deps-only
#
# Detects opkg (classic OpenWrt) or apk (ImmortalWrt snapshots). Installs every
# hard runtime dependency first, then the app. Optional tools are installed when
# the feed has them; missing optionals only warn.

set -eu

PKG_FILE=""
DEPS_ONLY=0
SKIP_UPDATE=0

usage() {
	sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
	exit 1
}

for arg in "$@"; do
	case "$arg" in
		--deps-only) DEPS_ONLY=1 ;;
		--skip-update) SKIP_UPDATE=1 ;;
		-h|--help) usage ;;
		*)
			if [ -z "$PKG_FILE" ]; then PKG_FILE=$arg
			else echo "ERROR: unexpected arg: $arg" >&2; usage
			fi
			;;
	esac
done

if [ "$DEPS_ONLY" -eq 0 ] && [ -z "$PKG_FILE" ]; then
	echo "ERROR: pass the .ipk / .apk / _files.tgz path, or --deps-only" >&2
	usage
fi
if [ -n "$PKG_FILE" ] && [ ! -f "$PKG_FILE" ]; then
	echo "ERROR: file not found: $PKG_FILE" >&2
	exit 1
fi

have() { command -v "$1" >/dev/null 2>&1; }

PM=""
if have opkg; then PM=opkg
elif have apk; then PM=apk
else
	echo "ERROR: neither opkg nor apk found. This script only supports OpenWrt/ImmortalWrt." >&2
	exit 1
fi
echo "PKG_MGR=$PM"

# --- dependency sets -------------------------------------------------------
# Hard: page will not load / status will not run without these.
# Recommended: richer topology (OC API detail, wired MAC table, HTTPS feeds).
# Optional features: not installed by default (OpenClash / Tailscale / hostapd).

HARD="luci-base python3-light python3-base rpcd rpcd-mod-file ubus uci uhttpd cgi-io"
# luci-compat: older helper APIs; harmless if absent from feed
# luci / luci-light / luci-ssl: meta UI so the menu is reachable in a browser
RECOMMENDED="luci-compat curl ca-bundle ca-certificates jsonfilter"
# Prefer a full LuCI meta if none is installed yet
LUCI_META="luci-ssl luci luci-light"
# ip / brctl: usually busybox; if missing, try these packages
TOOL_FALLBACKS="ip-full bridge"

pm_update() {
	if [ "$SKIP_UPDATE" -eq 1 ]; then
		echo "SKIP package index update (--skip-update)"
		return 0
	fi
	echo "Updating package index..."
	if [ "$PM" = opkg ]; then
		opkg update || echo "WARN: opkg update failed; will try with cached lists"
	else
		# apk update may warn on missing video feed cache — continue
		apk update 2>/dev/null || apk update --allow-untrusted 2>/dev/null || \
			echo "WARN: apk update failed; will try with cached indexes"
	fi
}

pm_install_one() {
	# install one package; return 0 on success or already installed
	_pkg=$1
	if [ "$PM" = opkg ]; then
		if opkg status "$_pkg" 2>/dev/null | grep -q '^Status:.*installed'; then
			echo "  already: $_pkg"
			return 0
		fi
		if opkg install "$_pkg"; then
			echo "  installed: $_pkg"
			return 0
		fi
		return 1
	fi
	# apk
	if apk info -e "$_pkg" >/dev/null 2>&1; then
		echo "  already: $_pkg"
		return 0
	fi
	if apk add --allow-untrusted "$_pkg"; then
		echo "  installed: $_pkg"
		return 0
	fi
	return 1
}

pm_install_list() {
	_label=$1
	shift
	echo "== $_label =="
	_fail=0
	for _p in "$@"; do
		if ! pm_install_one "$_p"; then
			echo "  MISSING: $_p"
			_fail=1
		fi
	done
	return $_fail
}

ensure_bin() {
	# ensure_bin <name> <apk/opkg package to try if missing>
	_bin=$1
	_pkg=${2:-}
	if have "$_bin"; then
		echo "  bin ok: $_bin -> $(command -v "$_bin")"
		return 0
	fi
	if [ -n "$_pkg" ]; then
		echo "  bin missing $_bin — trying package $_pkg"
		pm_install_one "$_pkg" || true
	fi
	if have "$_bin"; then
		echo "  bin ok: $_bin -> $(command -v "$_bin")"
		return 0
	fi
	echo "  WARN: $_bin still missing"
	return 1
}

pm_update

HARD_FAIL=0
pm_install_list "hard runtime deps" $HARD || HARD_FAIL=1

echo "== recommended =="
for _p in $RECOMMENDED; do
	pm_install_one "$_p" || echo "  WARN optional/recommended not in feed: $_p"
done

echo "== LuCI meta (install first available) =="
_meta_ok=0
for _p in $LUCI_META; do
	if pm_install_one "$_p"; then _meta_ok=1; break; fi
done
[ "$_meta_ok" -eq 1 ] || echo "  WARN: no luci / luci-light / luci-ssl — install a LuCI meta package yourself"

echo "== tool binaries =="
ensure_bin python3 python3-base || HARD_FAIL=1
ensure_bin ubus ubus || HARD_FAIL=1
ensure_bin uci uci || HARD_FAIL=1
ensure_bin ip ip-full || true
ensure_bin brctl bridge || true
ensure_bin curl curl || true
ensure_bin pidof busybox || true

echo "== python modules (stdlib used by rate/status) =="
if ! python3 - <<'PY'
import json, os, sys, time, subprocess, fcntl
print("pyok", sys.version.split()[0])
PY
then
	echo "ERROR: python3 cannot import json/fcntl/subprocess — install python3-light / python3-base" >&2
	HARD_FAIL=1
fi

if [ "$HARD_FAIL" -ne 0 ]; then
	echo "ERROR: hard dependencies incomplete. Fix the MISSING lines above, then re-run." >&2
	exit 2
fi

if [ "$DEPS_ONLY" -eq 1 ]; then
	echo "DEPS_ONLY_OK"
	exit 0
fi

# --- install application ---------------------------------------------------
echo "== install app from $PKG_FILE =="
case "$PKG_FILE" in
	*.ipk|*.apk)
		if [ "$PM" = opkg ]; then
			# classic OpenWrt ipk (our .apk is the same bytes, for download naming only)
			opkg install --force-reinstall "$PKG_FILE" || opkg install "$PKG_FILE"
		else
			echo "NOTE: ImmortalWrt apk cannot consume the classic OpenWrt .ipk format."
			echo "      Extracting payload and installing files (tracked as sidecar copy)."
			TMP=$(mktemp -d)
			# busybox ar may exist; else use tar if someone passed a tgz misnamed
			(
				cd "$TMP"
				if have ar; then
					ar x "$PKG_FILE" data.tar.gz 2>/dev/null || ar x "$PKG_FILE" data.tar.xz 2>/dev/null || true
				fi
				if [ -f data.tar.gz ]; then
					tar -xzf data.tar.gz
				elif [ -f data.tar.xz ]; then
					tar -xJf data.tar.xz
				else
					echo "ERROR: could not extract data.tar.gz from $PKG_FILE (need ar)." >&2
					echo "       Prefer luci-app-h69k-overview-pipe_*_files.tgz on apk systems." >&2
					rm -rf "$TMP"
					exit 3
				fi
				# copy like install-to-router.sh
				mkdir -p /usr/share/luci/menu.d /usr/share/rpcd/acl.d /usr/libexec \
					/www/luci-static/resources/view/h69k \
					/www/luci-static/resources/h69k-overview-pipe/v36
				cp -a usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json /usr/share/luci/menu.d/
				cp -a usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json /usr/share/rpcd/acl.d/
				cp -a usr/libexec/h69k-overview-pipe-status /usr/libexec/
				cp -a usr/libexec/h69k-overview-pipe-rate /usr/libexec/
				chmod 0755 /usr/libexec/h69k-overview-pipe-status /usr/libexec/h69k-overview-pipe-rate
				cp -a www/luci-static/resources/view/h69k/overview_pipe_v36.js /www/luci-static/resources/view/h69k/
				cp -a www/luci-static/resources/h69k-overview-pipe/v36/preview.html /www/luci-static/resources/h69k-overview-pipe/v36/
				cp -a www/luci-static/resources/h69k-overview-pipe/v36/fixture.json /www/luci-static/resources/h69k-overview-pipe/v36/
			)
			rm -rf "$TMP"
		fi
		;;
	*_files.tgz|*.tar.gz)
		TMP=$(mktemp -d)
		tar -xzf "$PKG_FILE" -C "$TMP"
		mkdir -p /usr/share/luci/menu.d /usr/share/rpcd/acl.d /usr/libexec \
			/www/luci-static/resources/view/h69k \
			/www/luci-static/resources/h69k-overview-pipe/v36
		cp -a "$TMP"/usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json /usr/share/luci/menu.d/
		cp -a "$TMP"/usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json /usr/share/rpcd/acl.d/
		cp -a "$TMP"/usr/libexec/h69k-overview-pipe-status /usr/libexec/
		cp -a "$TMP"/usr/libexec/h69k-overview-pipe-rate /usr/libexec/
		chmod 0755 /usr/libexec/h69k-overview-pipe-status /usr/libexec/h69k-overview-pipe-rate
		cp -a "$TMP"/www/luci-static/resources/view/h69k/overview_pipe_v36.js /www/luci-static/resources/view/h69k/
		cp -a "$TMP"/www/luci-static/resources/h69k-overview-pipe/v36/preview.html /www/luci-static/resources/h69k-overview-pipe/v36/
		cp -a "$TMP"/www/luci-static/resources/h69k-overview-pipe/v36/fixture.json /www/luci-static/resources/h69k-overview-pipe/v36/
		rm -rf "$TMP"
		;;
	*)
		echo "ERROR: unsupported package file: $PKG_FILE" >&2
		exit 1
		;;
esac

rm -f /tmp/luci-indexcache* 2>/dev/null || true
rm -rf /tmp/luci-modulecache 2>/dev/null || true
mkdir -p /tmp/luci-modulecache
[ -x /etc/init.d/rpcd ] && /etc/init.d/rpcd reload >/dev/null 2>&1 || true
[ -x /etc/init.d/uhttpd ] && /etc/init.d/uhttpd reload >/dev/null 2>&1 || true

echo "== verify =="
test -x /usr/libexec/h69k-overview-pipe-status
test -x /usr/libexec/h69k-overview-pipe-rate
test -f /usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json
test -f /usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json
# status should emit JSON
if /usr/libexec/h69k-overview-pipe-status status 2>/dev/null | grep -q '"ok":true'; then
	echo "  status JSON: ok"
else
	echo "  WARN: status did not return ok=true — check python3 / ubus"
fi

echo
echo "INSTALL_OK luci-app-h69k-overview-pipe 1V1.1.2"
echo "OPEN LuCI → 状态 → 管道拓扑"
echo "NOTE read-only; no network reload. Optional features (not auto-installed):"
echo "     OpenClash → yellow OC pipe; Tailscale → TS branch; hostapd → Wi-Fi clients."
