---
name: codex-cli
description: >-
  Delegates technical diagram and scientific figure generation, Python plotting scripts,
  code review, and non-interactive or interactive CLI tasks to OpenAI Codex CLI (`codex`).
  Use this skill when the user asks to call Codex, generate high-resolution illustrations
  or mathematical/architectural figures via Codex for Markdown or Word documents, run
  cross-agent code review, or open an interactive Codex terminal session.
---

# Codex CLI (`codex-cli`)

Use this skill to invoke **OpenAI Codex CLI** (`codex`) cleanly from **Google Antigravity** (or any terminal/agent workflow) for high-DPI diagram generation, Python scripting, automated code review, and interactive sessions.

---

## When to Use

1. **Generate Mathematical / Technical Diagrams (`-Mode Illustrate`)**: Ask Codex to write and execute reproducible Python (`PIL` / `matplotlib` / `numpy`) scripts that render crisp, 300-DPI figures for `.md` or `.docx` guides.
2. **Delegate Headless Coding or Script Tasks (`-Mode Exec`)**: Hand off a self-contained task to `codex exec` in a target workspace without breaking the current agent workflow.
3. **Cross-Agent Code Review (`-Mode Review`)**: Have Codex inspect uncommitted changes or branch diffs via `codex exec review`.
4. **Health & Environment Check (`-Mode Doctor`)**: Verify which `codex` binary is resolved, check its version, and confirm login status.
5. **Open Interactive Session (`-Mode Interactive`)**: Launch a visible Codex CLI terminal window scoped to the project workspace.

---

## Quick Start

### 1. Check Codex Availability (`Doctor`)

Windows (PowerShell 5.1 or PowerShell 7):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>/scripts/Invoke-Codex.ps1" -Mode Doctor
```

macOS / Linux:

```bash
bash "<skill_dir>/scripts/invoke_codex.sh" --mode doctor
```

### 2. Generate Technical Figures via Codex (`Illustrate`)

1. Write a clear UTF-8 prompt file describing:
   - Target script path and exact output image filenames inside `<figures_dir>`
   - Target resolution (`>= 1800px` wide, `300 DPI`) and typography rules in [references/figure-guidelines.md](./references/figure-guidelines.md)
   - Verified numbers, formulas, and visual layout for each figure
2. Call `Invoke-Codex.ps1` with `-Mode Illustrate` (pass `-PrependPath` and `-AddDir` if Python lives in a specific environment directory):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>/scripts/Invoke-Codex.ps1" `
  -Mode Illustrate `
  -Workspace "<project_dir>" `
  -AddDir @("<python_env_root>") `
  -PrependPath @("<python_exe_dir>", "<python_scripts_dir>") `
  -PromptFile "<prompt_md_path>" `
  -OutputDir "<figures_dir>" `
  -ReasoningEffort medium
```

> **Windows Sandbox Tip**: If your user `config.toml` uses `[windows] sandbox = "elevated"` and a non-interactive child process hits an access restriction spawning an external interpreter, pass `-ConfigOverrides @('windows.sandbox="unelevated"')` (only if required).

3. **Mandatory Visual Verification**: After Codex finishes, inspect every generated `.png` image visually (for example with `read_file`) to confirm:
   - Zero overlapping labels or clipped margins
   - Clean CJK font rendering (no square tofu boxes)
   - 100% accurate equations, signs, and numerical examples
   If any visual flaw appears, send targeted correction notes back to Codex and re-render before embedding into `.md` or `.docx`.

### 3. General Task (`Exec`), Code Review (`Review`), and Interactive Mode

```powershell
# Headless task from prompt file
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>/scripts/Invoke-Codex.ps1" `
  -Mode Exec -Workspace "<project_dir>" -PromptFile "<task.md>"

# Non-interactive review
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>/scripts/Invoke-Codex.ps1" `
  -Mode Review -Workspace "<repo_dir>"

# Visible interactive terminal
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill_dir>/scripts/Invoke-Codex.ps1" `
  -Mode Interactive -Workspace "<project_dir>"
```

---

## Script & Reference Map

| File | Purpose |
| :--- | :--- |
| [scripts/Invoke-Codex.ps1](./scripts/Invoke-Codex.ps1) | Cross-version Windows PowerShell wrapper (5.1 & 7) with UTF-8 stdin piping, Appx/npm/PATH auto-discovery, and output image verification |
| [scripts/invoke_codex.sh](./scripts/invoke_codex.sh) | Cross-platform Bash wrapper for macOS and Linux |
| [references/figure-guidelines.md](./references/figure-guidelines.md) | Resolution, CJK font fallback, color palette, and visual QA standards for Codex-generated diagrams |
