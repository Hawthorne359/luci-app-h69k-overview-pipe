# luci-app-h69k-overview-pipe · 数据管道 1V1.1.0

作者：**@Hawthorne359**  
许可证：**MIT**（见 `LICENSE`）  
性质：**只读看板**。只读取接口计数、上联状态和 UCI 里的刷新间隔；不拨号，不改路由 / 防火墙 / nft，不改 OpenClash 等代理配置，安装和卸载都**不会** `network reload`。

以 HinLink H69K Max（ImmortalWrt）为原型开发，按通用 OpenWrt / ImmortalWrt 做了适配：没有 H69K 专用上联守护、没有 Tailscale、没有 OpenClash 的机器也能正常显示。

## 下载
| 文件 | 说明 |
|------|------|
| `luci-app-h69k-overview-pipe_1.1.0_all.ipk` | OpenWrt / ImmortalWrt **opkg** 安装包（推荐） |
| `luci-app-h69k-overview-pipe_1.1.0_all.apk` | 与上面的 `.ipk` **逐字节相同**的副本，只是改了后缀，方便习惯叫 “apk” 的下载页。**不是 Android APK**，也不是 apk-tools v3 签名格式的包，请同样用 `opkg install` 安装。 |

校验：见 `SHA256SUMS`（两个包）和 `PAYLOAD-MD5.txt`（包内各文件）。

## 安装
依赖：`luci-base`、`python3-light`（opkg 会自动装）。**不依赖** `h69k-uplink` 上联守护，它是可选项。

```sh
# 把 ipk 传到路由器后：
opkg install ./luci-app-h69k-overview-pipe_1.1.0_all.ipk

# 或者不用 opkg，手工复制（在路由器上执行）：
sh luci-preview-package/scripts/install-to-router.sh ./luci-preview-package/files
```

装好后打开 LuCI：**状态 → 管道拓扑**。安装过程只清 LuCI 缓存并 reload `rpcd` / `uhttpd`，不会 `network reload`。

## 卸载 / 回滚
```sh
opkg remove luci-app-h69k-overview-pipe
# 或
sh luci-preview-package/scripts/rollback-on-router.sh
```
只删除本应用自己的文件，不影响状态概览首页、数据流向、DNS 等其他页面。

## 刷新率（弱机可调慢）
页面的两个刷新间隔由 UCI `luci.h69k_pipe` 控制，status 助手读出来放进 `poll.*`，前端按返回值轮询：

| 选项 | 含义 | 默认（= H69K 现网） | 允许范围 |
|------|------|------|------|
| `rate_ms` | 速率数字 / 管流动画的刷新间隔 | 25 ms | 25 – 5000 |
| `status_ms` | 结构 / 状态快照的刷新间隔 | 500 ms | 250 – 30000 |
| `rtt_probe_ms` | 预留字段，目前只读出并回传，前端暂未使用 | 不设置 | 1000 – 600000 |

配置弱一些的路由器建议只**调大**间隔（调慢），不要低于下限。例如把速率刷新放慢到 50 ms、状态刷新放慢到 1 s：

```sh
uci set luci.h69k_pipe=h69k_pipe
uci set luci.h69k_pipe.rate_ms='50'
uci set luci.h69k_pipe.status_ms='1000'
uci commit luci
```

然后重新打开「状态 → 管道拓扑」页面（必要时 `/etc/init.d/rpcd reload`）。**不需要** `network reload`。

页面顶部的提示条和前端轮询会跟着 `poll.*` 更新。速率采样守护只在启动时读一次 `rate_ms`：如果改完马上重开页面它还在跑，就先把页面关掉约 10 秒（它会因心跳超时自动退出），再重新打开。

查看当前值：
```sh
uci show luci.h69k_pipe
/usr/libexec/h69k-overview-pipe-status status | grep -o '"poll":{[^}]*}'
```

恢复默认（删掉这两个选项即可）：
```sh
uci -q delete luci.h69k_pipe.rate_ms
uci -q delete luci.h69k_pipe.status_ms
uci commit luci
```

