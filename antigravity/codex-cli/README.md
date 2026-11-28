# `codex-cli` Skill

An Antigravity / Agent skill for delegating **high-resolution scientific diagram & illustration generation** (Python `PIL` / `matplotlib` / `numpy`), **headless tasks**, **automated code review**, and **interactive sessions** to **OpenAI Codex CLI** (`codex`).

> Designed as the seamless counterpart to `antigravity-cli`: Antigravity orchestrates learning guides, code architecture, and visual QA, while `codex-cli` lets it call local Codex CLI cleanly on Windows, macOS, and Linux.

---

## Directory Structure

```text
codex-cli/
├── SKILL.md                        # Core Antigravity skill instructions & workflow
├── README.md                       # Repository overview & installation guide
├── scripts/
│   ├── Invoke-Codex.ps1            # Windows PowerShell 5.1 & 7 wrapper (UTF-8 stdin + auto discovery)
│   └── invoke_codex.sh             # macOS / Linux Bash wrapper
└── references/
    └── figure-guidelines.md        # High-DPI diagram typography, palette, and QA checklist
```

---

## Key Features

- **Zero Hardcoded Paths**: `Invoke-Codex.ps1` automatically finds `codex` across `-CodexPath`, `$env:CODEX_CLI_PATH`, `PATH`, npm shims, and Windows Store Appx (`OpenAI.Codex*`) packages.
- **PowerShell 5.1 & 7 Compatible**: Runs reliably on default Windows `powershell.exe` as well as `pwsh`.
- **Safe UTF-8 Prompt Piping**: Sends CJK / math-heavy prompt files directly as UTF-8 bytes over `StandardInput` (`codex exec ... -`) so special characters and multi-line Chinese instructions never break shell quoting.
- **Built-in Image Verification (`-Mode Illustrate`)**: Automatically adds `--add-dir` permissions for target Python environments and output directories, then verifies every generated image's byte size and pixel dimensions.

---

## Installation

### Option 1: Global Antigravity Skill (All Workspaces)

Copy `antigravity/codex-cli/` from the repository root into your global Antigravity config skills directory:

- **Windows**: `%USERPROFILE%\.gemini\config\skills\codex-cli\`
- **macOS / Linux**: `~/.gemini/config/skills/codex-cli/`

### Option 2: Workspace-Specific Skill

Copy `antigravity/codex-cli/` from the repository root into `<your-repo>/.agents/skills/`.

---

## Quick Verification

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Invoke-Codex.ps1" -Mode Doctor
```

If Codex Desktop or `@openai/codex` is installed and authenticated (`codex login`), it will print the resolved executable path, version, and login status (`Logged in ...`).
