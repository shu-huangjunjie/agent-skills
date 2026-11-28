<#
.SYNOPSIS
    Cross-version Windows wrapper (PowerShell 5.1 & 7) for OpenAI Codex CLI.

.DESCRIPTION
    Resolves `codex` automatically across PATH, npm global shims, and Windows Store
    Appx installations (`OpenAI.Codex*`), feeds UTF-8 prompts safely via stdin, and
    validates generated figure outputs in Illustrate mode.
#>
[CmdletBinding()]
param(
    [ValidateSet('Exec', 'Illustrate', 'Review', 'Interactive', 'Doctor')]
    [string] $Mode = 'Exec',

    [string] $Workspace = (Get-Location).Path,

    [string] $Prompt,

    [string] $PromptFile,

    [string] $OutputDir,

    [ValidateSet('read-only', 'workspace-write', 'danger-full-access')]
    [string] $Sandbox = 'workspace-write',

    [string] $Model,

    [ValidateSet('', 'low', 'medium', 'high', 'max')]
    [string] $ReasoningEffort = '',

    [string[]] $AddDir = @(),

    [string[]] $ConfigOverrides = @(),

    [string[]] $PrependPath = @(),

    [string] $OutputLastMessage,

    [string] $CodexPath,

    [switch] $SkipGitRepoCheck
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Resolve-CodexExecutable {
    param([string] $ExplicitPath)

    if ($ExplicitPath) {
        if (Test-Path -LiteralPath $ExplicitPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $ExplicitPath).Path
        }
        throw "Specified -CodexPath does not exist: $ExplicitPath"
    }

    if ($env:CODEX_CLI_PATH -and (Test-Path -LiteralPath $env:CODEX_CLI_PATH -PathType Leaf)) {
        return $env:CODEX_CLI_PATH
    }

    foreach ($cmdName in @('codex.exe', 'codex.cmd', 'codex')) {
        $cmd = Get-Command -Name $cmdName -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd -and $cmd.Source -and (Test-Path -LiteralPath $cmd.Source -PathType Leaf)) {
            return $cmd.Source
        }
    }

    $candidates = @()
    if ($env:APPDATA) { $candidates += (Join-Path $env:APPDATA 'npm\codex.cmd') }
    if ($env:LOCALAPPDATA) {
        $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\codex\codex.exe')
        $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\OpenAI Codex\codex.exe')
    }
    foreach ($cand in $candidates) {
        if ($cand -and (Test-Path -LiteralPath $cand -PathType Leaf)) {
            return $cand
        }
    }

    if (Get-Command -Name 'Get-AppxPackage' -ErrorAction SilentlyContinue) {
        $pkgs = Get-AppxPackage -Name 'OpenAI.Codex*' -ErrorAction SilentlyContinue |
                Sort-Object Version -Descending
        foreach ($pkg in $pkgs) {
            if ($pkg.InstallLocation) {
                $appRes = Join-Path $pkg.InstallLocation 'app\resources\codex.exe'
                if (Test-Path -LiteralPath $appRes -PathType Leaf) {
                    return $appRes
                }
            }
        }
    }

    throw 'Could not locate OpenAI Codex CLI (`codex`). Install `@openai/codex` or OpenAI Codex Desktop, or pass -CodexPath.'
}

