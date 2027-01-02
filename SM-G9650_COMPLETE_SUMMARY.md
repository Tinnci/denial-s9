# Samsung Galaxy S9+ (`SM-G9650` / `star2qltechn`) Denial Mobile 完整硬件适配与工程总览

- **目标机型**：Samsung Galaxy S9+ 国行/港版（`SM-G9650` / `star2qltechn`，Snapdragon 845 `SDM845` + 6 GB RAM + 6.2" `S6E3HA8` WQHD+ AMOLED）
- **操作系统与内核**：Arch Linux ARM + Denial Mobile / `linux-sdm845` (`7.1.0-rc1-ztos-sdm845`)
- **最终发布版镜像**：`DenialBoot-S9-G9650-final-cam10.img`（`SHA-256: 402baf14f7a71e60cbf8f2931189f8ad401f2c7a0f788db7c1a3faece2548a58`）

---

## 一、全子系统硬件支持矩阵（全部真机验证通过）

| 子系统 | 芯片 / 总线 | 实现内容与默认配置 | 实测状态 |
| :--- | :--- | :--- | :--- |
| **SoC / 内存 / 调度** | Snapdragon 845 (`Kryo 385`) + 6 GB LPDDR4X | U-Boot 动态继承 ABL 内存 Bank 解锁全量 6 GB RAM；大核 `policy4` 默认开启 **`2.80 GHz` Turbo Boost**（`schedutil`） | 已验证 |
| **显示面板 & 调光 & 硬件 AOD** | Samsung `S6E3HA8` (`1440×2960@60Hz`) + `DPU1` | 虚拟 HDR EDID + HBM 户外高亮（修复 99% 亮度 4-bit Nibble 借位发红 Bug）+ `ACL` + **原生硬件 HLPM 息屏常显 AOD**（`aod_keep_on` GRAM 自主刷新 + `aod_alpm_level = 2` 10 nit HLPM + 整分无闪烁刷新 + 即时唤醒，接入 `deniald::ambient_display`）+ DSPP 10-bit 硬件 DC 调光 + `PP_DITHER` 10→8 bit 抖动 + `/dev/poc` 屏幕 IC 只读校准回读 | 已验证 |
| **OLED 光谱校准** | X-Rite ColorMunki + DenialWM 原生 ICC + `DPU1 GAMMA_LUT` | 1024 项 10-bit 硬件 `vcgt` 闭环校色（`s9plus-colormunki-d65.icc`），解决重度绿衰减品红偏：白点 `ΔE00` **`25.52 → 1.43`**（`6350 K`），50% 灰阶 `ΔE00 = 1.78 / γ = 2.202`；另完成 17 点 2D 空间老化测绘（真实物理色域 `100% sRGB / 98.5% DCI-P3`） | 已固化生效 |
| **触摸屏** | Samsung `S6SY761` (`i2c-11 @ 0x48`) | 状态机化驱动，支持双击/单击唤醒（`wake_gesture = 5`）、超灵敏/手套模式（`glove_mode`）与 `lpm_mode` | 已验证 |
| **NFC** | Samsung `S3FWRN5` (`i2c-10 @ 0x27`) | 完整 DTS 与 `s3fwrn5-i2c` 驱动，暴露 `/sys/class/nfc/nfc0` | 已验证 |
| **Wi-Fi & 蓝牙** | Broadcom `BCM4361B2` (`wlp1s0`) + `/dev/ttyHS1` | 5 GHz 80 MHz 稳定关联、PCIe ASPM 规则与 `btattach` 蓝牙服务 | 已验证 |
| **无线充电** | IDT `P9320` (`i2c-21 @ 0x3b`) | 全新 `idt-p9320-wireless` 内核驱动，暴露 `/sys/class/power_supply/wireless` | 已验证 |
| **相机电源 & 闪光灯** | `S2MPB02` (`19-0059`, 18 路 LDO + Torch) & `S2MPB03` (`20-0056`, 7 路 LDO) + `PCAL6524` (`18-0022`) | 完整电源树上电时序、`/sys/class/leds/white:torch`（0–15 级免 sudo 控制） | 已验证 |
| **后置主摄（1× 广角）** | Sony `IMX345` (`22-001a`, 12MP 3 层堆叠 `1Gb DRAM`) | 完整连续高帧率（`4032×3024@44.83fps` / `4032×2268@60.07fps` / `2016×1134@240.28fps`）+ 片上 `1Gb DRAM` 超慢动作（**`1280×720 @ 480 / 960 fps` 独立 `VC=1` 满帧 `188/188` 零告警**） | 已验证 |
| **后置 2× 长焦** | Samsung `S5K3M3` (`23-002d`, 12MP) | 7 档高帧率模式（`4032×3024@30fps` / `4032×2268@42.52fps` / `2016×1512@62.24fps` / `1920×1080@87.97fps` / `1008×756@118.33fps`） | 已验证 |
| **前置摄像头** | Sony `IMX320` (`23-0010`, 8MP) | 4 档高帧率模式（`3264×2448@30.01fps` / `2640×1980@37.95fps` / `1632×1224@59.94fps` / `800×600@120.30fps`），修复 `get_selection` 选区告警 | 已验证 |
| **三摄闭环自动对焦、2PD PDAF 与 2.5D 追踪** | 3× `AK7375/AK7374/AK7372` (`4-000c` / `7-000f` / `7-000c`) + `IMX345 VC=1` 2PD + 硬件陀螺仪 | 全三摄 12-bit (`0..4095`) 闭环 Hall VCM 行程标定 + 定制 `braun` 全套现代混合对焦与追踪：**① `IMX345` 硬件 Dual-Pixel 2PD PDAF + CDAF 混合对焦**（同步 `VC=1` `4032×756` RAW10、跨行同 Bayer 相关消除共享 FD `lag=0` 尖峰、动态读取 `f/1.5` `620` / `f/2.4` `345` DAC/pair 转换斜率，点击对焦 **`1207 ms → 376 ms`**、极限失焦恢复 **`1529 ms → 388–416 ms`** 提速 **3.7–3.9×**）；**② 纯 Rust 零依赖 `Staple + fDSST` 2.5D 尺度感知目标追踪**（32×32 FFT 5 通道 luma+HOG DCF + 8×8×8 RGB 颜色直方图 + 5 尺度金字塔并前馈物距方向至 AF）；**③ `org.steinerd.Sensors1` 硬件陀螺仪融合**（在线静止零偏估计、手抖门控、甩镜停稳瞬时重对焦与追踪前馈）；**④ Lorentzian `1/S(p)` 峰值拟合 + 多频带 `blur_ratio` 自适应步长 + 1D 恒速 `FocusKalman`**（S9+ 实机 **89/89** 单测通过） | 已验证 |
| **后置双摄光学防抖** | Samsung `Rumba S6 Dual-OIS` (`4-0024`) | 广角 + 长焦双镜组 OIS（`FW=36380050`），支持引用计数 **Auto-OIS**（主摄自动 `STILL`、长焦自动 `ZOOM`、双摄并发 `0x03`、停流自动断电）+ 与可变光圈归中互锁 | 已验证 |
| **后置可变光圈** | AKM `AK7372` (`4-004c`) | 物理 `f/1.5 ↔ f/2.4` 机械双光圈实时切换（含霍尔闭环反馈） | 已验证 |
| **相机软件栈 & 方向** | `braun` (Vulkan GPU ISP) + `libcamera 0.7.2` (Adreno 630 GPU SoftISP) + `PipeWire` / `WirePlumber` | 标准主线 Linux SDM845 竖屏 `rotation`（后置 `270` → 顺时针 `90°` `3024×4032`；前置 `90` → 顺时针 `270°`+镜像 `2448×3264`）；`braun` 识别 `1× main` + `2× telephoto`；PipeWire 三摄友好命名并隐藏冗余原始 `camss` 节点 | 已验证 |

