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