function Format-WinArg {
    param([string] $Value)
    if ($null -eq $Value -or $Value -eq '') { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $bsCount = 0
    foreach ($ch in $Value.ToCharArray()) {
        if ($ch -eq '\') {
            $bsCount++
        } elseif ($ch -eq '"') {
            [void]$sb.Append(('\' * ($bsCount * 2 + 1)) + '"')
            $bsCount = 0
        } else {
            if ($bsCount -gt 0) {
                [void]$sb.Append('\' * $bsCount)
                $bsCount = 0
            }
            [void]$sb.Append($ch)
        }
    }
    if ($bsCount -gt 0) { [void]$sb.Append('\' * ($bsCount * 2)) }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Get-PromptText {
    if ($PromptFile) {
        if (-not (Test-Path -LiteralPath $PromptFile -PathType Leaf)) {
            throw "PromptFile not found: $PromptFile"
        }
        return [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $PromptFile).Path, [System.Text.Encoding]::UTF8)
    }
    if ($Prompt) { return $Prompt }
    return ''
}

$codexExe = Resolve-CodexExecutable -ExplicitPath $CodexPath
Write-Output ("Resolved Codex CLI: {0}" -f $codexExe)

if ($Mode -eq 'Doctor') {
    & $codexExe --version
    $verCode = $LASTEXITCODE
    & $codexExe login status
    $loginCode = $LASTEXITCODE
    if ($verCode -ne 0 -or $loginCode -ne 0) {
        exit 1
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $Workspace -PathType Container)) {
    throw "Workspace directory not found: $Workspace"
}
$resolvedWorkspace = (Resolve-Path -LiteralPath $Workspace).Path

if ($Mode -eq 'Interactive') {
    $promptText = Get-PromptText
    $argsList = New-Object System.Collections.Generic.List[string]
    $argsList.Add('-C'); $argsList.Add($resolvedWorkspace)
    $argsList.Add('-s'); $argsList.Add($Sandbox)
    if ($Model) { $argsList.Add('-m'); $argsList.Add($Model) }
    if ($ReasoningEffort) { $argsList.Add('-c'); $argsList.Add("model_reasoning_effort=""$ReasoningEffort""") }
    foreach ($ov in $ConfigOverrides) { if ($ov) { $argsList.Add('-c'); $argsList.Add($ov) } }
    if ($promptText) { $argsList.Add($promptText) }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $codexExe
    $psi.WorkingDirectory = $resolvedWorkspace
    $psi.UseShellExecute = $true
    $psi.Arguments = (($argsList | ForEach-Object { Format-WinArg $_ }) -join ' ')
    $proc = [System.Diagnostics.Process]::Start($psi)
    Write-Output ("Started interactive Codex CLI PID={0} in {1}" -f $proc.Id, $resolvedWorkspace)
    exit 0
}

$promptText = Get-PromptText
if (($Mode -eq 'Exec' -or $Mode -eq 'Illustrate') -and [string]::IsNullOrWhiteSpace($promptText)) {
    throw 'Exec and Illustrate modes require -Prompt or -PromptFile.'
}

$argsList = New-Object System.Collections.Generic.List[string]
$argsList.Add('exec')
if ($Mode -eq 'Review') {
    $argsList.Add('review')
}
$argsList.Add('-C'); $argsList.Add($resolvedWorkspace)

$hasGit = Test-Path -LiteralPath (Join-Path $resolvedWorkspace '.git')
if ($SkipGitRepoCheck -or (-not $hasGit)) {
    $argsList.Add('--skip-git-repo-check')
}

if ($Mode -ne 'Review') {
    $argsList.Add('-s'); $argsList.Add($Sandbox)
    foreach ($dir in $AddDir) {
        if ($dir -and (Test-Path -LiteralPath $dir -PathType Container)) {
            $argsList.Add('--add-dir'); $argsList.Add((Resolve-Path -LiteralPath $dir).Path)
        }
    }
    if ($OutputDir) {
        if (-not (Test-Path -LiteralPath $OutputDir)) {
            New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
        }
        $resolvedOutDir = (Resolve-Path -LiteralPath $OutputDir).Path
        $argsList.Add('--add-dir'); $argsList.Add($resolvedOutDir)
    }
}

$argsList.Add('--color'); $argsList.Add('never')
if ($Model) { $argsList.Add('-m'); $argsList.Add($Model) }
if ($ReasoningEffort) {
    $argsList.Add('-c'); $argsList.Add("model_reasoning_effort=""$ReasoningEffort""")
}
foreach ($ov in $ConfigOverrides) {
    if ($ov) { $argsList.Add('-c'); $argsList.Add($ov) }
}
if ($OutputLastMessage) {
    $parentMsgDir = Split-Path -Parent $OutputLastMessage
    if ($parentMsgDir -and -not (Test-Path -LiteralPath $parentMsgDir)) {
        New-Item -ItemType Directory -Force -Path $parentMsgDir | Out-Null
    }
    $argsList.Add('-o'); $argsList.Add($OutputLastMessage)
}

if ($promptText) {
    $argsList.Add('-')
}

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.WorkingDirectory = $resolvedWorkspace
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

$encodedArgs = (($argsList | ForEach-Object { Format-WinArg $_ }) -join ' ')
if ($codexExe -match '\.(cmd|bat)$') {
    $psi.FileName = 'cmd.exe'
    $psi.Arguments = '/c ' + (Format-WinArg $codexExe) + ' ' + $encodedArgs
} else {
    $psi.FileName = $codexExe
    $psi.Arguments = $encodedArgs
}

if ($PrependPath -and $PrependPath.Count -gt 0) {
    $validPrepends = @()
    foreach ($p in $PrependPath) {
        if ($p -and (Test-Path -LiteralPath $p -PathType Container)) {
            $validPrepends += (Resolve-Path -LiteralPath $p).Path
        }
    }
    if ($validPrepends.Count -gt 0) {
        $psi.EnvironmentVariables['PATH'] = ($validPrepends -join ';') + ';' + $psi.EnvironmentVariables['PATH']
    }
}

$proc = New-Object System.Diagnostics.Process
$proc.StartInfo = $psi
[void]$proc.Start()

$stdoutTask = $proc.StandardOutput.ReadToEndAsync()
$stderrTask = $proc.StandardError.ReadToEndAsync()

if ($promptText) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($promptText)
    $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $proc.StandardInput.BaseStream.Flush()
}
$proc.StandardInput.Close()

$proc.WaitForExit()
$stdoutText = $stdoutTask.GetAwaiter().GetResult()
$stderrText = $stderrTask.GetAwaiter().GetResult()

if ($stdoutText) {
    Write-Output "=== CODEX STDOUT ==="
    Write-Output $stdoutText
}
if ($stderrText) {
    Write-Output "=== CODEX STDERR ==="
    Write-Output $stderrText
}

if ($Mode -eq 'Illustrate' -and $OutputDir -and (Test-Path -LiteralPath $OutputDir)) {
    Write-Output "=== OUTPUT IMAGES VERIFICATION ==="
    $imgs = Get-ChildItem -LiteralPath $OutputDir -File | Where-Object { $_.Extension -match '^\.(png|jpg|jpeg|svg|pdf)$' } | Sort-Object Name
    Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
    foreach ($img in $imgs) {
        $dim = ''
        if ($img.Extension -match '^\.(png|jpg|jpeg)$') {
            try {
                $bmp = [System.Drawing.Image]::FromFile($img.FullName)
                $dim = (" | {0}x{1}px" -f $bmp.Width, $bmp.Height)
                $bmp.Dispose()
            } catch {
                $dim = ' | [image read error]'
            }
        }
        Write-Output ("  {0} | {1} bytes{2}" -f $img.Name, $img.Length, $dim)
    }
}

exit $proc.ExitCode
