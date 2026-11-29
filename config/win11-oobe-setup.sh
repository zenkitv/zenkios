#!/usr/bin/env bash
set -euo pipefail
# ZenkiOS Primary OS: Modern Themeable KDE + Full Windows Operational Logic + Cloud AI Agent Host (TOSS v6)

SKEL_CONFIG="/etc/skel/.config"
mkdir -p "$SKEL_CONFIG" /etc/skel/.local/share/applications /etc/skel/Desktop /etc/zenki /etc/udev/rules.d "/usr/libexec/zenki" "/usr/bin"

# 1. Themeable Modern KDE Plasma 6 + Windows Operational Logic (Win+E, Win+D, Win+V, Ctrl+Shift+Esc, Double-Click)
cat <<'EOF' > "$SKEL_CONFIG/kglobalshortcutsrc"
[kwin]
Show Desktop=Meta+D,Meta+D,Show Desktop
Window Quick Tile Left=Meta+Left,Meta+Left,Quick Tile Window to the Left
Window Quick Tile Right=Meta+Right,Meta+Right,Quick Tile Window to the Right
Window Maximize=Meta+Up,Meta+Up,Maximize Window
Walk Through Windows=Alt+Tab,Alt+Tab,Walk Through Windows

[services][org.kde.dolphin.desktop]
_launch=Meta+E

[services][org.kde.plasma-systemmonitor.desktop]
_launch=Ctrl+Shift+Esc

[klipper]
ShowClipboardActions=Meta+V,Meta+V,Show Clipboard Popup
[services][zenki-ai-workspace.desktop]
_launch=Meta+C
EOF

cat <<'EOF' > "$SKEL_CONFIG/kwinrulesrc"
[1]
Description=Prevent KDE from stealing Alt+Drag or Ctrl+Alt+Z inside Web Apps/Wine
ignoreglobalshortcuts=true
ignoreglobalshortcutsrule=2
wmclass=photopea|photoshop|wine|bottles
wmclassmatch=3

[General]
count=1
EOF

cat <<'EOF' > "$SKEL_CONFIG/kdeglobals"
[KDE]
SingleClick=false
LookAndFeelPackage=org.kde.breezedark.desktop
ColorScheme=BreezeDark
EOF

cat <<'EOF' > "/usr/bin/zenki-theme-apply"
#!/usr/bin/env bash
set -euo pipefail
PRESET="${1:-modern-win11}"
mkdir -p "$HOME/.config"

apply_plasma_panel() {
  local js_script="$1"
  if command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js_script" >/dev/null 2>&1 || true
  fi
}

case "$PRESET" in
  modern-win11)
    kwriteconfig6 --file kdeglobals --group General --key ColorScheme "BreezeDark" || true
    kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true || true
    kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength 10 || true
    apply_plasma_panel '
      panels().forEach(function(p) { if (p.location === "bottom") p.remove(); });
      var panel = new Panel("org.kde.panel");
      panel.location = "bottom";
      panel.height = 48;
      panel.floating = true;
      panel.alignment = "center";
      panel.lengthMode = "fill";
      panel.addWidget("org.kde.plasma.panelspacer");
      panel.addWidget("org.kde.plasma.kickoff");
      panel.addWidget("org.kde.plasma.icontasks");
      panel.addWidget("org.kde.plasma.panelspacer");
      panel.addWidget("org.kde.plasma.systemtray");
      panel.addWidget("org.kde.plasma.digitalclock");
    '
    ;;
  classic-win10)
    kwriteconfig6 --file kdeglobals --group General --key ColorScheme "BreezeDark" || true
    kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled false || true
    apply_plasma_panel '
      panels().forEach(function(p) { if (p.location === "bottom") p.remove(); });
      var panel = new Panel("org.kde.panel");
      panel.location = "bottom";
      panel.height = 44;
      panel.floating = false;
      panel.alignment = "left";
      panel.lengthMode = "fill";
      panel.addWidget("org.kde.plasma.kickoff");
      panel.addWidget("org.kde.plasma.icontasks");
      panel.addWidget("org.kde.plasma.panelspacer");
      panel.addWidget("org.kde.plasma.systemtray");
      panel.addWidget("org.kde.plasma.digitalclock");
    '
    ;;
  minimal-glass)
    kwriteconfig6 --file kdeglobals --group General --key ColorScheme "BreezeDark" || true
    kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true || true
    kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength 14 || true
    apply_plasma_panel '
      panels().forEach(function(p) { if (p.location === "bottom") p.remove(); });
      var panel = new Panel("org.kde.panel");
      panel.location = "bottom";
      panel.height = 42;
      panel.floating = true;
      panel.alignment = "center";
      panel.lengthMode = "fit";
      panel.addWidget("org.kde.plasma.kickoff");
      panel.addWidget("org.kde.plasma.icontasks");
      panel.addWidget("org.kde.plasma.systemtray");
      panel.addWidget("org.kde.plasma.digitalclock");
    '
    ;;
  *)
    echo "Usage: zenki-theme-apply [modern-win11|classic-win10|minimal-glass]"
    exit 1
    ;;
