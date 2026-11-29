#!/usr/bin/env bash
set -euo pipefail
# ZenkiOS Hardware & Kernel Tuning (TOSS v5) — Intel Core i7-10850H (6C/12T, Comet Lake-H) + NVIDIA Quadro T1000 (4 GB VRAM, Turing)

mkdir -p "/usr/libexec/zenki" "/usr/bin" /etc/systemd/zram-generator.conf.d /etc/systemd/user/plasma-kwin_wayland.service.d

# 1. ZRAM zstd compressed swap (16 GB virtual swap in RAM)
cat <<'EOF' > /etc/systemd/zram-generator.conf.d/zenki-zram.conf
[zram0]
zram-size = ram * 0.5
compression-algorithm = zstd
swap-priority = 100
EOF

# 2. Static Immutable Drop-in for KWin Wayland + Kernel Modeset Parameters
cat <<'EOF' > /etc/systemd/user/plasma-kwin_wayland.service.d/10-zenki-gpu.conf
[Service]
EnvironmentFile=-/run/zenki/gpu.env
EOF

cat <<'EOF' > "/usr/libexec/zenki/zenki-gpu-detect.sh"
#!/usr/bin/env bash
set -euo pipefail

command -v udevadm >/dev/null 2>&1 && udevadm settle --timeout=5 || true

HAS_INTEL=0
HAS_NVIDIA=0
INTEL_PATH=""

for dev in /sys/class/drm/card[0-9]*/device/vendor; do
  [ -r "$dev" ] || continue
  vendor=$(cat "$dev")
  card_dir=$(dirname "$(dirname "$dev")")
  card_node="/dev/dri/$(basename "$card_dir")"

  if [ "$vendor" = "0x8086" ]; then
    HAS_INTEL=1
    if [ -d /dev/dri/by-path ]; then
      for link in /dev/dri/by-path/pci-*-card; do
        [ -L "$link" ] || continue
        if [ "$(readlink -f "$link")" = "$card_node" ]; then
          INTEL_PATH="$link"
          break
        fi
      done
    fi
    INTEL_PATH="${INTEL_PATH:-$card_node}"
  elif [ "$vendor" = "0x10de" ]; then
    HAS_NVIDIA=1
  fi
done

mkdir -p /run/zenki

if [ "$HAS_INTEL" -eq 1 ] && [ "$HAS_NVIDIA" -eq 1 ] && [ -n "$INTEL_PATH" ]; then
  ESCAPED_INTEL=$(printf '%s' "$INTEL_PATH" | sed 's/:/\\:/g')
  cat <<CONF > /run/zenki/gpu.env
MODE=DUAL_GPU_ISOLATED
KWIN_DRM_DEVICES=$ESCAPED_INTEL
__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json
CONF
else
  cat <<CONF > /run/zenki/gpu.env
MODE=SINGLE_OR_VM_FALLBACK
CONF
fi
EOF
chmod +x "/usr/libexec/zenki/zenki-gpu-detect.sh"

cat <<EOF > /etc/systemd/system/zenki-gpu-detect.service
[Unit]
Description=ZenkiOS Dynamic Dual-GPU Isolation Detector (Immutable /run/zenki/gpu.env)
After=systemd-udevd.service systemd-udev-settle.service
Before=display-manager.service systemd-user-sessions.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/libexec/zenki/zenki-gpu-detect.sh

[Install]
WantedBy=multi-user.target
EOF
systemctl enable zenki-gpu-detect.service || true

# 3. Mandatory NVIDIA DRM Modeset + RTD3 Dynamic Power Management + Thermald + EarlyOOM
mkdir -p /etc/modprobe.d /usr/lib/bootc/kargs.d
cat <<'EOF' > /usr/lib/bootc/kargs.d/10-zenki-nvidia.toml
kargs = ["nvidia-drm.modeset=1", "nvidia-drm.fbdev=1"]
EOF

cat <<'EOF' > /etc/modprobe.d/nvidia-rtd3.conf
options nvidia-drm modeset=1 fbdev=1
options nvidia "NVreg_DynamicPowerManagement=0x02"
EOF
systemctl enable thermald.service || true
systemctl enable earlyoom.service || true

