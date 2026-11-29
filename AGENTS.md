# AGENTS.md — ZenkiOS 2026.3 Build Repository (TOSS v6)

This repository builds **ZenkiOS** (bootc-kinoite, x86_64-v3) for **0đ** on Public GitHub using GitHub Actions, Artifact Attestations, and Immutable Releases.

## Repository Map
- `ai-context/zenki.toss.yaml` — Authoritative TOSS v6 OS contract (validated against `ai-context/toss.schema.json`).
- `ai-context/OS-MAP.yaml` — Compact ~155-token machine map installed to `/etc/zenki/OS-MAP.yaml`.
- `config/gpu-thermal-zenki.sh` — Dual-GPU isolation (`/run/zenki/gpu.env`), ZRAM zstd, thermald, RTD3, scheduler tuning.
- `config/win11-oobe-setup.sh` — KDE Plasma 6 layouts (`modern-win11`), Windows shortcuts, Fcitx5, Pure-Python MCP, and Cloud AI env setup.
- `Containerfile` — OS image / ISO recipe.
- `.github/workflows/build-iso.yml` — Preflight lint (`bash -n`, `shellcheck`, `py_compile`), ISO build, Sigstore attestation, and GitHub Releases upload.

## Rules for AI Coding Agents
1. **Read First**: Inspect `ai-context/zenki.toss.yaml` before scanning or editing scripts.
2. **Diff-First**: Output concise `unified diff` patches; never rewrite unrelated files.
3. **Preserve Security & Immutability**:
   - Keep `rg --` separator in `zenki_desktop_mcp.py`, explicit command confirmation in `desktop_ui_action`, and the non-executing KV parser for `~/.config/zenki-ai.env`.
   - Keep **0 MB local AI models** (`ai_host.local_models: false`).
4. **Verify Locally Before Commit**:
   - `bash -n config/*.sh scripts/*.sh`
   - `shellcheck -S error config/*.sh scripts/*.sh`
   - `python3 -m json.tool ai-context/toss.schema.json >/dev/null`
