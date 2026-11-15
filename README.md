# AI Agent Skills

我的 AI Agent Skills 合集：整理可复用的技能说明、脚本与参考资料，让 AI Agent 在实际项目中调用本地工具、完成任务。

My collection of reusable AI Agent skills, including instructions, scripts, and references for using local tools in real projects.

## 当前技能 / Available skills

| 技能 / Skill | 功能 / Description |
| --- | --- |
| [codex-cli](./codex-cli/SKILL.md) | 从 Google Antigravity 等 Agent 工作流调用本地 OpenAI Codex CLI，完成科学与技术绘图、Python 脚本任务、非交互任务、代码审查和环境检查；Windows 脚本另支持交互终端。 / Invoke local OpenAI Codex CLI from Google Antigravity or other agent workflows for scientific figures, Python scripting, headless tasks, code review, and environment checks; the Windows wrapper also supports interactive terminals. |

## 目录结构 / Directory structure

```text
.
├── .gitignore
├── README.md
└── codex-cli/
    ├── SKILL.md                    # 技能入口 / Agent instructions
    ├── README.md                   # 技能说明 / Skill guide
    ├── scripts/
    │   ├── Invoke-Codex.ps1         # Windows PowerShell
    │   └── invoke_codex.sh          # Bash
    └── references/
        └── figure-guidelines.md    # 绘图规范 / Figure guidelines
```

## 安装到 Google Antigravity / Install in Google Antigravity

先安装并登录 OpenAI Codex CLI，确保 `codex --version` 和 `codex login status` 正常。脚本也允许显式指定可执行文件路径。

Install and authenticate OpenAI Codex CLI first. Check `codex --version` and `codex login status`; the wrappers also accept an explicit executable path.

将本仓库中的整个 `codex-cli` 文件夹复制到全局技能目录，使技能入口位于 `~/.gemini/config/skills/codex-cli/SKILL.md`。

Copy the entire `codex-cli` folder into the global skills directory so the entry point is `~/.gemini/config/skills/codex-cli/SKILL.md`.

- **macOS / Linux:** `~/.gemini/config/skills/codex-cli/`
- **Windows:** `%USERPROFILE%\.gemini\config\skills\codex-cli\`（PowerShell 中为 / in PowerShell: `$env:USERPROFILE\.gemini\config\skills\codex-cli`）

在本仓库根目录执行 / Run from this repository root:

```powershell
# Windows PowerShell
$skillsDir = Join-Path $env:USERPROFILE '.gemini\config\skills'
New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null
Copy-Item -LiteralPath '.\codex-cli' -Destination $skillsDir -Recurse
```

```bash
# macOS / Linux
mkdir -p ~/.gemini/config/skills
cp -R ./codex-cli ~/.gemini/config/skills/
```

## 使用方式 / Usage

在 Antigravity 中明确要求使用 `codex-cli` 技能，例如：

Ask Antigravity to use the `codex-cli` skill explicitly, for example:

> 使用 codex-cli 检查 Codex 环境，再根据当前项目生成一张 300 DPI 的技术示意图，并检查文字与布局。
>
> Use codex-cli to check the Codex environment, then generate a 300 DPI technical diagram for this project and verify its labels and layout.

也可直接运行环境检查 / You can also run the environment check directly:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.gemini\config\skills\codex-cli\scripts\Invoke-Codex.ps1" -Mode Doctor
```

```bash
bash ~/.gemini/config/skills/codex-cli/scripts/invoke_codex.sh --mode doctor
```

Windows 支持 `Doctor`、`Exec`、`Illustrate`、`Review`、`Interactive`；Bash 支持 `doctor`、`exec`、`illustrate`、`review`，需要 Bash 4 或更新版本。绘图任务还需在目标环境中准备相应的 Python 库（如 Pillow、matplotlib、numpy）。详细参数和示例见 [技能说明](./codex-cli/SKILL.md)。

Windows modes: `Doctor`, `Exec`, `Illustrate`, `Review`, and `Interactive`. Bash modes: `doctor`, `exec`, `illustrate`, and `review`, requiring Bash 4 or newer. Figure generation also needs the relevant Python libraries (such as Pillow, matplotlib, and numpy) in the target environment. See the [skill instructions](./codex-cli/SKILL.md) for parameters and examples.