---

## 二、主线 `qcom-camss` 三大底层 Bug 修复与画质根治记录

1. **CSIPHY D-PHY v1.2 高速率被拒（`camss-csiphy.c`）**：
   - 主线 `camss-csiphy.c` 要求 `link_freq / 4 * 1.05 < csiphy_timer_max (269.333 MHz)`，拒绝了 `>2.05 Gbps/lane` 的 D-PHY v1.2 速率，导致 `IMX345` `240 / 480 / 960 fps`（`1092 MHz/lane = 2.184 Gbps/lane`）全部返回 `-EINVAL`。
   - 对照高通 SDM845 下游 `cam_csiphy_soc.c` 修复：对 `_timer` 时钟钳位到硬件最高档 `269.333 MHz`，全线解锁 `2.184 Gbps/lane`。
2. **VFE170 `RDI1` 写通道静态硬件映射错配（`camss-vfe-17x.c`）**：
   - 主线 `vfe_reserve_wm()` 从 `0` 顺序分配总线写主设备（WM），导致单独开启 `VFE_LINE_RDI1`（`/dev/video1`, `VC=1`）时被错误分配到 `WM0` 而非硬件直连的 `WM1`，无法收帧。
   - 修复为将 `VFE_LINE_RDI0/1/2` 直接绑定 `WM0/1/2`，使 `IMX345` `VC=1` 可脱离 `VC=0` 独立抓满全部 **`188/188`** 帧 DRAM 超慢动作且内核零警告。
