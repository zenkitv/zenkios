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
sudo podman build -t localhost/zenkios:latest -f Containerfile .
mkdir -p output/bib-work
cat <<'EOF' > output/bib-config.toml
[customizations.installer.kickstart]
contents = ""
EOF
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0 2>/dev/null || true
sudo podman run --rm --privileged \
  --pull=newer \
  --security-opt label=disable \
  --security-opt apparmor=unconfined \
  -v "$(pwd)/output/bib-config.toml:/config.toml:ro" \
  -v "$(pwd)/output/bib-work:/output" \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  quay.io/centos-bootc/bootc-image-builder:latest \
  --type anaconda-iso \
  --rootfs btrfs \
  --local \
  --config /config.toml \
  localhost/zenkios:latest
ISO_SRC=$(find output/bib-work -type f -name '*.iso' | head -n 1)
test -n "$ISO_SRC"
sudo mv "$ISO_SRC" "output/zenkios-2026.3-x86_64.iso"
sudo chown "$(id -u):$(id -g)" "output/zenkios-2026.3-x86_64.iso"
sudo rm -rf output/bib-work output/bib-config.toml
echo ">>> Hoan tat! File ISO nam trong thu muc ./output/"
