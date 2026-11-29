# ZenkiOS 2026.3 — Hệ điều hành Chính Tối ưu Cloud AI Agent (TOSS v6)

Cấu hình tối ưu cho phần cứng: **zenki** (Intel Core i7-10850H (6C/12T, Comet Lake-H), 32 GB RAM, NVIDIA Quadro T1000 (4 GB VRAM, Turing)).

## Định hướng kiến trúc
1. **Hệ điều hành chính duy nhất (Btrfs zstd toàn ổ):** Không dual-boot, lõi bất biến chống hỏng driver, có `zenki-doctor` và `zenki-gpu-run`.
2. **100% Cloud AI Agent Host (0 model local):** `/etc/zenki/OS-MAP.yaml`, `AGENTS.md`, `/etc/profile.d/zenki-ai.sh`, `zenki-ctx`, và MCP Server Python thuần (cấp độ `workspace-ops`).
3. **Giao diện hiện đại & Logic Windows:** KDE Plasma 6 preset `modern-win11`, phím tắt `Win+E/D/V/C`, `Ctrl+Shift+Esc`, gõ tiếng Việt Fcitx5.
4. **App Windows (.exe) gọn nhẹ:** Ưu tiên Web PWA; chỉ khởi tạo sandbox Wine/Bottles khi bạn thật sự mở file `.exe` lần đầu qua `zenki-exe-run`.

## Quy trình 4 bước xuất .ISO & Xác thực 0đ (Public GitHub)
1. Tạo Repo GitHub **Public** (nên bật **Settings -> Releases -> Enable immutable releases** để khóa cứng tag & file ISO chống sửa đổi).
2. Tải toàn bộ file giải nén từ ZIP lên Repo (đã kèm sẵn `AGENTS.md` ở thư mục gốc).
3. Vào tab **Actions** -> **Run workflow** (workflow tự động ký **Sigstore Artifact Attestation** miễn phí).
4. Vào **Releases** -> Tải các mảnh `.iso.part.*`, `SHA256SUMS.txt`, `merge-iso.bat` -> Bấm đúp `merge-iso.bat` (hoặc chạy `gh attestation verify <file> --repo <owner/repo>`) rồi chép USB bằng Ventoy hoặc Rufus để cài mới toàn ổ đĩa.
