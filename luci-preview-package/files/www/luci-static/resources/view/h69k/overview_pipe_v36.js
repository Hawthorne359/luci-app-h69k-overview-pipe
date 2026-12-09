'use strict';
'require view';
'require fs';
'require poll';

/* Standalone preview menu — 1V1.1.2 read-only live + rates (25ms).
 * Static assets: h69k-overview-pipe/v36/ (cache-bust path).
 * Full snapshot (incl. rtt) ~0.5s; rate patches ~25ms from h69k-overview-pipe-rate.
 * Does NOT call apply / network reload / dial / OC / nft.
 */

var ASSET_REV = '20261209v36wifiStrip4';
var POLL_SEC = 0.5;   // default live; may follow status.poll.status_ms / _meta.poll_ms
var RATE_MS = 25;   // default live; may follow status.poll.rate_ms / _meta.rate_ms
var iframeEl = null;
var bannerTitle = null;
var bannerBody = null;
var lastOk = false;
var statusTimer = null;   // t963: LuCI poll truncates intervals to whole seconds (interval>>>0) → own 500ms timer
var rateTimer = null;
var rateInFlight = false;
var statusInFlight = false;
var pollFromStatus = false; // apply poll.* once from first good status; defaults stay 25/500

function postToIframe(msg) {
	if (!iframeEl || !iframeEl.contentWindow) return;
	try {
		iframeEl.contentWindow.postMessage(msg, '*');
	} catch (e) { /* ignore */ }
}

function setBanner(live, detail) {
	if (!bannerTitle || !bannerBody) return;
	if (live) {
		bannerTitle.textContent = _('数据管道 · 现网只读');
		bannerBody.textContent = detail || _('只读采样上联状态与接口计数；隐藏标签页时暂停。不影响转发，不拨号，不改 OC / nft / 防火墙。');
	} else {
		bannerTitle.textContent = _('数据管道 · 夹具回退 · 非现网');
		bannerBody.textContent = detail || _('现网状态读取失败，iframe 回退到 fixture 示例数据。不影响转发。');
	}
}

function applyPollFromSnap(snap) {
	if (pollFromStatus || !snap) return;
	var p = snap.poll || {};
	var meta = snap._meta || {};
	var rate = (p.rate_ms != null) ? Number(p.rate_ms) : Number(meta.rate_ms);
	var status = (p.status_ms != null) ? Number(p.status_ms) : Number(meta.poll_ms);
	var changed = false;
	if (Number.isFinite(rate) && rate >= 25) {
		rate = Math.round(rate);
		if (rate !== RATE_MS) { RATE_MS = rate; changed = true; }
	}
	if (Number.isFinite(status) && status >= 250) {
		var sec = status / 1000;
		if (Math.abs(sec - POLL_SEC) > 0.001) { POLL_SEC = sec; changed = true; }
	}
	pollFromStatus = true;
	if (changed) {
		if (statusTimer) startStatusLoop();
		if (rateTimer) {
			window.clearInterval(rateTimer);
			rateTimer = window.setInterval(pullRates, RATE_MS);
		}
	}
}

function applySnapshot(raw) {
	var snap = null;
	try {
		snap = (typeof raw === 'string') ? JSON.parse(raw || '') : raw;
	} catch (e) {
		snap = null;
	}
	if (!snap || snap.ok === false) {
		lastOk = false;
		setBanner(false, _('状态助手不可用或返回错误 — 已回退 fixture。'));
		postToIframe({ type: 'h69k-overview-pipe-fixture-fallback' });
		return;
	}
	snap._live = true;
	snap._source = snap._source || 'h69k-overview-pipe-status';
	applyPollFromSnap(snap);
	lastOk = true;
	setBanner(true, _('path_uplink=%s · 在场 %s · 速率 ~%sms').format(
		snap.path_uplink || '—',
		(snap.uplinks_present || []).join(',') || '—',
		String(RATE_MS)
	));
	postToIframe({ type: 'h69k-overview-pipe-live', snapshot: snap });
}

