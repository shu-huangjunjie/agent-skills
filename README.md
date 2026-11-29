# AI Agent Skills

我的 AI Agent Skills 合集：整理可复用的技能说明、脚本与参考资料，让 AI Agent 在实际项目中调用本地工具、完成任务。

My collection of reusable AI Agent skills, including instructions, scripts, and references for using local tools in real projects.

## 当前技能 / Available skills

按安装技能的应用分组。 / Skills are grouped by the application where you install them.

### Codex

| 技能 / Skill | 功能 / Description |
| --- | --- |
| [imagegen-picker](./codex/imagegen-picker/SKILL.md) | 在同一张表中选择内置生图或官方 Images API，再按入口选比例、像素、画质和格式。 / Choose the image route, aspect ratio, dimensions, quality, and format in one inline form. |
| [antigravity-cli](./codex/antigravity-cli/SKILL.md) | 从 Codex 调用 Antigravity CLI，确认账号和模型后执行前端任务。附带的 Windows 脚本需要 PowerShell 7 和 `agy.exe`。 / Run frontend tasks from Codex with Antigravity CLI after confirming the account and model. The Windows helper requires PowerShell 7 and `agy.exe`. |
| [codex-ultra-subagent-model](./codex/codex-ultra-subagent-model/SKILL.md) | 用户提出子代理分工或开始新的 Ultra 任务时，确认本次子代理的模型和推理强度。 / Choose the subagent model and reasoning effort when requesting delegation or starting an Ultra task. |

### Google Antigravity

| 技能 / Skill | 功能 / Description |
| --- | --- |
| [codex-cli](./antigravity/codex-cli/SKILL.md) | 从 Google Antigravity 等 Agent 工作流调用本地 OpenAI Codex CLI，完成科学与技术绘图、Python 脚本任务、非交互任务、代码审查和环境检查；Windows 脚本另支持交互终端。 / Invoke local OpenAI Codex CLI from Google Antigravity or other agent workflows for scientific figures, Python scripting, headless tasks, code review, and environment checks; the Windows wrapper also supports interactive terminals. |

## 目录结构 / Directory structure

```text
.
├── .gitignore
├── README.md
├── sync-skills.cmd                 # 双击同步 / Double-click to sync
├── Sync-Skills.ps1                 # 检查、提交、推送 / Check, commit, push
├── codex/
│   ├── imagegen-picker/            # SKILL.md, assets/, scripts/
│   ├── antigravity-cli/            # SKILL.md, assets/, scripts/
│   └── codex-ultra-subagent-model/ # SKILL.md, assets/, scripts/
└── antigravity/
    └── codex-cli/
        ├── SKILL.md
        ├── README.md
        ├── assets/
        ├── scripts/
        │   ├── Invoke-Codex.ps1
        │   ├── invoke_codex.sh
        │   └── show_choices.py
        └── references/
            └── figure-guidelines.md
```

## 聊天内参数选择 / Inline choices

在 Codex 中，三个技能用 `visualize` 由上到下显示当前可选参数，点一次提交。生图先选入口和画幅比例；子代理把模型和推理强度放在一起；Antigravity CLI 先确认账号，再从该账号查到的模型里选择。Google Antigravity 中的 `codex-cli` 用该应用的原生互动表单，选好后复制一行发回聊天。已经给足参数的请求直接沿用本次选择。

The Codex skills use vertical inline forms via `visualize`. Google Antigravity uses its native inline artifact and a copy-to-chat reply. Each skill folder includes its own form resources. A text-only session accepts the same choices in one reply.

下载[四种选单的交互预览](./examples/skill-options-preview.html)，用浏览器打开。从顶部菜单切换生图、子代理、Antigravity CLI 账号与模型、Codex CLI 运行参数。预览结果直接显示在表单下方；账号与模型切换流程使用示例数据。

Download the HTML preview and open it in a browser to try all four forms. Selections are displayed locally.

要在其他 Codex 任务沿用相同交互，可将下面的约定加入个人 `AGENTS.md`。

> 需要我从多个参数或方案中选择时，默认在聊天中用 `visualize:visualize` 显示中文纵向表单。先选类别，再显示该类别适用的参数；有大小或强弱之分的档位由低到高排列。同一阶段一次提交，已经指定的值直接沿用。后续选项依赖上一步结果时，再分阶段展示。预填和切换属于草稿，收到我的提交后再执行。聊天无法显示表单时，一条消息列出同等选项，接受一行回复。

### 安装生图选单 / Install the image picker

```text
$skill-installer 请从 https://github.com/shu-huangjunjie/agent-skills/tree/main/codex/imagegen-picker 安装 imagegen-picker 到我的个人技能目录。
```

手动安装时，将整个 `codex/imagegen-picker/` 放入个人 Codex 技能目录。表单只用 Python 3 标准库。实际调用官方 API 的解释器需要 `openai`、`Pillow`，并从用户环境读取 `OPENAI_API_KEY`。

