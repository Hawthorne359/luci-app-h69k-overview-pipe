#!/bin/sh
# Remove the standalone overview-pipe app (v36; also cleans any legacy v12/v11 leftovers). Leaves flow_v18 / dns_v19 / overview homepage untouched.
set -eu
# stop rate sampler if running
if [ -x /usr/libexec/h69k-overview-pipe-rate ]; then
	/usr/libexec/h69k-overview-pipe-rate stop >/dev/null 2>&1 || true
fi
rm -f /usr/share/luci/menu.d/luci-app-h69k-overview-pipe.json
rm -f /usr/share/rpcd/acl.d/luci-app-h69k-overview-pipe.json
rm -f /usr/libexec/h69k-overview-pipe-status
rm -f /usr/libexec/h69k-overview-pipe-rate
rm -f /www/luci-static/resources/view/h69k/overview_pipe_v12.js
rm -f /www/luci-static/resources/view/h69k/overview_pipe_v36.js
rm -f /www/luci-static/resources/view/h69k/overview_pipe_v11.js
rm -rf /www/luci-static/resources/h69k-overview-pipe
rm -f /tmp/h69k-overview-pipe-rate.cache /tmp/h69k-overview-pipe-rate.cache.new
rm -f /tmp/h69k-overview-pipe-rate.live.json /tmp/h69k-overview-pipe-rate.live.json.new
rm -f /tmp/h69k-overview-pipe-rate.pid /tmp/h69k-overview-pipe-rate.heartbeat /tmp/h69k-overview-pipe-rate.lock
rm -f /tmp/luci-indexcache*
rm -rf /tmp/luci-modulecache
mkdir -p /tmp/luci-modulecache
/etc/init.d/rpcd reload >/dev/null 2>&1 || true
/etc/init.d/uhttpd reload >/dev/null 2>&1 || true
echo ROLLBACK_OK overview_pipe_preview_removed
