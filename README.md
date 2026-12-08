# luci-app-h69k-overview-pipe · 数据管道 1V1.1.0

只读的 LuCI **管道拓扑**看板：一眼看清流量怎么走。以 HinLink H69K Max（ImmortalWrt）为原型，并适配通用 OpenWrt / ImmortalWrt。

**如果好用，欢迎点右上角 Star 支持一下**——比打赏更有用。

作者 [@Hawthorne359](https://github.com/Hawthorne359) · 许可证 [MIT](LICENSE) · 性质：**只读**（不拨号、不改路由 / 防火墙 / nft、不改 OpenClash 等代理；安装卸载都不会 `network reload`）

<p align="center">
  <img src="docs/preview-overview.png" alt="管道拓扑示意（示例数据）" width="920" />
</p>
<p align="center">
  <img src="docs/preview-path-lit.png" alt="点亮终端到出口路径（示例数据）" width="920" />
</p>

<p align="center"><sub>以上为示例数据示意，非某台现网的真实主机名。</sub></p>

---

## 快速开始

1. 在 [Releases · v1.1.0](https://github.com/Hawthorne359/luci-app-h69k-overview-pipe/releases/tag/v1.1.0) 下载：
   - `luci-app-h69k-overview-pipe_1.1.0_all.ipk`（推荐，opkg）
   - 或同内容的 `.apk` 后缀副本（**不是** Android 包，同样用 `opkg install`）
2. 传到路由器后安装：

```sh
opkg install ./luci-app-h69k-overview-pipe_1.1.0_all.ipk
```

3. 打开 LuCI：**状态 → 管道拓扑**

依赖：`luci-base`、`python3-light`（opkg 一般会自动装）。**不依赖** `h69k-uplink`。包架构为 `all`，ARM / x86 共用这一份即可。

校验见仓库根目录 `SHA256SUMS`。

---

## 卸载

```sh
opkg remove luci-app-h69k-overview-pipe
```

也可使用 `luci-preview-package/scripts/` 下的手工安装 / 回滚脚本。只删除本应用文件，不影响其他 LuCI 页面。

---

## 弱机：调慢刷新率

默认与 H69K 现网一致：速率约 **25 ms**，状态快照约 **500 ms**。机器偏弱时只建议**调大**间隔：

```sh
uci set luci.h69k_pipe=h69k_pipe
uci set luci.h69k_pipe.rate_ms='50'
uci set luci.h69k_pipe.status_ms='1000'
uci commit luci
```

然后重新打开「管道拓扑」页面（必要时 `/etc/init.d/rpcd reload`）。**不需要** `network reload`。

| 选项 | 含义 | 默认 | 允许范围 |
|------|------|------|----------|
| `rate_ms` | 速率 / 管流动画间隔 | 25 | 25–5000 |
| `status_ms` | 结构 / 状态快照间隔 | 500 | 250–30000 |
| `rtt_probe_ms` | 预留，前端暂未使用 | 不设置 | 1000–600000 |

查看：`uci show luci.h69k_pipe`  
恢复默认：删掉对应选项后 `uci commit luci`。  
说明：速率守护只在启动时读一次 `rate_ms`；若改完立刻重开页面它还在跑，先关页面约 10 秒再开。

---

## 通用性摘要

详见 [COMPAT.md](COMPAT.md)。

- **上联**：有 `/var/run/h69k-uplink.status.json` 就用它；没有则 netifd + 默认路由推断，不造幽灵口。
- **Tailscale**：没有就不画支路；本版只认单个 Tailscale，不画 WireGuard 等。
- **OpenClash**：没装或没开就不画黄色「经 OpenClash」支路（Passwall / mihomo 等不会被画成 OC），只保留直出。

---

## 1V1.1.0 相对 1V1.0.2

- 无 h69k-uplink 时的 netifd 回退
- UCI 可调刷新率（`luci.h69k_pipe`）
- `features.openclash`：无 OC 不画黄管
- 客户端配色去重（避免相邻终端同色）

---

## English

Read-only LuCI **pipe topology** dashboard for OpenWrt / ImmortalWrt (prototyped on HinLink H69K Max). It never dials, never rewrites routes/firewall/nft, and never changes OpenClash; install/remove does **not** `network reload`.

**If this helps you, please star the repo** — it helps more than anything else.

### Quick start

1. Download the `.ipk` (or the same-bytes `.apk` rename — **not** Android) from [Releases · v1.1.0](https://github.com/Hawthorne359/luci-app-h69k-overview-pipe/releases/tag/v1.1.0).
2. `opkg install ./luci-app-h69k-overview-pipe_1.1.0_all.ipk`
3. LuCI → **Status → Pipe topology** (菜单文案以固件语言为准)

`Architecture: all` — one package for ARM and x86. Optional refresh tuning via UCI `luci.h69k_pipe` (`rate_ms` / `status_ms`); see the Chinese section above for exact commands. Compatibility notes: [COMPAT.md](COMPAT.md).

Screenshots above use **sample/fixture data**, not a live LAN dump.
