# 数据管道 1V1.1.0 · 手工安装 / 回滚（不用 opkg 时）

作者 @Hawthorne359。**只读**：不影响转发；不拨号；不改 OC / nft。

## 安装
```sh
# 在路由器上，进入本目录的上级（release-1V1.1.0 或仓库根目录）：
opkg install ./luci-app-h69k-overview-pipe_1.1.0_all.ipk
# 或手工：
sh luci-preview-package/scripts/install-to-router.sh luci-preview-package/files
```
脚本清 LuCI 缓存并 reload `rpcd` / `uhttpd`；**不会** `network reload`。
菜单：**状态 → 管道拓扑**。

## 回滚
```sh
opkg remove luci-app-h69k-overview-pipe
# 或
sh luci-preview-package/scripts/rollback-on-router.sh
```

## 载荷
见 `PAYLOAD-MD5.txt` / `SHA256SUMS`。ASSET_REV=`20261208v36rel110`。