3. **双 VC 并发推流共享上游 Subdev `s_stream` 重复调用告警（`camss-video.c`，`cam10` 新增）**：
   - 主线 `camss-video.c` 在 `video_start_streaming` / `video_stop_streaming` 中对每个视频节点无引用计数地向上遍历调用 `v4l2_subdev_call(subdev, video, s_stream, 1/0)`。当 `IMX345` 同步开启 `/dev/video0`（`VC=0` 主图像）与 `/dev/video1`（`VC=1` 2PD PDAF）时，共享上游 `msm_csid0`、`msm_csiphy0`、`imx345` 触发 6 次 `v4l2-subdev.c:484 call_s_stream` `WARN_ON` 串口栈回溯（阻塞约 `950 ms`），且先关一路会提前停掉传感器。
   - 在 `camss-video.c` 中加入带互斥锁与失败回滚的 `camss_subdev_stream_get()` / `put()` 引用计数（仅在 `0→1` 启动、`1→0` 停止），实测 **`dmesg` 相机告警归零**，`IMX345` 双 VC 开启延迟从 **`1304 ms` 骤降至 `289–309 ms`**（**4.3× 加速**）。

4. **`IMX345` 高增益（`code > 944 / 12.8×`）2×2 像素网格与边角偏色根治**：
   - 实测 `IMX345` 片上高速列 ADC 在 `0x0204 > 944`（`>12.8×`）出现陡峭斜坡饱和，导致偶数行 `Gr/R` 黑电平跌穿 64、奇数行 `B/Gb` 抬升（`16×` 下中心 `Gr-Gb=-6.2 DN / B-R=+20.8 DN`，边角达 `-25.8 / +32.3 DN`），形成 2×2 网格与红蓝边角偏色。
   - 已将 `braun` `imx345.toml` 的 `max_gain` 限幅至 `12`（`code ≤ 938`，`12×` 以上交由 `braun` 32-bit 浮点数字增益接管），并将驱动 `IMX345_AGAIN_MAX` 收紧至 `938`；实测 2-px 网格幅值骤降 **60×**（`2583 → 41`），预览与成片网格彻底消失。

---

## 三、仓库目录结构与可复现构建流程

### 目录结构（`denial-s9/tools/`）
- `tools/kernel-patches/`：按顺序执行的 8 份内核源码补丁脚本 + 构建脚本：
  1. `01-patch-s6e3ha8-poc.py` — `S6E3HA8` 面板 `/dev/poc` 校准回读与安全只读保护
  2. `02-patch-s6e3ha8-hbm-elvss.py` — 虚拟 HDR EDID、HBM、99% 防红修复、硬件 HLPM AOD (`aod_keep_on` / `aod_alpm_level` GRAM 自主刷新)、DSPP 10-bit DC 调光、白平衡
  3. `03-patch-msm-hdr-pq-bridge.py` — `DPU1` HDR 元数据桥接与硬件 10→8 bit `PP_DITHER`
  4. `04-patch-s6sy761-stateful.py` — `S6SY761` 触控状态机、唤醒手势与手套模式
  5. `05-patch-s2mpb02-torch.py` — `S2MPB02` 闪光灯 + `S2MPB03` 7 路相机 PMIC + `PCAL6524` 扩展 IO
  6. `06-patch-p9320-wireless.py` — `IDT P9320` 无线充电驱动与 DTS
  7. `07-patch-s9p-cameras.py` — `IMX320` 前摄（4 档至 120fps）+ `S5K3M3` 2× 长焦（7 档至 118fps）+ DTS（`rotation = 90 / 270`）
  8. `08-patch-s9p-rear-dualcam.py` — `IMX345`（含 `240fps` 与 `480/960fps` DRAM SSM）+ `Rumba S6 Auto-OIS` + `AK7372` 双光圈 + 三摄 `AK7375` AF + `camss-csiphy.c` / `camss-vfe-17x.c` / `camss-video.c`（双 VC 共享 subdev 引用计数）修复（`rotation = 270`）
  - `build_cam10.sh` / `build_cam9.sh` / `build_cam8.sh` / `s9-builder.yaml` / `s9p_base.config`：容器化全量编译脚本与内核配置基准
