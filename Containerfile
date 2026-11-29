FROM ghcr.io/ublue-os/kinoite-nvidia:latest

LABEL org.opencontainers.image.title="ZenkiOS"
LABEL org.opencontainers.image.version="2026.3"
LABEL org.opencontainers.image.description="Primary Cloud-AI-Agent Linux Workstation for zenki"

COPY config/gpu-thermal-zenki.sh /tmp/gpu-thermal-zenki.sh
COPY config/win11-oobe-setup.sh /tmp/win11-oobe-setup.sh

# Install verified Fedora packages: Token-saving CLI + Wayland IME + Pure-Python MCP primitives
RUN dnf5 -y install dnf5-plugins && \
    (dnf5 -y copr enable bieszczaders/kernel-cachyos-addons || true) && \
    \
    dnf5 -y install \
      thermald earlyoom zram-generator curl unzip git \
      ripgrep fd-find jq yq bat \
      gh \
      fcitx5 fcitx5-unikey fcitx5-configtool \
      liberation-fonts google-noto-sans-fonts ntfs-3g \
      wl-clipboard ydotool at-spi2-core \
       \
      python3 python3-pip kdialog zenity && \
    (dnf5 -y install scx-scheds || true) && \
    \
    dnf5 clean all

# Bootc ISO metadata (single-RUN printf for Podman 4.9 / Buildah compatibility)
RUN mkdir -p /usr/lib/bootc-image-builder && printf '%s\n' \
      'label: "ZENKIOS_20263"' \
      'grub2:' \
      '  default: 0' \
      '  timeout: 5' \
      '  entries:' \
      '    - name: "Khoi dong ZenkiOS 2026.3 (Live / Cai dat May Chinh)"' \
      '      linux: "/images/pxeboot/vmlinuz"' \
      '      initrd: "/images/pxeboot/initrd.img"' \
      > /usr/lib/bootc-image-builder/iso.yaml

RUN mkdir -p /etc/zenki && printf '%s\n' \
      'org.chromium.Chromium' \
      'com.xnview.XnViewMP' \
      'org.darktable.Darktable' \
      > /etc/zenki/flatpaks.list

RUN chmod +x /tmp/gpu-thermal-zenki.sh /tmp/win11-oobe-setup.sh && \
    /tmp/gpu-thermal-zenki.sh && \
    /tmp/win11-oobe-setup.sh && \
    rm -f /tmp/gpu-thermal-zenki.sh /tmp/win11-oobe-setup.sh && \
    bootc container lint