esac

printf '%s\n' "$PRESET" > "$HOME/.config/.zenki-theme-preset"
echo "Applied ZenkiOS Plasma 6 taskbar layout & theme preset: $PRESET"
EOF
chmod +x "/usr/bin/zenki-theme-apply"

cat <<'EOF' > "/usr/bin/zenki-theme-init"
#!/usr/bin/env bash
set -euo pipefail
STAMP="$HOME/.config/.zenki-theme-applied"
[ -f "$STAMP" ] && exit 0
if command -v qdbus6 >/dev/null 2>&1; then
  for _ in $(seq 1 15); do
    if qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done
fi
/usr/bin/zenki-theme-apply "modern-win11" || true
touch "$STAMP"
EOF
chmod +x "/usr/bin/zenki-theme-init"

mkdir -p /etc/skel/.config/autostart
cat <<EOF > /etc/skel/.config/autostart/zenki-theme-init.desktop
[Desktop Entry]
Name=ZenkiOS Plasma Taskbar Layout Init
Exec=/usr/bin/zenki-theme-init
Type=Application
X-KDE-autostart-after=panel
EOF

# 2. Fcitx5 Vietnamese Input (Native Plasma 6 Wayland + Full GTK/QT/XWayland Support)
cat <<'EOF' > "$SKEL_CONFIG/kwinrc"
[Wayland]
InputMethod[$e]=/usr/share/applications/org.fcitx.Fcitx5.desktop
[Plugins]
blurEnabled=true
EOF

mkdir -p /etc/environment.d
cat <<'EOF' > /etc/environment.d/70-zenki-ime.conf
XMODIFIERS=@im=fcitx
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
EOF

# 3. External USB NTFS Support & Windows-Compatible Fonts (Primary Linux OS uses Btrfs zstd)
cat <<'EOF' > "$SKEL_CONFIG/kded_device_automounterrc"
[General]
AutomountEnabled=true
AutomountOnLogin=true
AutomountOnPlugin=true
EOF

mkdir -p /etc/udisks2
cat <<'EOF' > /etc/udisks2/mount_options.conf
[defaults]
ntfs_defaults=uid=$UID,gid=$GID,windows_names
EOF

# 4. Cloud-AI-Agent Host Environment (ZERO local AI models: OS-MAP + zenki-ctx + Pure-Python MCP)
cat <<'EOF' > /etc/zenki/OS-MAP.yaml
# /etc/zenki/OS-MAP.yaml — Read this FIRST instead of probing hardware (~155 tokens)
os: {name: ZenkiOS, ver: 2026.3, primary_os: true, base: bootc-kinoite, pkg: bootc+flatpak, immutable: true}
hw: {host: zenki, cpu: "Intel Core i7-10850H (6C/12T, Comet Lake-H) x86_64-v3", ram_gb: 32, nvme_gb: 477}
gpu: {igpu: "Intel UHD (KWin Wayland)", dgpu: "Quadro T1000 4GB (zenki-gpu-run)", isolated: true, env: /run/zenki/gpu.env}
paths: {bin: /usr/bin, libexec: /usr/libexec/zenki, projects: "~/Projects", creative: "~/Pictures"}
ai_policy: {local_models: false, vram_mb: 0, mcp_tier: workspace-ops, github_models_free: true, github_mcp: true, cli: "rg,fd,jq,yq,gh,wl-copy,zenki-ctx,zenki-doctor", mcp: /etc/zenki/mcp-servers.json}
ux_apps: {theme: modern-win11, win_keys: true, exe_strategy: lazy-exe-sandbox, lazy_exe: true, web_pwa: true}
rules: ["Prefer rg/fd/zenki-ctx over find/cat", "Use zenki-doctor instead of probing HW", "Never install local LLM weights", "Output unified diffs"]
EOF

cat <<'EOF' > /etc/zenki/AGENTS.md
# Global OS Rules for Cloud AI Agents (ZenkiOS · Primary OS)

1. **Zero-Probe Context**: Hardware & OS layout is pre-indexed in `/etc/zenki/OS-MAP.yaml`. Read that single file (~155 tokens) instead of running `uname`, `lscpu`, `lsblk`, `free`, or `nvidia-smi`. Run `zenki-doctor` once if live runtime state is needed.
2. **Cloud-Only Policy (0 MB Local AI)**: Do NOT suggest or download local LLM weights (no Ollama/llama.cpp). This machine uses Cloud AI exclusively (including GitHub Models free tier at `https://models.github.ai/inference` via `GITHUB_TOKEN` / `gh models`).
3. **Token-Saving CLI Discipline**:
   - Use `rg` (ripgrep) and `fd` instead of `grep -rn` / `find`.
   - Use `zenki-ctx --tree` or `zenki-ctx --diff` to inspect repos without `node_modules`, lockfiles, or binary dumps.
   - Prefer `unified diff` edits over rewriting whole files.
