#!/bin/bash
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
OUT=/Volumes/Archive/src/galaxy-s9plus/out
WORK=/Users/drie/s9-cam10

echo "=== 1. STAGE CLEAN WORK/SRC TO NVME & APPLY ALL 8 PATCHES (CAM10 DUAL-VC SUBDEV REFCOUNT + 960FPS DRAM + AUTO-OIS + TRIPLE AF) ==="
rm -rf "$WORK"
mkdir -p "$WORK/src" "$WORK/out" "$WORK/modroot" /Users/drie/s9-ccache
rsync -a /Volumes/Archive/src/galaxy-s9plus/work/src/ "$WORK/src/"

python3 "$OUT/patch-s6e3ha8-poc.py" "$WORK/src"
python3 "$OUT/patch-s6e3ha8-hbm-elvss.py" "$WORK/src"
python3 "$OUT/patch-msm-hdr-pq-bridge.py" "$WORK/src"
python3 "$OUT/patch-s6sy761-stateful.py" "$WORK/src"
python3 "$OUT/patch-s2mpb02-torch.py" "$WORK/src"
python3 "$OUT/patch-p9320-wireless.py" "$WORK/src"
python3 "$OUT/patch-s9p-cameras-cam6.py" "$WORK/src"
python3 "$OUT/patch-s9p-rear-dualcam-cam10.py" "$WORK/src"

cp "$OUT/s9p_base.config" "$WORK/out/.config"
cat >> "$WORK/out/.config" <<EOF
CONFIG_LEDS_S2MPB02_TORCH=y
CONFIG_REGULATOR_S2MPB03=y
CONFIG_CHARGER_IDT_P9320=y
CONFIG_VIDEO_IMX320=m
CONFIG_VIDEO_S5K3M3=m
CONFIG_VIDEO_IMX345=m
CONFIG_VIDEO_AK7375=m
CONFIG_VIDEO_RUMBA_S6_OIS=y
CONFIG_VIDEO_AK7372_APERTURE=m
EOF

echo "=== 2. START APPLE CONTAINER (10 CPU, 8G RAM, WARM CCACHE, ZERO PROXY) ==="
container system start 2>/dev/null || true
container rm -f s9-cam10 2>/dev/null || true
container run -d --name s9-cam10 --cpus 10 --memory 8G \
  -v "$WORK:/work" \
  -v /Users/drie/s9-ccache:/ccache \
  ubuntu:24.04 sleep infinity

container exec s9-cam10 bash -c '
set -euo pipefail
sed -i "s|http://ports.ubuntu.com/ubuntu-ports|http://mirrors.bfsu.edu.cn/ubuntu-ports|g" /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  ca-certificates clang lld llvm ccache make bc flex bison libssl-dev libelf-dev \
  python3 device-tree-compiler kmod cpio zstd xz-utils pahole >/dev/null

export CCACHE_DIR=/ccache
export CCACHE_BASEDIR=/work
export CCACHE_MAXSIZE=2G
export CCACHE_SLOPPINESS=time_macros,include_file_mtime,include_file_ctime

M=(make -C /work/src O=/work/out ARCH=arm64 LLVM=1 CC="ccache clang" HOSTCC="ccache clang" KBUILD_BUILD_USER=ztos KBUILD_BUILD_HOST=s9plus)
"${M[@]}" olddefconfig >/dev/null
date
"${M[@]}" -j 10 Image.gz qcom/sdm845-samsung-starqltechn.dtb modules
date
ccache -s | head -n 10 || true

rm -rf /work/modroot
mkdir -p /work/modroot
"${M[@]}" INSTALL_MOD_PATH=/work/modroot INSTALL_MOD_STRIP=1 modules_install >/dev/null
ls -lh /work/out/arch/arm64/boot/Image.gz /work/out/arch/arm64/boot/dts/qcom/sdm845-samsung-starqltechn.dtb
'

echo "=== 3. ARCHIVE OUTPUTS & CLEANUP ==="
mkdir -p "$WORK/modroot/lib/modules/7.1.0-rc1-ztos-sdm845/denial"
cat > "$WORK/modroot/lib/modules/7.1.0-rc1-ztos-sdm845/denial/ambient-display.json" <<'EOF'
{
  "output": "DSI-1",
  "switch": "/sys/class/lcd/panel/aod_keep_on",
  "brightness": 40,
  "settle_ms": 150
}
EOF
chmod 0644 "$WORK/modroot/lib/modules/7.1.0-rc1-ztos-sdm845/denial/ambient-display.json"
cp "$WORK/out/arch/arm64/boot/Image.gz" "$OUT/Image-cam10.gz"
cp "$WORK/out/arch/arm64/boot/dts/qcom/sdm845-samsung-starqltechn.dtb" "$OUT/sdm845-samsung-starqltechn-cam10.dtb"
cp "$WORK/out/certs/signing_key.pem" "$OUT/cam10-signing_key.pem" 2>/dev/null || true
tar -C "$WORK/modroot/lib/modules" -czf "$OUT/modules-cam10.tar.gz" 7.1.0-rc1-ztos-sdm845
ls -lh "$OUT/Image-cam10.gz" "$OUT/sdm845-samsung-starqltechn-cam10.dtb" "$OUT/modules-cam10.tar.gz"

container rm -f s9-cam10 2>/dev/null || true
container system stop 2>/dev/null || true
rm -rf "$WORK" /tmp/build_cam10.sh
echo "CAM10_BUILD_OK"