function applyRatePatch(raw) {
	var snap = null;
	try {
		snap = (typeof raw === 'string') ? JSON.parse(raw || '') : raw;
	} catch (e) {
		return;
	}
	if (!snap || snap.ok === false) return;
	postToIframe({ type: 'h69k-overview-pipe-rates', rates: snap });
}

function pullStatus() {
	if (document.hidden) return Promise.resolve();
	if (statusInFlight) return Promise.resolve();
	statusInFlight = true;
	return L.resolveDefault(fs.exec_direct('/usr/libexec/h69k-overview-pipe-status', ['status']), '')
		.then(applySnapshot)
		.catch(function () {
			lastOk = false;
			setBanner(false, _('读取 /usr/libexec/h69k-overview-pipe-status 失败 — fixture 回退。'));
			postToIframe({ type: 'h69k-overview-pipe-fixture-fallback' });
		})
		.finally(function () { statusInFlight = false; });
}

function pullRates() {
	if (document.hidden) return;
	if (rateInFlight) return;
	rateInFlight = true;
	L.resolveDefault(fs.exec_direct('/usr/libexec/h69k-overview-pipe-status', ['rate']), '')
		.then(applyRatePatch)
		.catch(function () { /* keep last rates */ })
		.finally(function () { rateInFlight = false; });
}

function startStatusLoop() {
	stopStatusLoop();
	statusTimer = window.setInterval(pullStatus, Math.round(POLL_SEC * 1000));
}

function stopStatusLoop() {
	if (statusTimer) {
		window.clearInterval(statusTimer);
		statusTimer = null;
	}
}

function startRateLoop() {
	stopRateLoop();
	L.resolveDefault(fs.exec_direct('/usr/libexec/h69k-overview-pipe-status', ['rate-start']), '')
		.finally(function () {
			pullRates();
			rateTimer = window.setInterval(pullRates, RATE_MS);
		});
}

function stopRateLoop() {
	if (rateTimer) {
		window.clearInterval(rateTimer);
		rateTimer = null;
	}
	/* explicit stop; heartbeat TTL is backup if this fails */
	L.resolveDefault(fs.exec_direct('/usr/libexec/h69k-overview-pipe-status', ['rate-stop']), '')
		.catch(function () { /* ignore */ });
}

return view.extend({
	render: function () {
		var href = L.resource('h69k-overview-pipe/v36/preview.html') + '?v=' + ASSET_REV;
		bannerTitle = E('p', { 'style': 'margin:0 0 6px 0;font-weight:600' }, [
			_('数据管道 · 1V1.1.2 · 现网只读')
		]);
		bannerBody = E('p', { 'style': 'margin:0;opacity:.92' }, [
			_('独立可撤回菜单；结构约 0.5s 刷新，延迟看板打开时约 10s 探测一次（关页恢复 300s），速率约 25ms；管径/流速平滑过渡。隐藏暂停。')
		]);
		iframeEl = E('iframe', {
			src: href,
			title: _('数据管道 1V1.1.2'),
			style: 'display:block;width:100%;height:1320px;max-height:none;border:1px solid #c5d0d8;border-radius:8px;background:#060a11'
		});
		iframeEl.addEventListener('load', function () {
			pullStatus();
			startRateLoop();
		});
		document.addEventListener('visibilitychange', function () {
			if (document.hidden) {
				stopRateLoop();
				stopStatusLoop();
			} else {
				pullStatus();
				startRateLoop();
				startStatusLoop();
			}
		});
		/* t963: ~0.5s full-status refresh. LuCI's Poll stores interval>>>0 and ticks every 1000ms,
		   so 0.5 would become 0 and never fire — use a plain timer, paused while the tab is hidden. */
		startStatusLoop();
		return E('div', { 'class': 'h69k-overview-pipe-wrap' }, [
			E('div', {
				'class': 'alert-message notice',
				'style': 'margin-bottom:12px'
			}, [bannerTitle, bannerBody]),
			iframeEl
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
