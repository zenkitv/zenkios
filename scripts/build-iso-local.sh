#!/usr/bin/env bash
set -euo pipefail
# Chay truc tiep tren Linux hoac Windows WSL2 (Ubuntu) de xuat file .iso cuc bo 0d (Unified Contract)

echo ">>> [Preflight] Kiem tra cu phap script va TOSS JSON Schema truoc khi build..."
for sh_file in config/*.sh scripts/*.sh archiso/airootfs/usr/local/bin/*.sh; do
  [ -f "$sh_file" ] || continue
  bash -n "$sh_file"
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -S error "$sh_file"
  fi
done
if [ -f "ai-context/toss.schema.json" ] && command -v python3 >/dev/null 2>&1; then
  python3 -m json.tool ai-context/toss.schema.json >/dev/null
fi

echo ">>> Kiem tra cong cu build..."
command -v podman >/dev/null || { echo "Vui long cai podman: sudo apt install podman"; exit 1; }
chmod +x config/*.sh
podman build -t localhost/zenkios:latest -f Containerfile .
mkdir -p output
sudo podman run --rm --privileged \
  -v "$(pwd)/output:/output" \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  ghcr.io/ublue-os/titanoboa:latest \
  --image-ref "containers-storage:localhost/zenkios:latest" \
  --iso-dest "/output/zenkios-2026.3-x86_64.iso"
echo ">>> Hoan tat! File ISO nam trong thu muc ./output/"
