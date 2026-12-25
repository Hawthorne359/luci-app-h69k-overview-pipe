# luci-app-h69k-overview-pipe · 数据管道 1V1.1.2

只读的 LuCI **管道拓扑**看板：一眼看清流量怎么走。以 HinLink H69K Max（ImmortalWrt）为原型，并适配通用 OpenWrt / ImmortalWrt。

<p align="center">
  <a href="https://github.com/Hawthorne359/luci-app-h69k-overview-pipe/stargazers">
    <img src="https://img.shields.io/github/stars/Hawthorne359/luci-app-h69k-overview-pipe?style=for-the-badge&logo=github" alt="GitHub stars" />
  </a>
</p>

<h2 align="center">⭐ 如果好用，请点右上角 Star</h2>
<p align="center"><strong>比打赏更有用——顺手一颗星，仓库更好找，也更有动力继续维护。</strong></p>

作者 [@Hawthorne359](https://github.com/Hawthorne359) · 许可证 [MITNC-1.1](LICENSE)（MIT + No Capture License / `LicenseRef-MITNC-1.1`） · 性质：**只读**（不拨号、不改路由 / 防火墙 / nft、不改 OpenClash 等代理；安装卸载都不会 `network reload`）

<p align="center">
  <img src="docs/preview-overview.png" alt="管道拓扑示意（示例数据）" width="920" />
</p>
<p align="center">
  <img src="docs/preview-path-lit.png" alt="点亮终端到出口路径（示例数据）" width="920" />
</p>
<p align="center"><sub>以上为示例数据示意，非某台现网的真实主机名。</sub></p>

---

## 快速开始（一键装齐依赖 + 应用）

有人的固件很精简，缺 `python3` / `rpcd-mod-file` / `curl` 会直接打不开。**不要只装 ipk 就完事**——用下面的一键脚本，先把运行依赖装全，再装本应用，并做自检。

1. 从 [Releases · v1.1.2](https://github.com/Hawthorne359/luci-app-h69k-overview-pipe/releases/tag/v1.1.2) 下载到电脑，再拷进路由器 `/tmp`：
   - `one-click-install.sh`
   - **opkg 固件**：`luci-app-h69k-overview-pipe_1.1.2_all.ipk`
   - **apk 固件**（ImmortalWrt 新快照等）：`luci-app-h69k-overview-pipe_1.1.2_files.tgz`（推荐；经典 `.ipk` 不能直接 `apk add`）
   - 同内容的 `.apk` 后缀只是下载命名副本，**不是** Android 包
2. 在路由器上执行：

```sh
# opkg（经典 OpenWrt / 多数发行版）
sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.2_all.ipk

# apk（ImmortalWrt 快照等）
sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.2_files.tgz
```

3. 看到 `INSTALL_OK` 后，打开 LuCI：**状态 → 管道拓扑**

只要补依赖、暂不装应用：

```sh
sh /tmp/one-click-install.sh --deps-only
```

完整依赖表、手写 `opkg`/`apk` 命令、自检步骤见 **[DEPENDS.md](DEPENDS.md)**（务必看一眼，避免半路缺包）。

包架构为 `all`，ARM / x86 共用。校验见根目录 `SHA256SUMS`。

---

## 卸载

```sh
# opkg
opkg remove luci-app-h69k-overview-pipe

# apk 上若是文件拷贝安装：删应用文件即可（见 luci-preview-package/scripts/rollback-on-router.sh）
```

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

## 1V1.1.2 相对 1V1.1.1

- Wi-Fi 终端展开成多排时，下一排从上方长条阀的右侧接出，绕到下方横管，不再接到 HomePod 底部
- 每一排的速率标签放在本排卡片正下方；下面两排标签旁的虚线箭头补回，走法和第一排一样
- 下排接口法兰贴在横管下沿外侧，和上排阀底法兰同一套画法；横管左端伸出最左边的卡片，末端做成圆头收口
- 第一排上方的竖管缩短一半：三排 Wi-Fi 设备连同下面的横管一起上移，长条阀和阀上方的短管不动，三排竖管长度更接近
- 页面版本号改为 1V1.1.2

<p align="center">
  <img src="docs/wifi-expanded-13.png" alt="13 台 Wi-Fi 终端展开：三排，下排从阀右侧接出" width="920" />
</p>

## 1V1.1.1 相对 1V1.1.0

- 一键安装脚本：自动识别 `opkg` / `apk`，装齐硬依赖与推荐依赖后再装应用并自检
- 控制文件 `Depends` 写全：`luci-base`、`python3-light`、`python3-base`、`rpcd`、`rpcd-mod-file`、`ubus`、`uci`
- 新增 [DEPENDS.md](DEPENDS.md) 明细；apk 固件另附 `_files.tgz`

## 1V1.1.0 相对 1V1.0.2

- 无 h69k-uplink 时的 netifd 回退
- UCI 可调刷新率（`luci.h69k_pipe`）
- `features.openclash`：无 OC 不画黄管
- 客户端配色去重（避免相邻终端同色）

---

## English

Read-only LuCI **pipe topology** dashboard for OpenWrt / ImmortalWrt (prototyped on HinLink H69K Max). It never dials, never rewrites routes/firewall/nft, and never changes OpenClash; install/remove does **not** `network reload`.

<p align="center"><strong>⭐ If this helps you, please star the repo</strong> — it helps more than anything else.</p>

### Quick start

1. Download from [Releases · v1.1.2](https://github.com/Hawthorne359/luci-app-h69k-overview-pipe/releases/tag/v1.1.2): `one-click-install.sh` plus the `.ipk` (opkg) or `_files.tgz` (apk-based ImmortalWrt snapshots).
2. On the router: `sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.2_all.ipk` (or the `_files.tgz` on apk).
3. LuCI → **Status → Pipe topology** (menu label follows firmware language)

`Architecture: all`. Full dependency list: [DEPENDS.md](DEPENDS.md). Compatibility: [COMPAT.md](COMPAT.md). Screenshots use **sample/fixture data**.
