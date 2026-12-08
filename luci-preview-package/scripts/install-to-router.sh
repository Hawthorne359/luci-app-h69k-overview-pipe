#!/bin/sh
# BusyBox-friendly. Run ON the router after files are staged.
# ONLY creates/overwrites THIS preview app's own paths.
# Does NOT touch: status/overview homepage, flow_v18, dns_v19, uplink, OpenClash.
set -eu
SRC=${1:?usage: install-to-router.sh <files-root-or-staging-dir>}

if [ -d "$SRC/usr/share/luci/menu.d" ]; then
	ROOT="$SRC"
elif [ -d "$SRC/files/usr/share/luci/menu.d" ]; then
	ROOT="$SRC/files"
else
	echo "ERROR: cannot find usr/share/luci/menu.d under $SRC" >&2
	exit 1
fi

test -f "$ROOT/www/luci-static/resources/view/h69k/overview_pipe_v36.js"
test -f "$ROOT/www/luci-static/resources/h69k-overview-pipe/v36/preview.html"
test -f "$ROOT/www/luci-static/resources/h69k-overview-pipe/v36/fixture.json"
test -f "$ROOT/usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json"
test -f "$ROOT/usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json"
test -f "$ROOT/usr/libexec/h69k-overview-pipe-status"
test -f "$ROOT/usr/libexec/h69k-overview-pipe-rate"

mkdir -p \
	/usr/share/luci/menu.d \
	/usr/share/rpcd/acl.d \
	/usr/libexec \
	/www/luci-static/resources/view/h69k \
	/www/luci-static/resources/h69k-overview-pipe/v36

cp "$ROOT/usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json" \
	/usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json
cp "$ROOT/usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json" \
	/usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json

cp "$ROOT/usr/libexec/h69k-overview-pipe-status" \
	/usr/libexec/h69k-overview-pipe-status
chmod 0755 /usr/libexec/h69k-overview-pipe-status
cp "$ROOT/usr/libexec/h69k-overview-pipe-rate" \
	/usr/libexec/h69k-overview-pipe-rate
chmod 0755 /usr/libexec/h69k-overview-pipe-rate

cp "$ROOT/www/luci-static/resources/view/h69k/overview_pipe_v36.js" \
	/www/luci-static/resources/view/h69k/overview_pipe_v36.js

cp "$ROOT/www/luci-static/resources/h69k-overview-pipe/v36/preview.html" \
	/www/luci-static/resources/h69k-overview-pipe/v36/preview.html
cp "$ROOT/www/luci-static/resources/h69k-overview-pipe/v36/fixture.json" \
	/www/luci-static/resources/h69k-overview-pipe/v36/fixture.json

rm -f /tmp/luci-indexcache*
rm -rf /tmp/luci-modulecache
mkdir -p /tmp/luci-modulecache
/etc/init.d/rpcd reload >/dev/null 2>&1 || true
/etc/init.d/uhttpd reload >/dev/null 2>&1 || true
echo INSTALL_OK overview_pipe_v36 1V1.1.0
echo MENU_PATH admin/status/h69k_overview_pipe
echo OPEN "状态 → 管道拓扑"
echo NOTE "read-only live; no network reload / dial"