4. **Immutable & GPU Safety**:
   - Root `/` is bootc/OSTree immutable: place custom binaries in `/usr/bin` or `~/.local/bin`, never mutate `/usr/local` or `/opt` inside image builds.
   - Desktop runs on Intel UHD. Offload heavy GPU jobs cleanly via `zenki-gpu-run <cmd>`.
5. **MCP Hub (workspace-ops)**:
   - Use `zenki-host` MCP (`get_os_map`, `get_desktop_state`, `fs_search_rg`, `fs_read_compact`, `clipboard_get`, `clipboard_set`, `open_workspace_target`, `notify_user`) instead of heavy screenshots.
   - Use the remote `github` MCP (`https://api.githubcopilot.com/mcp/`) for repo, PR, and GitHub Actions build inspection with 0 MB local overhead.
EOF

mkdir -p /etc/skel/.config/opencode /etc/skel/.claude
ln -sf /etc/zenki/AGENTS.md /etc/skel/.config/opencode/AGENTS.md
ln -sf /etc/zenki/AGENTS.md /etc/skel/.claude/CLAUDE.md

# Token-Saving Context Compactor (/usr/bin/zenki-ctx)
cat <<'EOF' > "/usr/bin/zenki-ctx"
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --os)
    cat /etc/zenki/OS-MAP.yaml
    ;;
  --tree)
    shift
    TARGET="${1:-.}"
    if command -v fd >/dev/null 2>&1; then
      fd --hidden --exclude .git --exclude node_modules --exclude dist --exclude .venv --exclude __pycache__ . "$TARGET" | head -n 250
    elif command -v fdfind >/dev/null 2>&1; then
      fdfind --hidden --exclude .git --exclude node_modules --exclude dist --exclude .venv --exclude __pycache__ . "$TARGET" | head -n 250
    else
      find "$TARGET" -maxdepth 4 -not -path '*/.git/*' -not -path '*/node_modules/*' | head -n 250
    fi
    ;;
  --diff)
    git diff --stat && echo "---" && git diff --unified=3 -- . ':!*lock*' ':!*.png' ':!*.jpg' | head -n 400
    ;;
  *)
    echo "Usage: zenki-ctx [--os | --tree [dir] | --diff]"
    exit 1
    ;;
esac
EOF
chmod +x "/usr/bin/zenki-ctx"

# Tier 'workspace-ops': uinput/ydotool kept disabled for least privilege
# Pure-Python Stdio MCP Server (stdlib + qdbus6 + rg + workspace-ops)
cat <<'EOF' > "/usr/libexec/zenki/zenki_desktop_mcp.py"
#!/usr/bin/env python3
"""Pure-Python Stdio JSON-RPC 2.0 MCP Server for ZenkiOS (0 MB VRAM, tier=workspace-ops)."""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlparse

SERVER_INFO = {"name": "zenki-host", "version": "2.1.0"}
ALLOWED_ROOTS = [Path.home() / "Projects", Path.home() / "Pictures", Path("/etc/zenki")]

TOOLS = [
    {
        "name": "get_os_map",
        "description": "Return compact ~150-token OS/hardware/GPU map instead of running probe commands.",
        "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False},
    },
    {
        "name": "get_desktop_state",
        "description": "Return compact desktop/GPU state (~120 tokens) via qdbus6 without screenshots.",
        "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False},
    },
    {
        "name": "fs_search_rg",
        "description": "Fast token-saving search using ripgrep (excludes node_modules/lockfiles).",
        "inputSchema": {
            "type": "object",
            "properties": {"query": {"type": "string"}, "path": {"type": "string"}},
            "required": ["query"],
        },
    },
    {
        "name": "fs_read_compact",
        "description": "Read bounded line slices from ~/Projects or /etc/zenki without dumping huge files.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "path": {"type": "string"},
                "start_line": {"type": "integer", "default": 1},
                "max_lines": {"type": "integer", "default": 120},
            },
            "required": ["path"],
        },
    },
    {
        "name": "clipboard_get",
        "description": "Read current Wayland clipboard text via wl-paste for quick context sharing.",
        "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False},
    },
    {
        "name": "clipboard_set",
        "description": "Copy generated snippet or command directly to the user's clipboard via wl-copy.",
        "inputSchema": {
            "type": "object",
            "properties": {"text": {"type": "string"}},
            "required": ["text"],
        },
    },
    {
        "name": "open_workspace_target",
        "description": "Open a safe file inside ~/Projects, ~/Pictures or an https:// URL via xdg-open.",
        "inputSchema": {
            "type": "object",
            "properties": {"target": {"type": "string"}},
            "required": ["target"],
        },
    },
    {
        "name": "notify_user",
        "description": "Show a quiet desktop toast notification via kdialog when a long agent task finishes.",
        "inputSchema": {
            "type": "object",
            "properties": {"message": {"type": "string"}},
            "required": ["message"],
        },
    }
]

