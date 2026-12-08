# 运行依赖明细 · 数据管道 1V1.1.1

作者：@Hawthorne359  
本文只列**跑本应用**需要的东西。OpenClash / Tailscale / 无线驱动等是可选功能，缺了页面仍能开，只是对应支路不画或信息变少。

请优先用仓库里的 [`scripts/one-click-install.sh`](scripts/one-click-install.sh)：它会检测 `opkg` 或 `apk`，先装齐依赖再装应用，并做自检。

---

## 1. 硬依赖（缺了就会挂）

| 包名 | 作用 | 谁在用 |
|------|------|--------|
| `luci-base` | LuCI 框架、菜单、前端加载 | 页面本身 |
| `python3-light` | 精简 Python3（含本脚本用到的标准库） | `h69k-overview-pipe-rate`；status 内嵌 Python |
| `python3-base` | `/usr/bin/python3` 解释器（一般被 light 拉上） | shebang `#!/usr/bin/python3` |
| `rpcd` | ubus 上的 RPC 守护 | LuCI 调后端 |
| `rpcd-mod-file` | `file.exec`，前端才能执行 libexec | ACL `luci-app-h69k-overview-pipe` |
| `ubus` | 总线与 `ubus` 命令 | `network.interface dump`、hostapd、luci-rpc… |
| `uci` | 读配置 | 刷新率、`openclash`/`adblock` 只读探测 |
| `uhttpd` | 出 LuCI Web（常见默认） | 浏览器打开页面 |
| `cgi-io` | LuCI 上传/CGI（`luci-base` 依赖） | 随 luci-base |

**Python 标准库（须随 python3-light/base 可用，不要删精简到残缺）：**  
`json` · `os` · `sys` · `time` · `subprocess` · `fcntl`

**系统命令（多数固件 busybox 已带）：**  
`pidof` · `ip` · `brctl`（无线客户端旁路的有线 MAC 表）

包控制文件 `Depends:` 已声明：  
`luci-base, python3-light, python3-base, rpcd, rpcd-mod-file, ubus, uci`  
（`uhttpd`/`cgi-io` 通常由 `luci-base` 或 LuCI 元包装上；一键脚本仍会显式装。）

---

## 2. 强烈建议（一键脚本会尽量装）

| 包名 | 作用 | 缺了会怎样 |
|------|------|------------|
| `curl` | 读本机 OpenClash controller HTTP API | OC 模式/节点名可能为空，其它仍工作 |
| `ca-bundle` / `ca-certificates` | TLS 根证书 | 本应用只打 `127.0.0.1`，一般无感；装上避免别的 HTTPS 工具抱怨 |
| `luci-compat` | 兼容辅助 | 个别老主题/旧 API 更稳 |
| `jsonfilter` | 常见 OpenWrt JSON 工具 | 本应用不强制，装上无害 |
| `luci` / `luci-light` / `luci-ssl` | LuCI 元包（有 Web 界面） | 只有 `luci-base` 时可能没有完整登录页 |

| 二进制 | 若缺失可试装的包 |
|--------|------------------|
| `ip` | `ip-full`（有的镜像用 busybox `ip` 即可） |
| `brctl` | `bridge`（有的镜像 busybox 已含 `brctl`） |

---

## 3. 可选功能（默认不装，装了才多画）

| 组件 | 页面效果 | 说明 |
|------|----------|------|
| OpenClash（`/etc/config/openclash` 等） | 黄色「经 OpenClash」支路 + 出网处理信息 | 没装/没开则只画直出 |
| `curl` + OC 已运行 | 更完整的模式/策略组/节点名 | 见上 |
| Tailscale（`tailscaled` + `tailscale0`） | TS 虚拟通道 | 没有就不画 |
| hostapd / wpad（AP 接口 ubus） | Wi‑Fi 关联客户端与速率 | 没有则无线客户端信息变少 |
| `h69k-uplink` 守护 | 最完整的上联候选 | **非必须**；没有则 netifd 回退 |

---

## 4. 一键命令（复制即用）

把 Release 里的包和脚本拷到路由器 `/tmp` 后：

```sh
# 推荐：依赖 + 应用一次做完（opkg 用 .ipk；apk 固件建议用 _files.tgz）
sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.1_all.ipk
# 或
sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.1_files.tgz
```

只要补依赖、暂不装应用：

```sh
sh /tmp/one-click-install.sh --deps-only
```

### 仅用包管理器（等价手写）

**opkg：**

```sh
opkg update
opkg install luci-base luci-compat python3-light python3-base \
  rpcd rpcd-mod-file ubus uci uhttpd cgi-io \
  curl ca-bundle ca-certificates jsonfilter
# 若还没有完整 LuCI 界面，三选一：
opkg install luci-ssl || opkg install luci || opkg install luci-light
# 若缺命令再补：
command -v ip >/dev/null || opkg install ip-full
command -v brctl >/dev/null || opkg install bridge
opkg install /tmp/luci-app-h69k-overview-pipe_1.1.1_all.ipk
```

**apk（ImmortalWrt 新快照）：**

```sh
apk update
apk add luci-base luci-compat python3-light python3-base \
  rpcd rpcd-mod-file ubus uci uhttpd cgi-io \
  curl ca-bundle ca-certificates jsonfilter
apk add luci-ssl || apk add luci || apk add luci-light
command -v ip >/dev/null || apk add ip-full
command -v brctl >/dev/null || apk add bridge
# 经典 OpenWrt .ipk 不能直接 apk add；请用一键脚本 + _files.tgz
sh /tmp/one-click-install.sh /tmp/luci-app-h69k-overview-pipe_1.1.1_files.tgz
```

---

## 5. 装完自检

```sh
command -v python3 ubus uci ip
python3 -c 'import json,fcntl,subprocess,os,sys,time; print("pyok")'
test -x /usr/libexec/h69k-overview-pipe-status
/usr/libexec/h69k-overview-pipe-status status | head -c 200; echo
```

浏览器打开：**状态 → 管道拓扑**。  
一键脚本成功时会打印 `INSTALL_OK`。

---

## 6. 和「编译固件缺依赖」的区别

以前编 ImmortalWrt 中途缺的是**编译机**上的 `python3-dev` / `ffi.h` 之类。  
这里列的是**路由器运行时**包。一键脚本不会去装编译工具链，只装运行所需。