- `tools/rootfs-overlay/`：S9+ 用户态工具与配置文件全量备份（直接覆盖到 `/` 即可复原）：
  - `usr/local/bin/s9cam-ctl`、`usr/local/bin/s9-slomo`
  - `usr/lib/modules/7.1.0-rc1-ztos-sdm845/denial/ambient-display.json`（由 `systemd-tmpfiles` 每次启动同步到 `/etc/denial/ambient-display.json`）
  - `etc/udev/rules.d/90-s9p-perms.rules`、`90-s9plus-camera-hw.rules`
  - `etc/braun/{imx345,s5k3m3,imx320}.toml` & `usr/lib/modules/7.1.0-rc1-ztos-sdm845/braun/*.toml`（三摄 `[focus]` 12-bit Hall VCM 行程标定 + `IMX345 [pdaf]` 双光圈 `f/1.5`/`f/2.4` 2PD DCC 标定）、`usr/share/braun/sensors/{imx345,s5k3m3,imx320}.toml`
  - `tools/braun-af-tracking.patch` & `tools/build-braun-s9.sh`：`braun` 硬件 2PD PDAF 混合对焦、陀螺仪融合、Lorentzian+Kalman 优化与 `Staple + fDSST` 2.5D 目标追踪全量补丁及一键交叉编译脚本
  - `usr/share/libcamera/ipa/simple/{imx345,s5k3m3,imx320}.yaml`
  - `etc/wireplumber/wireplumber.conf.d/60-s9plus-cameras.conf`
- `tools/oled-calibration/`：ColorMunki 实测 ICC 配置文件 `s9plus-colormunki-d65.icc`、裸 DRM 光谱测绘与 2D 空间烧屏定位工具及两份计量报告。

### 刷入与模块部署注意事项
1. 刷入新版 `Image.gz` 时必须同步部署配套签名的 `modules-cam10.tar.gz`：
   ```bash
   sudo tar -xzf modules-cam10.tar.gz -C /usr/lib/modules
   sudo chown -R root:root /usr/lib/modules/7.1.0-rc1-ztos-sdm845
   sudo depmod -a 7.1.0-rc1-ztos-sdm845
   ```
2. 刷入 boot 分区（`/dev/sda20`）前务必校验 SHA-256 回读一致再重启。

---

## 四、日常使用 CLI 与 Sysfs 速查

### 1. 相机与超慢动作
```bash
# 片上 1Gb DRAM 超慢动作 & 240fps 连续高帧率直出 MP4（免 sudo）
s9-slomo 960 --mp4 ~/slow960.mp4           # 1280x720 @ 960fps (独立 VC=1 满帧 188/188)
s9-slomo 480 --mp4 ~/slow480.mp4           # 1280x720 @ 480fps (独立 VC=1 满帧 188/188)
s9-slomo 240 --frames 240 --mp4 ~/s240.mp4 # 2016x1134 @ 240fps 连续高帧率

# 相机硬件统一控制（光圈 / 防抖 / 手电 / 三摄对焦 / 链路复位）
s9cam-ctl status
s9cam-ctl aperture 2.4                     # f/1.5 <-> f/2.4 可变光圈
s9cam-ctl ois auto                         # 自动防抖（也可手动 still|movie|zoom|center|off）
s9cam-ctl torch 8                          # 后置手电筒 (0..15 | on | off)
s9cam-ctl focus wide 1800                  # wide | tele | front (0..4095)
s9cam-ctl reset                            # 清理 media0 / 重置翻转位并恢复 WirePlumber
```

### 2. 显示面板 & 触控 Sysfs（`video` / `input` 组免 sudo）
- **OLED 面板** (`/sys/class/lcd/panel/`)：`aod_keep_on` (`Y`/`N`，由 `deniald` 自动切换硬件 GRAM 自主刷新 AOD)、`aod_alpm_level` (`0`=AOR自刷 / `1`=2nit ALPM / `2`=10nit HLPM 默认 / `3`=30nit HLPM / `4`=60nit HLPM)、`alpm_mode`、`hbm_mode` (0/1)、`acl_mode` (0/1)、`dc_dimming` (0=240Hz PWM 推荐 / 1=硬件 DC)、`dither_mode` (默认 1)、`white_balance` (默认 `1000 1000 1000`，由 DenialWM ICC `vcgt` 统一校色)、`poc_onoff` (0/1) 及 `/dev/poc` 只读回读。
- **触摸屏** (`/sys/bus/i2c/devices/11-0048/`)：`wake_gesture` (默认 `5` 双击/单击唤醒)、`glove_mode` (0/1 超灵敏手套模式)、`lpm_mode`。
- **无线充电** (`/sys/class/power_supply/wireless/`)：`online`、`status`、`voltage_now`、`current_now`、`temp`。