def _safe_path(raw: str) -> Path | None:
    p = Path(os.path.expanduser(raw)).resolve()
    for root in ALLOWED_ROOTS:
        try:
            r = root.resolve()
            if p == r or r in p.parents:
                return p
        except Exception:
            continue
    return None

def _is_safe_http_url(raw: str) -> bool:
    if any(ch.isspace() for ch in raw):
        return False
    parsed = urlparse(raw)
    return parsed.scheme in ("http", "https") and bool(parsed.netloc)

def call_tool(name: str, args: dict) -> dict:
    if name == "get_os_map":
        path = "/etc/zenki/OS-MAP.yaml"
        text = open(path, encoding="utf-8").read() if os.path.exists(path) else "OS-MAP not installed"
        return {"content": [{"type": "text", "text": text}]}

    if name == "get_desktop_state":
        gpu_env = "/run/zenki/gpu.env"
        gpu_txt = open(gpu_env, encoding="utf-8").read().strip() if os.path.exists(gpu_env) else "UNKNOWN"
        kwin_ok = False
        if shutil.which("qdbus6"):
            try:
                out = subprocess.check_output(
                    ["qdbus6", "org.kde.KWin", "/KWin", "activeOutputName"],
                    text=True, stderr=subprocess.DEVNULL, timeout=2
                ).strip()
                kwin_ok = bool(out)
            except Exception:
                kwin_ok = False
        payload = {
            "wayland": os.environ.get("WAYLAND_DISPLAY", ""),
            "kwin_ready": kwin_ok,
            "gpu": gpu_txt.replace("\n", ", "),
            "mcp_tier": "workspace-ops",
            "ydotool_socket": os.path.exists(os.environ.get("YDOTOOL_SOCKET", "/run/ydotool/socket")),
        }
        return {"content": [{"type": "text", "text": json.dumps(payload, ensure_ascii=False)}]}

    if name == "fs_search_rg":
        query = str(args.get("query", ""))[:500]
        if not query:
            return {"content": [{"type": "text", "text": "Query must not be empty"}], "isError": True}
        target = _safe_path(str(args.get("path", "~/Projects")))
        if not target or not target.exists():
            return {"content": [{"type": "text", "text": "Path outside allowed roots"}], "isError": True}
        if not shutil.which("rg"):
            return {"content": [{"type": "text", "text": "rg not installed"}], "isError": True}
        cmd = ["rg", "-n", "--max-count", "50", "-g", "!*lock*", "-g", "!node_modules", "--", query, str(target)]
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
        return {"content": [{"type": "text", "text": (res.stdout or "(no matches)")[:6000]}]}

    if name == "fs_read_compact":
        target = _safe_path(str(args.get("path", "")))
        if not target or not target.is_file():
            return {"content": [{"type": "text", "text": "File not found or outside allowed roots"}], "isError": True}
        start = max(1, int(args.get("start_line", 1)))
        limit = min(300, max(1, int(args.get("max_lines", 120))))
        lines = target.read_text(encoding="utf-8", errors="replace").splitlines()
        sliced = lines[start - 1 : start - 1 + limit]
        numbered = "\n".join(f"{start + i}: {line}" for i, line in enumerate(sliced))
        return {"content": [{"type": "text", "text": numbered}]}

    if name == "clipboard_get":
        if not shutil.which("wl-paste"):
            return {"content": [{"type": "text", "text": "wl-paste not installed"}], "isError": True}
        res = subprocess.run(["wl-paste", "--no-newline"], capture_output=True, text=True, timeout=2)
        return {"content": [{"type": "text", "text": (res.stdout or "")[:4000]}]}

    if name == "clipboard_set":
        if not shutil.which("wl-copy"):
            return {"content": [{"type": "text", "text": "wl-copy not installed"}], "isError": True}
        subprocess.run(["wl-copy"], input=str(args.get("text", "")), text=True, timeout=2)
        return {"content": [{"type": "text", "text": "Copied to clipboard"}]}

    if name == "open_workspace_target":
        raw_target = str(args.get("target", "")).strip()
        if raw_target.startswith("https://") or raw_target.startswith("http://"):
            if not _is_safe_http_url(raw_target):
                return {"content": [{"type": "text", "text": "Invalid HTTP/HTTPS URL"}], "isError": True}
            subprocess.Popen(["xdg-open", raw_target], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return {"content": [{"type": "text", "text": f"Opened URL: {raw_target}"}]}
        safe = _safe_path(raw_target)
        if not safe or not safe.exists():
            return {"content": [{"type": "text", "text": "Target outside allowed workspace roots"}], "isError": True}
        subprocess.Popen(["xdg-open", str(safe)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return {"content": [{"type": "text", "text": f"Opened: {safe}"}]}

    if name == "notify_user":
        msg = str(args.get("message", "Task complete"))[:240]
        if shutil.which("kdialog"):
            subprocess.Popen(["kdialog", "--passivepopup", msg, "5"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return {"content": [{"type": "text", "text": "Notified"}]}

    return {"content": [{"type": "text", "text": f"Unknown tool: {name}"}], "isError": True}

def main():
    for raw in sys.stdin:
        raw = raw.strip()
        if not raw:
            continue
        try:
            req = json.loads(raw)
        except json.JSONDecodeError:
            continue
        req_id = req.get("id")
        method = req.get("method", "")
        if method == "initialize":
            res = {"protocolVersion": "2024-11-05", "capabilities": {"tools": {}}, "serverInfo": SERVER_INFO}
        elif method == "notifications/initialized":
            continue
        elif method == "tools/list":
            res = {"tools": TOOLS}
        elif method == "tools/call":
            params = req.get("params") or {}
            try:
                res = call_tool(str(params.get("name", "")), params.get("arguments") or {})
            except Exception as exc:
                res = {"content": [{"type": "text", "text": f"Tool execution error: {exc}"}], "isError": True}
        else:
            if req_id is None:
                continue
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": req_id, "error": {"code": -32601, "message": "Method not found"}}) + "\n")
            sys.stdout.flush()
            continue
        if req_id is not None:
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": req_id, "result": res}, ensure_ascii=False) + "\n")
            sys.stdout.flush()

if __name__ == "__main__":
    main()
EOF
chmod +x "/usr/libexec/zenki/zenki_desktop_mcp.py"

cat <<'EOF' > /etc/zenki/mcp-servers.json
{
  "mcpServers": {
    "zenki-host": {
      "command": "__ZENKI_LIBEXEC__/zenki_desktop_mcp.py",
      "args": []
    },
    "github": {
      "type": "http",
      "url": "https://api.githubcopilot.com/mcp/",
      "headers": {
        "Authorization": "Bearer ${GITHUB_TOKEN}"
      }
    }
  }
}
EOF
sed -i "s|__ZENKI_LIBEXEC__|/usr/libexec/zenki|g" /etc/zenki/mcp-servers.json

# On-Demand Cloud AI CLI Installer (0 local models) + Workspace Launcher (Meta+C)
cat <<'EOF' > "/usr/bin/zenki-ai-cli-install"
#!/usr/bin/env bash
set -euo pipefail
TARGET="${1:-opencode}"
mkdir -p "$HOME/.local/bin"

case "$TARGET" in
  opencode)
    echo ">>> Cai dat OpenCode CLI vao ~/.local/bin (Cloud LLM client, khong tai model local)..."
    curl -fsSL https://opencode.ai/install | bash
    ;;
  goose)
    echo ">>> Cai dat Block Goose CLI vao ~/.local/bin..."
    curl -fsSL https://github.com/block/goose/releases/download/stable/download_cli.sh | CONFIGURE=false bash
    ;;
  claude-code|claude)
    echo ">>> Cai dat Claude Code CLI vao ~/.local/bin..."
    curl -fsSL https://claude.ai/install.sh | bash
    ;;
  aider)
    if command -v aider >/dev/null 2>&1; then
      echo ">>> Aider da san sang tai $(command -v aider)"
    else
      echo ">>> Cai dat Aider qua uv (Python 3.12 doc lap, khong nang ISO & tranh loi Python 3.14)..."
      if ! command -v uv >/dev/null 2>&1; then
        curl -LsSf https://astral.sh/uv/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
      fi
      uv tool install --python 3.12 aider-chat
    fi
    ;;
  gh-models)
    echo ">>> Dang nhap GitHub & kich hoat GitHub Models (Free Tier 0d)..."
    command -v gh >/dev/null 2>&1 || { echo "Thieu gh CLI tren he thong."; exit 1; }
    gh auth status >/dev/null 2>&1 || gh auth login
    gh extension install github/gh-models || true
    ;;
  *)
    echo "Usage: zenki-ai-cli-install [opencode|goose|claude-code|aider|gh-models]"
    exit 1
    ;;
