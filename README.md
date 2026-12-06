# ponwrt / airoha-pond CTC identity fix

针对 EPON 线路"拿到 LLID 后约 3 秒被 OLT DE-Register"的问题，给 `airoha-pond` 打补丁并交叉编译成 aarch64 musl 静态二进制。

来源与依据：

- 现象与根因分析：恩山帖 8499258（Nokia XG-040G-TF + PonWrt，CTC OAM 属性格式不符）
- 上游代码：[`pbs05/openwrt-pon-userspace`](https://github.com/pbs05/openwrt-pon-userspace) @ `a903fcc`（对应设备上的 `airoha-pond 0.3.0-r3`）

## 补丁内容

| 项目 | 原行为 | 补丁后 |
| --- | --- | --- |
| `0xC7/0x0001` | 只回 8 字节 SN | 回 54 字节身份块：`SN(8) MAC(6) 0000 HW(6) 000000 SW(13) 0000 AREA(14)` |
| `0xC7/0x0002` | 回固件版本字符串 | 回 `00 01` |
| `0xC7/0x0005` | 回 `0x87`（NO_RESOURCE，触发 OLT 3 秒后踢线） | 回 10 字节，可用 UCI `auth_info` 覆盖 |
| SN 读取 | 启动早于 `ndo_open` 时读到 `none`，回落 `OWRT…` | 回落到 pending 的 `serial_number` |

## 新增 UCI 选项（`config oam 'line0_oam'`）

```uci
option area_code '6838_oren_0001'          # 54 字节块最后 14 字节，按原机填
option auth_info '314c7e0d19c83f670037'    # 0xC7/0x0005 的 10 字节应答，按 OLT 填
```

## 构建

推送到 main 或手动 `workflow_dispatch`，Actions 产出 `airoha-pond-aarch64-musl` 工件。

## 部署（设备上）

```sh
# 备份
cp /usr/sbin/airoha-pond /root/airoha-pond.bak.$(date +%Y%m%d-%H%M)
/etc/init.d/airoha-pond stop
# 传入新二进制后
cp airoha-pond /usr/sbin/airoha-pond && chmod 755 /usr/sbin/airoha-pond
/etc/init.d/airoha-pond start
```

回滚：`cp /root/airoha-pond.bak.* /usr/sbin/airoha-pond && /etc/init.d/airoha-pond restart`

## 验证

```sh
cat /sys/kernel/debug/airoha-xpon-pon0/registration   # 期望 register_nacks 不再增长
pondctl status --line line0                            # 期望 authentication_status=accepted
pondctl events --line line0 --after 0 | tail           # 期望出现 c7/0005 的正常应答与 SET 下发
```
