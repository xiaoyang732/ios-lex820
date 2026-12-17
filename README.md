# ios-lex820

[English](#english) | [中文说明](#中文说明)

---

## English

**Apple's iOS 16.7.16 (`20H392`) running on a LeEco Le Max 2 (`LEX820` / `le_x2`, Snapdragon 820 / MSM8996), with Adreno 530 GPU acceleration, WLED4 backlight brightness control, stable WPA2 Wi-Fi + DHCP, touchscreen, and bottom capacitive navigation keys.**

This repository is a device port based on **[joranv1/ios-sailfish](https://github.com/joranv1/ios-sailfish)** (which ported `xnu-8796` and the iPhone 8 `D20AP` / `iPhone10,1` userland to Google Pixel 1), itself a fork of **[dipa-studio/ios-sweet](https://github.com/dipa-studio/ios-sweet)**. Upstream git history and patches `0001`–`0183` are preserved intact; the Le Max 2 (`LEX820`) hardware port and Xcode 16 / cloud build support live in `xnu/patches/0184`–`0196` and `.github/workflows/`.

> **Experimental research project — NOT a daily-driver OS.**
> - Installing the iOS root filesystem into `userdata` **erases Android user data**. Bootloaders, `boot`, `aboot`, `modem`, `persist`, and `recovery` are never flashed (`fastboot boot` only).
> - Security features (`AMFI`, `Sandbox`, `SEP`, Data Protection) are disabled or stubbed. **Do not enter personal accounts or sensitive data.**
> - **No Apple iOS IPSW/root files and no Qualcomm/LeEco proprietary firmware blobs are distributed in this repository.** You must extract firmware from your own phone and build/supply the iOS root from Apple's IPSW.

### Status & What Works

| Area | State on LeEco Le Max 2 (`LEX820`) |
| --- | --- |
| Boot | Unlocked stock bootloader → `fastboot boot` (non-destructive, ~20 s to Lock Screen) |
| CPU | All 4 Kryo cores via PSCI, 16K pages, GICv3, timers. Recommended cooler config: `1228 / 1824 MHz` via `sweetboost=1824` + `sweetperf=0` (keeps boot clock/DDR init while stopping 10 s periodic sampling; `sweetturbo=1` still available) |
| Memory | 2 GB upper DDR bank, LPDDR4 clocked to `1804 MHz` through RPM (`sweetddr=1804`) |
| Storage | Custom UFS host driver; journaled HFS+ iPhone 8 iOS 16.7.16 root on `userdata`, read/write |
| iOS Userland | Unmodified iPhone 8 (`iPhone10,1` / `D20AP`) 16.7.16 userland, SpringBoard, Settings, stock Apple apps, PNG-converted wallpapers |
| GPU | Adreno 530 @ `400 MHz` recommended (`sweetgpu=8 sweetgpuclk=400`, cooler sustained use; `600 MHz` optional) + Mesa freedreno `sweetgl.dylib` EAGL shim, TrustZone XPU `R_SECVID_TRUST_CNTL` reset quirk bypassed |
| Display / Backlight | Sharp 2K (`1440×2560`) dual-DSI `dsi_video_mode` panel, flicker-free GPU double-buffered `CTL0_FLUSH` flips scaling the `750×1334` iPhone 8 framebuffer, plus **PMI8994 WLED4 LCD backlight brightness control** (`0191`–`0192`) |
| Touch | Atmel maXTouch T100 at I²C `0x4a` (BLSP2 QUP6, GPIO 125 interrupt, PM8994 L14 1.8 V / L22 3.3 V); `sweettouchhz=120` recommended for smoother drag responsiveness |
| Capacitive Keys | Bottom 3 capacitive buttons via Atmel `T15`: **Center** = iOS Home, **Left** = double-Home (App Switcher), **Right** = left-edge swipe-right gesture (iOS Back) |
| Side Buttons | Power, Volume Up, Volume Down restored to real Volume Down (`sweetvoldnhome=1` restores old Volume Down = Home fallback) |
| Battery | PMI8994 fuel gauge readout and charging |
| Wi-Fi | QCA6174 over PCIe with `LEX820` `PM8994 L18` (`2.7 V`) rail, default BDF `0x05`, pre-link EAPOL M4 `NO_ENCRYPT`, `LQM=100`, and `en0`-only Skywalk compat nexus disabled in `bsd/net/dlil.c`: stable WPA2-PSK (CCMP) join, DHCP IPv4, Settings checkmark, Safari browsing |

### What Does Not Work (Yet)

- **Display sleep / full panel power-off** (backlight brightness control now works via PMI8994 WLED4, while full panel sleep/wake sequencing is still stubbed).
- **No Bluetooth, cellular/modem, audio, camera, sensors, GPS, Touch ID, or SEP.**
- **Wi-Fi supports WPA2-PSK (CCMP) only** (no WPA3, Enterprise 802.1X, or open/captive portals yet).
- **No Metal and no hardware video / HEIC decoding** (CoreAnimation runs its OpenGL ES renderer on Mesa freedreno; wallpapers use PNG layers).
- **No thermal throttling** (prefer `sweetboost=1824 sweetgpuclk=400 sweetperf=0` over `sweetturbo=1` + `sweetgpuclk=600` for sustained use).
- **Security is disabled** (permissive AMFI/Sandbox, stub AppleKeyStore).

### LEX820-Specific Kernel Patches (`0184`–`0196`)

- `xnu/patches/0184-lex820-bringup.patch`: Initial LeEco Le Max 2 (`LEX820`) board bringup on top of `ios-sailfish`.
- `xnu/patches/0185-xcode16-iorpc-kernelcontent.patch`: Compatibility fixes for building `xnu-8796` with Xcode 16.
- `xnu/patches/0186-lex820-touch-keys.patch`: Initial Atmel maXTouch T100 driver (`0x4a` on BLSP2 QUP6) and PM8994 side keys.
- `xnu/patches/0187-lex820-touch-display-gpu.patch`: Fixed mXT `0x4a` I²C clock/reset/rails, CPU framebuffer flip tearing wait, and configurable `sweetgpudelay`.
- `xnu/patches/0188-lex820-videomode-gpu-bisect.patch`: Fixed 2K video-mode blue screen flicker (`fbcon_video_mode`, `CTL0_FLUSH` only without `CTL0_START`) and isolated the Adreno 530 TrustZone XPU `R_SECVID_TRUST_CNTL` reset.
- `xnu/patches/0189-lex820-wlan-tx-diag.patch`: Defaulted `g_notrustrd = 1` for `LEX820` Adreno 530 and added QCA6174 management TX/RX + `sailfishbdf=` diagnostics.
- `xnu/patches/0190-lex820-wlan-l18-capkeys.patch`: Enabled `PM8994 L18` (`wlan-ant-switch-supply`, 2.7 V) fixing QCA6174 TX ACKs (`mgmt txc`), ported the 3 bottom capacitive buttons via Atmel `T15`, and restored physical Volume Down.
- `xnu/patches/0191-lex820-wled-backlight-wlan.patch`: Added PMI8994 WLED4 LCD backlight brightness control and WLAN `L18` 2.85 V status verification.
- `xnu/patches/0192-lex820-wlan-bdf05-eapol-wled.patch`: Defaulted `LEX820` BDF `0x05`, updated EAPOL 4/4 flags, and cleaned up WLED4 logging.
- `xnu/patches/0193-lex820-wlan-chan-m4-fix.patch`: Fixed scan IE channel bleed, stale `auth_fail`, per-slot M4 tracking, and M3 retries.
- `xnu/patches/0194-lex820-wlan-current-net-diag.patch`: Fixed `APPLE80211_IOC_CURRENT_NETWORK` & connected scans, and added `en0` TX/RX diagnostics.
- `xnu/patches/0195-lex820-wlan-link-dlil-m4.patch`: Fixed pre-link EAPOL M4 `NO_ENCRYPT` (curing AP `disassoc reason 2` drops), added explicit `ifnet_set_link_quality` (`LQM=100`), `A80211_RATE` / `A80211_COUNTRY_CODE`, short-drop reconnect backoff, and `IONetworkInterface` boundary tracing.
- `xnu/patches/0196-lex820-wlan-skywalk-perf-clean.patch`: Disabled Skywalk netif compat nexus specifically for legacy `en0` in `bsd/net/dlil.c` (`ifnet_needs_compat`, restoring DLIL RX stats & DHCP without global `if_attach_nx=0`), made `sweetperf=0` skip 10 s periodic polling while keeping clock/DDR init, gated `exec`/`sweetdeny`/WLAN diagnostic logs behind opt-in boot-args (`sweetexeclog=1`, `sailfishlog=1`), and added `sweetdenydelay` (default 2 s) backoff to curb `xpcproxy` respawn churn.

### Cloud Build & Boot Overview

- **Cloud Builds (no local Mac required)**:
  - `.github/workflows/xnu.yml`: Builds `kernel.development.sweet` with `darwin-xnu-build` on `macos-15-intel` whenever `xnu/patches/**` changes.
  - `.github/workflows/sweetgl.yml`: Builds Mesa freedreno `sweetgl.dylib` for arm64 iOS.
- **Required Proprietary Blobs (extracted from your own device, kept outside git)**:
  - GPU: `pm4.bin`, `pfp.bin` (trimmed 4-byte header from `a530_pm4.fw` / `a530_pfp.fw`), `a530_zap.mdt`, `a530_zap.b02`.
  - Wi-Fi: `otp30.bin`, `qwlan30.bin`, `bdwlan30.bin` (plus optional `bdwlan30.bXX`).
- **Payload Packing & Boot**: Pack kernel + generated `lex820.adt` + blobs + cmdline via `tools/mkpayload.py`, prepend `shim/Image-wdt0`, wrap with stock `boot.img` header/DTB, and boot temporarily with `fastboot boot`.
- **Recommended `boot-args` (`0196`, 546 / 608 bytes limit)**:

```text
debug=0xc serial=3 cpus=4 keepsyms=1 -noprogress sweetusb=0 rd=ufsroot0 unentitled_ios_sim_launch=1 ignition_level=1 wdt_test=no_user_checkin ufsrw=1 rootrw=1 launchd_unsecure_cache=1 wdt=-1 sweetfb_noconsole=1 sweetsample=- sweetnull=- cs_enforcement_disable=1 sweetprof=- sweetperf=0 sweetgpu=8 sweetgpudelay=0 sweetgpuclk=400 sweetddr=1804 sweetboost=1824 sweetdeny=Widget,AegirPoster,duetexpertd,suggestd,healthd,bluetoothd,wifip2pd sweetenv=backboardd:DYLD_INSERT_LIBRARIES=/usr/lib/sweetgl.dylib sweettouch=1 sweettouchhz=120 sailfishwlan=1
```

> Tip: In iOS **Settings → Accessibility**, turning on **Display & Text Size → Reduce Transparency** and **Motion → Reduce Motion** further improves UI responsiveness and thermals.

### Upstream & Credits

- **[joranv1/ios-sailfish](https://github.com/joranv1/ios-sailfish)** — Upstream Pixel 1 (`MSM8996`) iOS 16.7.16 + XNU + Adreno 530 + QCA6174 port that this repository is based on.
- **[dipa-studio/ios-sweet](https://github.com/dipa-studio/ios-sweet)** — Original Qualcomm XNU + iOS bringup that `ios-sailfish` builds upon.
- **[MakrSas/ios-topaz](https://github.com/MakrSas/ios-topaz)** — `IOAcceleratorES` and IOKit quiesce techniques.
- **[Mesa / freedreno](https://mesa3d.org/)** — Open-source Adreno 530 OpenGL ES driver powering `sweetgl.dylib`.
- **[Apple OSS XNU](https://github.com/apple-oss-distributions/xnu)** & **[blacktop/darwin-xnu-build](https://github.com/blacktop/darwin-xnu-build)** — Kernel source and cross-build tooling.
- **[HackiOS (`oosexgang/hackios-xnu-kernel`)](https://github.com/oosexgang/hackios-xnu-kernel)** — `Apple80211` iOS 16 ioctl structure reference used by upstream `sailfish_wlan`.

---

## 中文说明

**将苹果原版 iOS 16.7.16（`20H392`，iPhone 8 用户空间）运行在 乐视 Le Max 2（`LEX820` / `le_x2`，骁龙 820 / MSM8996）上，支持 Adreno 530 GPU 硬件加速、WLED4 背光亮度调节、稳定 WPA2 Wi-Fi 与 DHCP 上网、触控以及机身底部三大金刚键。**

本项目基于 Google Pixel 1 移植项目 **[joranv1/ios-sailfish](https://github.com/joranv1/ios-sailfish)**（其上游为 **[dipa-studio/ios-sweet](https://github.com/dipa-studio/ios-sweet)**）进行适配与扩展，完整保留了上游全部提交历史和 `0001`–`0183` 补丁，并在此基础上新增了乐 Max 2（`LEX820`）专属硬件补丁 `0184`–`0196` 与 GitHub Actions（`macos-15-intel`）无 Mac 云编译工作流。

> **实验性研究项目，不可作为主力日常系统使用。**
> - 将 iOS 根文件系统写入 `userdata` 分区会**清空原安卓用户数据**；不会刷写 `boot`、`aboot`、`modem`、`persist` 或 `recovery`（全程仅通过 `fastboot boot` 临时引导）。
> - 安全机制（`AMFI`、`Sandbox`、`SEP`、数据保护）已关闭或占位，**切勿登录个人重要账号或存放敏感数据**。
> - **本公开仓库不包含任何苹果 iOS 镜像（IPSW / rootfs）及高通/乐视闭源固件**，需由用户自行从官方包及设备原厂分区提取。

### 当前功能支持情况

| 模块 | 乐视 Le Max 2 (`LEX820`) 当前状态 |
| --- | --- |
| 启动引导 | 原厂解锁 Bootloader → `fastboot boot` 临时引导，无损原引导分区，约 20 秒进锁屏 |
| CPU | 4 核 Kryo 全开（16K 页表、GICv3、定时器）；推荐降温配置 `sweetboost=1824`（大核 `1824 MHz`、小核维持 `1228 MHz`）+ `sweetperf=0`（保留开机定频并关闭 10 秒周期采样；也可开 `sweetturbo=1` 到 `1593/2150 MHz`） |
| 内存 | 2 GB 上半区内存，LPDDR4 通过 RPM 拉频至 `1804 MHz`（`sweetddr=1804`） |
| 存储 | 自研 UFS 驱动，读写位于 `userdata` 分区的 HFS+ 日志型 iOS 16.7.16 根文件系统 |
| iOS 用户态 | 原版 iPhone 8（`iPhone10,1` / `D20AP`）16.7.16 系统、桌面、设置与系统自带 App（壁纸 HEIC 已转 PNG） |
| GPU 加速 | Adreno 530 推荐日用 `sweetgpu=8 sweetgpuclk=400` 控温（也可选 `600 MHz`）+ Mesa freedreno `sweetgl.dylib`；已绕过乐视 `secureboot` 下 TrustZone XPU 读取复位问题 |
| 屏幕显示与背光 | 夏普 2K（`1440×2560`）双 DSI `dsi_video_mode` 面板；已彻底修复蓝色闪屏（`CTL0_FLUSH` 双缓冲翻转），支持 **PMI8994 WLED4 LCD 背光亮度调节**（`0191`–`0192`） |
| 触摸屏 | Atmel maXTouch T100（I²C `0x4a`，BLSP2 QUP6，GPIO 125 中断驱动，PM8994 L14/L22 供电）；推荐 `sweettouchhz=120` 提升跟手性 |
| 底部三大金刚键 | 复用 Atmel `T15` 按键阵列：**中键** = iOS Home 键，**左多任务键** = 自动快速双击 Home 打开后台切换，**右返回键** = 模拟屏左边缘右滑返回手势 |
| 物理侧键 | 电源键、音量加、音量减（已恢复为真正的降低音量，如需旧映射可加 `sweetvoldnhome=1`） |
| 电池与充电 | PMI8994 真实电量读取与充电 |
| Wi-Fi | QCA6174 PCIe 驱动 + `PM8994 L18`（2.7 V）天线开关供电 + 默认 BDF `0x05` + EAPOL M4 `NO_ENCRYPT` + `LQM=100` + `bsd/net/dlil.c` 仅对 `en0` 关闭 Skywalk 兼容层：稳定连接 WPA2-PSK (CCMP)、DHCP 获取 IPv4、设置显示对勾并可 Safari 上网 |

### 暂未支持的功能

- **熄屏与完整面板休眠唤醒**（PMI8994 WLED4 背光亮度调节已修复可用，面板电源状态切换仍待后续完善）。
- **无蓝牙、基带通话/移动网络、音频、相机、各类传感器、GPS、指纹识别及 SEP 安全协处理器。**
- **Wi-Fi 仅支持 WPA2-PSK (CCMP)**（不支持 WPA3、802.1X 企业认证或开放网络）。
- **不支持 Metal 与硬件视频 / HEIC 解码**（界面渲染使用 CoreAnimation 的 OpenGL ES 路径；建议在 iOS 设置 → 辅助功能中开启“降低透明度”与“减弱动态效果”）。
- **无温控限频机制**（建议日常使用 `sweetboost=1824 sweetgpuclk=400 sweetperf=0` 组合控制发热）。
- **系统安全隔离已关闭**。

### 乐 Max 2 专属内核补丁一览（`0184`–`0196`）

- `xnu/patches/0184-lex820-bringup.patch`：乐 Max 2（`LEX820`）基础适配。
- `xnu/patches/0185-xcode16-iorpc-kernelcontent.patch`：Xcode 16 编译 `xnu-8796` 兼容修复。
- `xnu/patches/0186-lex820-touch-keys.patch`：Atmel maXTouch T100 触摸驱动（`0x4a` / BLSP2 QUP6）及 PM8994 侧键适配。
- `xnu/patches/0187-lex820-touch-display-gpu.patch`：修复 mXT `0x4a` I²C 时序复位与供电、CPU 帧翻转防撕裂、支持 `sweetgpudelay` 参数。
- `xnu/patches/0188-lex820-videomode-gpu-bisect.patch`：彻底修复 2K `dsi_video_mode` 蓝屏闪烁问题，并定位 Adreno 530 的 TrustZone XPU 读取复位根因。
- `xnu/patches/0189-lex820-wlan-tx-diag.patch`：为 `LEX820` 默认开启 `g_notrustrd = 1` 解锁 GPU，并新增 QCA6174 管理帧收发及 `sailfishbdf=` 诊断能力。
- `xnu/patches/0190-lex820-wlan-l18-capkeys.patch`：补齐 QCA6174 射频天线开关 `PM8994 L18` 供电打通 Wi-Fi 连接；通过 Atmel `T15` 完整移植底部三大金刚键并恢复物理音量减功能。
- `xnu/patches/0191-lex820-wled-backlight-wlan.patch`：实现 PMI8994 WLED4 LCD 背光亮度调节，并补充 `L18` 2.85 V 供电状态检查。
- `xnu/patches/0192-lex820-wlan-bdf05-eapol-wled.patch`：默认启用 `LEX820` BDF `0x05`，修正 EAPOL 4/4 标志位并精简 WLED4 日志。
- `xnu/patches/0193-lex820-wlan-chan-m4-fix.patch`：修复扫描 IE 信道串扰、过期 `auth_fail` 状态、M4 发送槽位跟踪与 M3 重试。
- `xnu/patches/0194-lex820-wlan-current-net-diag.patch`：修复 `APPLE80211_IOC_CURRENT_NETWORK` 与已连接态扫描，并补充 `en0` 收发链路诊断。
- `xnu/patches/0195-lex820-wlan-link-dlil-m4.patch`：为密钥就绪前 EAPOL M4 增加 `NO_ENCRYPT` 标记（彻底消除 AP `disassoc reason 2` 断连风暴），显式设置 `LQM=100`、实现 `A80211_RATE` / `A80211_COUNTRY_CODE`、短断连退避重连及 `IONetworkInterface` 边界日志。
- `xnu/patches/0196-lex820-wlan-skywalk-perf-clean.patch`：在 `bsd/net/dlil.c`（`ifnet_needs_compat`）中仅对传统 `en0` Wi-Fi 接口关闭 Skywalk 兼容层（无需全局 `if_attach_nx=0` 即可恢复收包计数与 DHCP）；将 `sweetperf=0` 改为保留开机 CPU/DDR 定频后停止 10 秒周期采样；默认静默 `exec` 与 Wi-Fi 诊断打印（可通过 `sweetexeclog=1` / `sailfishlog=1` 按需打开）；为被 `sweetdeny` 拦截的进程增加 `sweetdenydelay`（默认 2 秒）退避以压制 `xpcproxy` 空转发热。

### 致谢与上游参考

本项目核心内核与用户态框架均来自并参考以下开源项目：
- **[joranv1/ios-sailfish](https://github.com/joranv1/ios-sailfish)**（Pixel 1 移植上游仓库）
- **[dipa-studio/ios-sweet](https://github.com/dipa-studio/ios-sweet)**（高通平台 XNU + iOS 原生启蒙移植）
- **[MakrSas/ios-topaz](https://github.com/MakrSas/ios-topaz)**
- **[Mesa / freedreno](https://mesa3d.org/)**
- **[Apple OSS XNU](https://github.com/apple-oss-distributions/xnu)** 与 **[blacktop/darwin-xnu-build](https://github.com/blacktop/darwin-xnu-build)**
- **[HackiOS (`oosexgang/hackios-xnu-kernel`)](https://github.com/oosexgang/hackios-xnu-kernel)**