esac
EOF
chmod +x "/usr/bin/zenki-ai-cli-install"

cat <<EOF > "/usr/bin/zenki-ai-workspace"
#!/usr/bin/env bash
set -euo pipefail
ZENKI_DEFAULT_BIN="opencode"
ZENKI_DEFAULT_CLIENT="opencode"
ZENKI_GH_HINT="  (hoac gh-models free tier: https://models.github.ai/inference)"
EOF
cat <<'EOF' >> "/usr/bin/zenki-ai-workspace"
export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
if [ -f "$HOME/.config/zenki-ai.env" ]; then
  while IFS= read -r _zenki_line || [ -n "$_zenki_line" ]; do
    case "$_zenki_line" in
      ''|\#*) continue ;;
      *=*)
        _zenki_k="${_zenki_line%%=*}"
        _zenki_v="${_zenki_line#*=}"
        case "$_zenki_k" in
          ''|*[!A-Z0-9_]*|PATH|IFS|HOME|SHELL|ENV|BASH_ENV|LD_*|BASH_*) continue ;;
        esac
        case "$_zenki_v" in
          \"*\") _zenki_v="${_zenki_v#\"}"; _zenki_v="${_zenki_v%\"}" ;;
          \'*\') _zenki_v="${_zenki_v#\'}"; _zenki_v="${_zenki_v%\'}" ;;
        esac
        export "$_zenki_k=$_zenki_v"
        ;;
    esac
  done < "$HOME/.config/zenki-ai.env"
  unset _zenki_line _zenki_k _zenki_v
fi

TARGET_DIR="${1:-$HOME/Projects}"
mkdir -p "$TARGET_DIR"

if command -v "$ZENKI_DEFAULT_BIN" >/dev/null 2>&1; then
  if [ "$ZENKI_DEFAULT_CLIENT" = "aider" ]; then
    exec konsole --workdir "$TARGET_DIR" -e "$ZENKI_DEFAULT_BIN" --read /etc/zenki/OS-MAP.yaml
  else
    exec konsole --workdir "$TARGET_DIR" -e "$ZENKI_DEFAULT_BIN"
  fi
else
  exec konsole --workdir "$TARGET_DIR" -e bash -c "cat /etc/zenki/OS-MAP.yaml; echo ''; echo 'San sang cho Cloud AI Agent (rg, fd, jq, gh, zenki-ctx, zenki-doctor, MCP: /etc/zenki/mcp-servers.json).'; echo 'Chay: zenki-ai-cli-install $ZENKI_DEFAULT_CLIENT$ZENKI_GH_HINT'; exec bash"
fi
EOF
chmod +x "/usr/bin/zenki-ai-workspace"

mkdir -p /etc/skel/Projects /etc/skel/Pictures /etc/profile.d

cat <<'EOF' > /etc/profile.d/zenki-ai.sh
# ZenkiOS: load Cloud LLM API key via safe KV parser (never source arbitrary shell strings)
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH" ;;
esac

if [ -f "$HOME/.config/zenki-ai.env" ]; then
  while IFS= read -r _zenki_line || [ -n "$_zenki_line" ]; do
    case "$_zenki_line" in
      ''|\#*) continue ;;
      *=*)
        _zenki_k="${_zenki_line%%=*}"
        _zenki_v="${_zenki_line#*=}"
        case "$_zenki_k" in
          ''|*[!A-Z0-9_]*|PATH|IFS|HOME|SHELL|ENV|BASH_ENV|LD_*|BASH_*) continue ;;
        esac
        case "$_zenki_v" in
          \"*\") _zenki_v="${_zenki_v#\"}"; _zenki_v="${_zenki_v%\"}" ;;
          \'*\') _zenki_v="${_zenki_v#\'}"; _zenki_v="${_zenki_v%\'}" ;;
        esac
        export "$_zenki_k=$_zenki_v"
        ;;
    esac
  done < "$HOME/.config/zenki-ai.env"
  unset _zenki_line _zenki_k _zenki_v
fi
EOF
chmod 0644 /etc/profile.d/zenki-ai.sh

cat <<EOF > /etc/skel/.local/share/applications/zenki-ai-workspace.desktop
[Desktop Entry]
Name=Zenki Cloud-AI Workspace (Meta+C)
Comment=Mo moi truong AI Agent tiet kiem token (OS-MAP + MCP + rg/fd, 0 model local)
Exec=/usr/bin/zenki-ai-workspace
Icon=utilities-terminal
Terminal=false
Type=Application
Categories=Development;Utility;
EOF

# 5. Lean Windows .EXE Support (Web PWA + Lazy on-demand .exe runner)
# Web Apps & PWAs (Chromium --app: clean window, no address bar, no accidental Ctrl+W close)
cat <<'EOF' > "/usr/bin/zenki-photoshop-web"
#!/usr/bin/env bash
URL="${1:-https://www.photopea.com}"
CLASS="${2:-Photopea}"
mkdir -p "$HOME/Pictures" "$HOME/Projects"
FLAGS=(--app="$URL" --class="$CLASS" --ozone-platform-hint=auto)
if command -v chromium >/dev/null 2>&1; then
  exec chromium "${FLAGS[@]}"
elif command -v google-chrome >/dev/null 2>&1; then
  exec google-chrome "${FLAGS[@]}"
elif flatpak info org.chromium.Chromium >/dev/null 2>&1; then
  exec flatpak run org.chromium.Chromium "${FLAGS[@]}"
elif command -v firefox >/dev/null 2>&1; then
  exec firefox --new-window "$URL"
else
  exec xdg-open "$URL"
fi
EOF
chmod +x "/usr/bin/zenki-photoshop-web"

cat <<EOF > /etc/skel/.local/share/applications/photopea.desktop
[Desktop Entry]
Name=Photopea Studio (Web PWA .PSD)
Exec=/usr/bin/zenki-photoshop-web https://www.photopea.com Photopea
Icon=applications-graphics
Terminal=false
Type=Application
Categories=Graphics;2DGraphics;
StartupWMClass=Photopea
EOF

cat <<EOF > /etc/skel/.local/share/applications/adobe-photoshop-web.desktop
[Desktop Entry]
Name=Adobe Photoshop Web (PWA)
Exec=/usr/bin/zenki-photoshop-web https://photoshop.adobe.com PhotoshopWeb
Icon=applications-graphics
Terminal=false
Type=Application
Categories=Graphics;2DGraphics;
StartupWMClass=PhotoshopWeb
EOF

# Lazy .EXE Runner (/usr/bin/zenki-exe-run): Zero ISO bloat until user actually launches a Windows .exe!
cat <<'EOF' > "/usr/bin/zenki-exe-run"
#!/usr/bin/env bash
set -euo pipefail
EXE_PATH="${1:-}"

if ! command -v flatpak >/dev/null 2>&1; then
  kdialog --error "Thieu Flatpak tren he thong."
  exit 1
fi

if ! flatpak info com.usebottles.bottles >/dev/null 2>&1; then
  if kdialog --title "Zenki Lazy .EXE Runner" --yesno "He thong giu nguyen o dia sach va chua tai Bottles/Wine.\n\nBan co muon tai va tao moi truong chay file .EXE gon nhe ngay bay gio khong?"; then
    kdialog --passivepopup "Dang tai Bottles & khoi tao sandbox Windows nhe..." 8 || true
    flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    flatpak install -y --noninteractive flathub com.usebottles.bottles
  else
    exit 0
  fi
fi

if ! flatpak run --command=bottles-cli com.usebottles.bottles list bottles | grep -qx "Zenki-WinApps"; then
  flatpak run --command=bottles-cli com.usebottles.bottles new --bottle-name "Zenki-WinApps" --environment application || true
  flatpak run --command=bottles-cli com.usebottles.bottles edit -b "Zenki-WinApps" --env-var "WINE_DISABLE_WAYLAND=1" || true
  flatpak run --command=bottles-cli com.usebottles.bottles edit -b "Zenki-WinApps" --env-var "__NV_PRIME_RENDER_OFFLOAD=1" || true
  flatpak run --command=bottles-cli com.usebottles.bottles edit -b "Zenki-WinApps" --env-var "__GLX_VENDOR_LIBRARY_NAME=nvidia" || true
  flatpak run --command=bottles-cli com.usebottles.bottles add-dependency -b "Zenki-WinApps" -d vcredist2022 || true
  flatpak run --command=bottles-cli com.usebottles.bottles add-dependency -b "Zenki-WinApps" -d corefonts || true
fi

if [ -n "$EXE_PATH" ] && [ -f "$EXE_PATH" ]; then
  exec flatpak run --command=bottles-cli com.usebottles.bottles run -b "Zenki-WinApps" -e "$EXE_PATH"
else
  exec flatpak run com.usebottles.bottles
fi
EOF
chmod +x "/usr/bin/zenki-exe-run"

cat <<EOF > /etc/skel/.local/share/applications/zenki-exe-runner.desktop
[Desktop Entry]
Name=Zenki Windows .EXE Runner (Lazy Sandbox)
Comment=Chay file .exe gon nhe theo nhu cau tren Linux
Exec=/usr/bin/zenki-exe-run %f
Icon=application-x-ms-dos-executable
Terminal=false
Type=Application
MimeType=application/x-ms-dos-executable;application/x-msi;
Categories=Utility;
EOF



# 6. Reliable First-Boot Provisioner (Type=simple + hard exit on download error)
cat <<'EOF' > "/usr/libexec/zenki/zenki-firstboot-apps.sh"
#!/usr/bin/env bash
set -euo pipefail
STAMP="/var/lib/zenki-apps-installed"
[ -f "$STAMP" ] && exit 0

# Least-privilege policy: input group NOT granted (mcpActionTier=workspace-ops)

if command -v nm-online >/dev/null 2>&1; then
  nm-online -q -t 60
fi

if command -v flatpak >/dev/null 2>&1 && [ -f /etc/zenki/flatpaks.list ]; then
  flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  while IFS= read -r app_id; do
    [ -z "$app_id" ] && continue
    flatpak install -y --noninteractive flathub "$app_id"
  done < /etc/zenki/flatpaks.list
  if flatpak info org.chromium.Chromium >/dev/null 2>&1; then
    flatpak override --filesystem=xdg-pictures --filesystem='~/Projects' org.chromium.Chromium || true
  fi
fi

touch "$STAMP"
EOF
chmod +x "/usr/libexec/zenki/zenki-firstboot-apps.sh"

cat <<EOF > /etc/systemd/system/zenki-firstboot-apps.service
[Unit]
Description=ZenkiOS First-Boot Workspace & Web App Provisioner (Auto-Retry)
After=network-online.target NetworkManager-wait-online.service
Wants=network-online.target
ConditionPathExists=!/var/lib/zenki-apps-installed
StartLimitIntervalSec=0

[Service]
Type=simple
RemainAfterExit=yes
ExecStart=/usr/libexec/zenki/zenki-firstboot-apps.sh
Restart=on-failure
RestartSec=30s

[Install]
WantedBy=multi-user.target
EOF
systemctl enable zenki-firstboot-apps.service || true

# 7. First-Boot GUI Welcome Wizard (selects ONLY the matching Cloud Provider env var)
mkdir -p /etc/skel/.config/autostart
cat <<EOF > /etc/skel/.config/autostart/zenki-oobe.desktop
[Desktop Entry]
Name=ZenkiOS Welcome Setup
Exec=/usr/bin/zenki-oobe-gui
Type=Application
X-KDE-autostart-after=panel
EOF

cat <<'EOF' > "/usr/bin/zenki-oobe-gui"
#!/usr/bin/env bash
set -euo pipefail
[ -f "$HOME/.config/.zenki-oobe-done" ] && exit 0
command -v kbuildsycoca6 >/dev/null 2>&1 && kbuildsycoca6 >/dev/null 2>&1 || true
if command -v kdialog >/dev/null 2>&1; then
  kdialog --title "Chao mung den voi ZenkiOS (Primary OS)" --msgbox "He thong chinh da san sang:\n- Nen tang bat bien + Tach GPU cung (Intel UHD desktop / Quadro T1000 qua zenki-gpu-run)\n- Moi truong Cloud AI Agent: OS-MAP + Pure-Python MCP (workspace-ops) + phim tat Meta+C\n- Thao tac kieu Windows (Win+E/D/V/C, Ctrl+Shift+Esc) + Chay .exe theo nhu cau"
  PROVIDER=$(kdialog --title "Chon nha cung cap Cloud AI (Tuy chon)" --radiolist "Chon dung 1 hang de luu API Key (~/.config/zenki-ai.env):" \
    "GITHUB_TOKEN" "GitHub Models Free Tier (0d, https://models.github.ai/inference)" on \
    "GEMINI_API_KEY" "Google Gemini API" off \
    "OPENAI_API_KEY" "OpenAI ChatGPT API" off \
    "ANTHROPIC_API_KEY" "Anthropic Claude API" off \
    "OPENROUTER_API_KEY" "OpenRouter API" off || true)
  case "$PROVIDER" in
    GITHUB_TOKEN|GEMINI_API_KEY|OPENAI_API_KEY|ANTHROPIC_API_KEY|OPENROUTER_API_KEY)
      KEY=$(kdialog --title "Nhap API Key cho $PROVIDER" --password "Dan API Key / PAT (luu chmod 600, bo trong neu dung sau):" || true)
      CLEAN_KEY=$(printf '%s' "$KEY" | tr -d '\r\n')
      if [ -n "$CLEAN_KEY" ]; then
        mkdir -p "$HOME/.config"
        printf '%s=%s\n' "$PROVIDER" "$CLEAN_KEY" > "$HOME/.config/zenki-ai.env"
        if [ "$PROVIDER" = "GITHUB_TOKEN" ]; then
          printf 'OPENAI_API_KEY=%s\nOPENAI_BASE_URL=https://models.github.ai/inference\n' "$CLEAN_KEY" >> "$HOME/.config/zenki-ai.env"
        fi
        chmod 600 "$HOME/.config/zenki-ai.env"
      fi
      ;;
  esac
fi
touch "$HOME/.config/.zenki-oobe-done"
EOF
chmod +x "/usr/bin/zenki-oobe-gui"