For manual installation copy the complete skill folder. The form uses Python 3. For official API requests install the OpenAI Python SDK and Pillow in the interpreter running the helper and configure the key in your user environment.

## antigravity-cli

### 在新电脑上安装 / Install on a new computer

**准备 Windows 环境。** 在新电脑上打开 Codex，安装 PowerShell 7 和 Google Antigravity CLI。打开一个新终端，运行 `pwsh --version` 确认版本，再运行 `agy`，按提示登录你要使用的 Google 账号。[PowerShell 7 安装指南](https://learn.microsoft.com/en-us/powershell/scripting/install/install-powershell-on-windows) · [Antigravity CLI 安装与登录指南](https://antigravity.google/docs/getting-started?tab=cli)

**安装技能。** 把下面这行发到新电脑上的 **Codex 对话框**。安装器会一起下载技能说明和 Windows 调用脚本。

```text
$skill-installer 请从 https://github.com/shu-huangjunjie/agent-skills/tree/main/codex/antigravity-cli 安装 antigravity-cli 到我的个人技能目录。
```

也可以下载仓库 ZIP，解压后把 `codex/` 下的整个 `antigravity-cli` 文件夹复制到 `%USERPROFILE%\.codex\skills\`。如果设置了 `CODEX_HOME`，复制到该目录下的 `skills\`。安装后，`antigravity-cli\` 里应同时有 `SKILL.md` 和 `scripts\Invoke-Antigravity.ps1`。

On Windows, install PowerShell 7 and Antigravity CLI, then launch `agy` and sign in. Send the installer prompt above in Codex, or copy the entire `codex/antigravity-cli` folder into your personal Codex skills directory.

### 在 Codex 中使用 / Use in Codex

安装后，在 Codex 中打开目标项目。第一次可以先查看模型列表。Codex 会先请你核对 CLI 当前登录的账号，确认后列出模型名称和 ID。

```text
$antigravity-cli 帮我查看当前账号可用的模型列表。
```

要做前端改动时，直接描述你希望看到的效果。例如：

```text
$antigravity-cli 请调整当前项目的登录页，让表单在手机窄屏上完整显示，并验证修改后的布局。
```

每个新任务先确认 CLI 账号，需要调用模型时再从列表中选一个。选定的模型生成改动，Codex 审核补丁、应用到项目并验证效果。若想自己在终端操作，可以说「用 `$antigravity-cli` 在当前项目打开交互终端」。

Open the target project in Codex and ask `$antigravity-cli` to list models, change the frontend, or open an interactive terminal. Confirm the CLI account first. For frontend work, choose a model when prompted. That model produces the patch, and Codex reviews, applies, and tests it.

## 在新电脑上安装和使用 codex-ultra-subagent-model / Set up on a new computer

### 安装 / Install

在新电脑上打开 Codex，把下面这行发到对话框。 / Open Codex on the new computer and send this prompt.

```text
$skill-installer 请从 https://github.com/shu-huangjunjie/agent-skills/tree/main/codex/codex-ultra-subagent-model 安装 codex-ultra-subagent-model 到我的个人技能目录。
```

也可以手动安装。下载仓库 ZIP，将整个 `codex/codex-ultra-subagent-model/` 复制到个人技能目录，保留其中的 `SKILL.md`、`assets/` 和 `scripts/`。若设置了 `CODEX_HOME`，请放在该目录的 `skills/` 下。

For a manual install, copy the entire skill folder, including its form assets and renderer. If you set `CODEX_HOME`, use the `skills/` folder inside it.

| 系统 / System | 默认文件位置 / Default file location |
| --- | --- |
| Windows | `%USERPROFILE%\.codex\skills\codex-ultra-subagent-model\SKILL.md` |
| macOS / Linux | `~/.codex/skills/codex-ultra-subagent-model/SKILL.md` |

### 使用 / Use

安装后，在新的 Codex 对话中试试下面这段对话。也可以在任务开头加上 `$codex-ultra-subagent-model` 来显式调用技能。

> **你**　我等会儿发任务，让多个子代理并行做。
>
> **Codex**　这次子代理用哪个模型、哪档推理强度？
>
> **你**　这次用 Astra Max。

你随后发来的任务会沿用这次选择。如果当前环境支持，`Astra Max` 对应 GPT-6.2 Astra 和 `max` 推理强度。也可以选“跟随主代理”或“这次不用子代理”。开始新的 Ultra 任务时同样会询问。

Try “I will send the task next. Have several subagents work on it in parallel.” Codex asks for the model and reasoning effort immediately and uses your choice when the task arrives. Starting a new Ultra task or invoking `$codex-ultra-subagent-model` also prompts for a choice.

## 安装到 Google Antigravity / Install in Google Antigravity

先安装并登录 OpenAI Codex CLI，确保 `codex --version` 和 `codex login status` 正常。脚本也允许显式指定可执行文件路径。

Install and authenticate OpenAI Codex CLI first. Check `codex --version` and `codex login status`; the wrappers also accept an explicit executable path.

将本仓库 `antigravity/` 下的整个 `codex-cli` 文件夹复制到全局技能目录，使技能入口位于 `~/.gemini/config/skills/codex-cli/SKILL.md`。

Copy the entire `antigravity/codex-cli` folder into the global skills directory so the entry point is `~/.gemini/config/skills/codex-cli/SKILL.md`.

- **macOS / Linux:** `~/.gemini/config/skills/codex-cli/`
- **Windows:** `%USERPROFILE%\.gemini\config\skills\codex-cli\`（PowerShell 中为 / in PowerShell: `$env:USERPROFILE\.gemini\config\skills\codex-cli`）

在本仓库根目录执行 / Run from this repository root:

```powershell
# Windows PowerShell
$skillsDir = Join-Path $env:USERPROFILE '.gemini\config\skills'
New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null
Copy-Item -LiteralPath '.\antigravity\codex-cli' -Destination $skillsDir -Recurse
```

```bash
# macOS / Linux
mkdir -p ~/.gemini/config/skills
cp -R ./antigravity/codex-cli ~/.gemini/config/skills/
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

Windows 支持 `Doctor`、`Exec`、`Illustrate`、`Review`、`Interactive`；Bash 支持 `doctor`、`exec`、`illustrate`、`review`，需要 Bash 4 或更新版本。绘图任务还需在目标环境中准备相应的 Python 库（如 Pillow、matplotlib、numpy）。详细参数和示例见 [技能说明](./antigravity/codex-cli/SKILL.md)。

Windows modes: `Doctor`, `Exec`, `Illustrate`, `Review`, and `Interactive`. Bash modes: `doctor`, `exec`, `illustrate`, and `review`, requiring Bash 4 or newer. Figure generation also needs the relevant Python libraries (such as Pillow, matplotlib, and numpy) in the target environment. See the [skill instructions](./antigravity/codex-cli/SKILL.md) for parameters and examples.

## 一键同步到 GitHub / One-click GitHub sync

修改或新增技能后，双击根目录的 **`sync-skills.cmd`**。脚本会获取远程状态，检查将提交的所有文件及尚未推送的每个提交快照，自动生成带时间的提交说明，然后推送到本仓库的 `main`。新增、修改和删除都会同步；没有文件变化时仍会重试推送已有的本地提交。

After editing or adding skills, double-click **`sync-skills.cmd`** in the repository root. It fetches the remote state, scans all proposed files and every unpushed commit snapshot, commits changes with a timestamp, and pushes to this repository's `main`. Additions, edits, and deletions are included; pending commits are retried even when no files changed.

也可以在仓库根目录通过 PowerShell 执行 / Alternatively, run from the repository root in PowerShell:

```powershell
# 仅检查：不联网、不提交、不推送、不改变暂存区 / Offline check only; preserve staging
powershell -NoProfile -ExecutionPolicy Bypass -File .\Sync-Skills.ps1 -CheckOnly

# 自定义提交说明并同步 / Sync with a custom commit message
powershell -NoProfile -ExecutionPolicy Bypass -File .\Sync-Skills.ps1 -Message "Update codex-cli documentation"
```

脚本会检查文件内容和提交说明，阻止常见密钥、凭证字面量、私人路径、敏感文件名，以及无法自动审查的二进制文件、非 UTF-8 文件、超过 5 MB 的文件、符号链接和子模块；错误只显示文件位置与类别，不输出匹配到的秘密。通用 Windows 系统字体路径和明确的文档占位符允许通过。规则检查无法保证发现所有秘密，上传前仍应审阅变更。

The script scans file contents and commit messages. It blocks common secrets, literal credentials, private paths, sensitive filenames, and files it cannot automatically review: binary/non-UTF-8 files, files over 5 MB, symlinks, and submodules. Findings report locations and categories without printing matched secrets. Generic Windows font paths and explicit documentation placeholders are allowed. Pattern checks cannot guarantee detection of every secret; review your changes before publishing.

需要 Git 和 GitHub 推送权限。凭证由 Git Credential Manager 管理，脚本不保存密钥；需要时会触发正常登录。远程分支领先、存在冲突或正在合并时会停止，不自动合并、不强制推送。初次检查失败不会改动原暂存区；提交后的复查或推送失败会保留本地提交，处理问题后重新运行即可。`-CheckOnly` 使用本地已有的远程分支记录，正常同步会先获取最新状态。

Git and GitHub push access are required. Git Credential Manager handles authentication; the script stores no keys and may trigger normal sign-in. It stops if remote changes need reconciliation, conflicts exist, or a merge/rebase is in progress; it never automatically merges or force-pushes. Initial failed checks preserve the original staging area. Failed post-commit checks or pushes retain local commits for review and retry. `-CheckOnly` uses existing local remote-tracking information; normal sync fetches first.
