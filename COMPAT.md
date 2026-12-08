# 普适性 / COMPAT · 数据管道 1V1.1.0

作者：@Hawthorne359  
只读：不影响转发；不拨号；不改 OpenClash / nft / 防火墙。

原型机：HinLink H69K Max（ImmortalWrt，带 h69k-uplink 守护、Tailscale、OpenClash）。
下面说明在其他 OpenWrt / ImmortalWrt 机器上，缺少这些组件时页面会怎么显示。

## 1. 上联来源：h69k-uplink 优先，没有就用 netifd 回退
1. **优先**：`/var/run/h69k-uplink.status.json` 存在且 `links` 不为空时，直接用它，完全跳过推断。H69K 原型机走的就是这条路。
2. **回退**（没有守护文件，或 `links` 为空）：只读 `ubus call network.interface dump` + 默认路由 + `/sys/class/net`：

| 类别 | 判定 |
|------|------|
| cell | `wwan*` / `rmnet*`，或接口 proto 为 qmi / ncm / mbim / modemmanager |
| wan | netifd 中名为 `wan*` 的接口对应的设备，或默认路由落在非 br-lan、非无线 STA、非 cell/usb 的有线口 |
| usb | 挂在 USB 总线上的 RNDIS / iPhone 等共享口，且不是 modem 数据口 |
| tether | 无线 STA 客户端口（`*-sta*`） |

- `path_uplink` = 默认路由 `dev` 所属的类别；没有默认路由时为 `null`。
- `br-lan` / `docker*` / `veth*` / `tailscale0` 等不会被当成上联；sysfs 里不存在的口不会生成节点。
- 结果写在 `_meta.uplink_source`：`h69k-uplink` 或 `netifd-fallback`。
- `h69k-uplink` 是**可选**组件，不在 ipk 的依赖里。

## 2. Tailscale：没有就不画
- `features.tailscale` 仅在存在 `tailscale0` **且** tailscaled 在跑时为 `true`。
- 为 `false` 时不画 TS 卡、不画 `h69k-tailscale` / `tailscale-lan` 支路。
- **本版只支持单个 Tailscale**；WireGuard 等其他虚拟隧道不支持、不画、不推断。

## 3. OpenClash：没有就不画黄色 OC 支路
- `features.openclash` 判定：
  - 已安装：存在 `/etc/config/openclash` 或 `/etc/init.d/openclash`；
  - 为 `true`：已安装，并且 OpenClash 已启用，或正在运行且 clash 核心是从 `/etc/openclash` 启动的。
  - 为 `false`：没装（例如只装了 Passwall / mihomo / Nikki），或装了但没启用、也没在运行。
- `false` 时：不画黄色 `proc-openclash` 管，不画 OC 法兰；直出管居中接入当前上联底部；牌匾和底部图例改成「直出」文案。
- Passwall 等其他代理**不会**被画成 OpenClash。
- 离线示例数据 `fixture.json` 里 `features.openclash=true`，打开离线夹具时仍会演示 OC 双路。

## 4. LAN 口
- `lan_ports_present` 只列 sysfs 里实际存在的 `eth0` / `eth1` / `wifi`；缺少的口不画对应卡片和支管。

## 5. 刷新率
- UCI：`luci.h69k_pipe.rate_ms` / `status_ms`（可选 `rtt_probe_ms`），也可以用 `h69k_flow.@poll[0].*`。
- 默认 rate=25 ms、status=500 ms（与 H69K 现网一致）；下限 25 / 250 ms，上限 5000 / 30000 ms。
- status 输出 `poll.*`，并镜像到 `_meta.rate_ms` / `_meta.poll_ms`；前端只按返回值轮询。
- 弱机只调慢。命令见 README「刷新率」一节。

## 6. 客户端配色去重
- status 里的 `dedupe_client_colors()` 按客户端 id（MAC）排序：先出现的客户端保留自己的颜色，后面撞色的换到调色板里第一个空闲颜色。
- oppo / xiaomi / pad / phone 这类主机名不再被强制映射成同一种颜色。

## 场景期望（摘要）
| 场景 | 必有管道 | 禁止出现 |
|------|------|------|
| H69K 原型（守护 + TS + OC） | cell-internet, proc-openclash, proc-direct, h69k-tailscale, tailscale-lan, h69k-eth0/eth1/wifi | — |
| 无 Tailscale | 同上，去掉 TS | h69k-tailscale, tailscale-lan |
| 无 OpenClash（未装 / 未启用 / 只装 Passwall） | 同上，去掉 proc-openclash | proc-openclash |
| 无 h69k-uplink 守护 | 与有守护时同一套字段；`_meta.uplink_source=netifd-fallback` | 幽灵上联 |
| 单上联、无 TS、无 OC | h69k-lan, 直出 | h69k-tailscale, tailscale-lan, proc-openclash |

机器可读版本：`audit-scenarios.json`。