## 通用性（摘要）
详见 `COMPAT.md`：
- **上联来源**：优先读 `/var/run/h69k-uplink.status.json`；没有这个文件时，回退用 netifd（`ubus network.interface dump`）+ 默认路由 + sysfs 推断 cell / wan / usb / tether。
- **Tailscale**：只有 `features.tailscale === true`（存在 `tailscale0` 且 tailscaled 在跑）才画 TS 支路；没有就不画。本版只支持单个 Tailscale，不支持 WireGuard 等其他隧道。
- **OpenClash**：只有装了并启用 / 运行 OpenClash 时，才画黄色「经 OpenClash」支路；没装或没开（包括只装了 Passwall、mihomo、Nikki 等）就不画这条黄管，只保留直出。其他代理不会被画成 OpenClash。

## 1V1.1.0 相对 1V1.0.2 的变化
- 新增没有 h69k-uplink 守护时的 netifd 回退推断（有守护文件时仍走原路径，H69K 现网观感不变）。
- 刷新间隔可通过 UCI `luci.h69k_pipe` 调节，默认仍是 25 / 500 ms。
- 新增 `features.openclash`：没有 OpenClash 时，黄色 OC 支路整条不画。
- 恢复客户端配色去重（`dedupe_client_colors`）：按 MAC 顺序分配，尽量不让不同客户端撞色。
- 版本标识改为 1V1.1.0；`ASSET_REV` 由 `20261208v36ocgate973` 改为 `20261208v36rel110`（只用于浏览器缓存刷新）。

## 仓库结构
```
.
├── README.md / COMPAT.md / LICENSE (MIT)
├── SHA256SUMS / PAYLOAD-MD5.txt / audit-scenarios.json
├── ipk-control/        # ipk 控制文件：control、postinst、prerm、debian-binary
├── luci-app-h69k-overview-pipe_1.1.0_all.ipk   # opkg 包
├── luci-app-h69k-overview-pipe_1.1.0_all.apk   # 同上，逐字节相同的改名副本（非 Android）
└── luci-preview-package/
    ├── files/          # 包内文件的源码树（按路由器路径摆放）
    │   ├── usr/libexec/h69k-overview-pipe-status   # 只读状态助手（含 netifd 回退、UCI 刷新、features、配色去重）
    │   ├── usr/libexec/h69k-overview-pipe-rate     # 只读速率采样守护
    │   ├── usr/share/luci/menu.d/…json             # 菜单：状态 → 管道拓扑
    │   ├── usr/share/rpcd/acl.d/…json              # ACL：只读
    │   └── www/luci-static/resources/…
    ├── scripts/install-to-router.sh
    ├── scripts/rollback-on-router.sh
    └── INSTALL-ROLLBACK.md
```

## 自己打 ipk
ipk 是 `ar` 格式的 Debian 2.0 包，里面有 `debian-binary`、`control.tar.gz`、`data.tar.gz`：
```sh
mkdir -p stage
cp -a luci-preview-package/files stage/data
cp -a ipk-control stage/control            # control、postinst、prerm、debian-binary
mv stage/control/debian-binary stage/debian-binary
(cd stage/data && tar --format=gnu --numeric-owner --sort=name --owner=0 --group=0 -cpf - . | gzip -n -9 > ../data.tar.gz)
(cd stage/control && tar --format=gnu --numeric-owner --sort=name --owner=0 --group=0 -cpf - . | gzip -n -9 > ../control.tar.gz)
(cd stage && ar rc ../luci-app-h69k-overview-pipe_1.1.0_all.ipk debian-binary control.tar.gz data.tar.gz)
cp luci-app-h69k-overview-pipe_1.1.0_all.ipk luci-app-h69k-overview-pipe_1.1.0_all.apk
```
说明：目录的修改时间会写进 tar 头，所以重新打出来的包内容相同，但 sha256 可能和发布包不同。以 `SHA256SUMS` 里发布包的值为准。