# 4. Kernel Scheduler (scx_lavd) with automatic EEVDF safety fallback
mkdir -p /etc/sysctl.d
cat <<'EOF' > /etc/systemd/system/zenki-scx.service
[Unit]
Description=sched_ext LAVD Interactive Latency Scheduler (Safe Fallback to EEVDF)
After=multi-user.target
ConditionPathExists=/sys/kernel/sched_ext
ConditionPathExists=/usr/bin/scx_lavd

[Service]
Type=simple
ExecStart=/usr/bin/scx_lavd --autopilot
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
systemctl enable zenki-scx.service || true

# 5. Low-latency sysctl profile
cat <<'EOF' > /etc/sysctl.d/99-zenki-workstation.conf
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.dirty_bytes = 268435456
vm.dirty_background_bytes = 67108864
kernel.nmi_watchdog = 0
EOF

# 6. Ergonomic PRIME Offload Wrapper (/usr/bin/zenki-gpu-run) & Kernel/Workspace Health Check (/usr/bin/zenki-doctor)
cat <<'EOF' > "/usr/bin/zenki-gpu-run"
#!/usr/bin/env bash
set -euo pipefail
if [ "$#" -eq 0 ]; then
  echo "Usage: zenki-gpu-run <command> [args...]"
  echo "Runs an application explicitly on the NVIDIA Quadro T1000 while keeping KDE on Intel UHD."
  exit 1
fi
exec env \
  __NV_PRIME_RENDER_OFFLOAD=1 \
  __GLX_VENDOR_LIBRARY_NAME=nvidia \
  __VK_LAYER_NV_optimus=NVIDIA_only \
  "$@"
EOF
chmod +x "/usr/bin/zenki-gpu-run"

cat <<'EOF' > "/usr/bin/zenki-doctor"
#!/usr/bin/env bash
set -euo pipefail
echo "=== ZenkiOS Workstation Health Check ==="
echo "Kernel:    $(uname -r)"
if [ -f /sys/kernel/sched_ext/state ]; then
  echo "sched_ext: $(cat /sys/kernel/sched_ext/state) ($(cat /sys/kernel/sched_ext/root/ops 2>/dev/null || echo 'unknown'))"
elif [ -r /proc/sys/kernel/sched_bore ]; then
  echo "Scheduler: BORE active (sched_bore=$(cat /proc/sys/kernel/sched_bore))"
else
  echo "Scheduler: standard EEVDF"
fi
if [ -f /run/zenki/gpu.env ]; then
  echo "GPU Split: $(tr '\n' ' ' < /run/zenki/gpu.env)"
else
  echo "GPU Split: /run/zenki/gpu.env missing"
fi
for card in /sys/bus/pci/devices/*/vendor; do
  [ -r "$card" ] || continue
  if [ "$(cat "$card")" = "0x10de" ]; then
    dev_dir=$(dirname "$card")
    echo "NVIDIA PM: $(cat "$dev_dir/power/runtime_status" 2>/dev/null || echo 'unknown') (RTD3)"
  fi
done
echo "ZRAM:      $(zramctl --noheadings --output NAME,DISKSIZE,DATA,COMPR 2>/dev/null | head -n 1 || echo 'disabled')"
echo "ydotool:   $([ -S "${YDOTOOL_SOCKET:-/run/ydotool/socket}" ] && echo 'ready' || echo 'offline')"
echo "IME:       XMODIFIERS=${XMODIFIERS:-unset} QT_IM_MODULE=${QT_IM_MODULE:-unset}"
if [ -f "$HOME/.config/zenki-ai.env" ]; then
  echo "AI Key:    configured (~/.config/zenki-ai.env, mode $(stat -c '%a' "$HOME/.config/zenki-ai.env" 2>/dev/null || echo '?'))"
else
  echo "AI Key:    not set (run zenki-oobe-gui or create ~/.config/zenki-ai.env)"
fi
EOF
chmod +x "/usr/bin/zenki-doctor"
