# One-click, checked sync for this repository. Compatible with Windows PowerShell 5.1+.
[CmdletBinding()]
param(
    [string] $Message,
    [switch] $CheckOnly
)

$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$expectedRemote = 'https://github.com/shu-huangjunjie/agent-skills.git'
$tempIndex = Join-Path ([IO.Path]::GetTempPath()) ('skills-sync-' + [Guid]::NewGuid().ToString('N') + '.index')
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$checkedBlobs = @{}
$findings = New-Object 'System.Collections.Generic.List[string]'
$exitCode = 0

function Find-Git {
    $cmd = Get-Command git.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $candidates = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if ($base) {
            $candidates += Join-Path $base 'Git\cmd\git.exe'
            $candidates += Join-Path $base 'Programs\Git\cmd\git.exe'
        }
    }
    if (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue) {
        foreach ($pkg in (Get-AppxPackage -Name 'OpenAI.Codex*' -ErrorAction SilentlyContinue | Sort-Object Version -Descending)) {
            if ($pkg.InstallLocation) {
                $candidates += Join-Path $pkg.InstallLocation 'dependencies\native\git\cmd\git.exe'
            }
        }
    }
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    throw 'Git was not found. Install Git for Windows, then run this script again.'
}

function Quote-Argument([string] $Value) {
    # Windows CommandLineToArgvW quoting, including trailing backslashes.
    if ($Value -and $Value -notmatch '[\s"]') { return $Value }
    $escaped = [regex]::Replace($Value, '(\\*)"', '$1$1\"')
    $escaped = [regex]::Replace($escaped, '(\\+)$', '$1$1')
    return '"' + $escaped + '"'
}

function Run-Git {
    param([string[]] $Arguments, [string] $Index, [switch] $AllowFailure)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:gitExe
    $psi.WorkingDirectory = $repo
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    $psi.Arguments = ((@('-c', 'core.quotepath=false') + $Arguments | ForEach-Object { Quote-Argument $_ }) -join ' ')
    if ($Index) { $psi.EnvironmentVariables['GIT_INDEX_FILE'] = $Index }
    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    $buffer = New-Object IO.MemoryStream
    try {
        [void]$proc.Start()
        $errorsTask = $proc.StandardError.ReadToEndAsync()
        $copyTask = $proc.StandardOutput.BaseStream.CopyToAsync($buffer)
        $proc.WaitForExit()
        $copyTask.GetAwaiter().GetResult()
        $errorText = $errorsTask.GetAwaiter().GetResult()
        $bytes = $buffer.ToArray()
        $result = [pscustomobject]@{ Code = $proc.ExitCode; Bytes = $bytes; Text = [Text.Encoding]::UTF8.GetString($bytes); ErrorText = $errorText }
        if ($result.Code -ne 0 -and -not $AllowFailure) {
            throw ('Git failed ({0}): {1}' -f $Arguments[0], $errorText.Trim())
        }
        return $result
    } finally {
        $buffer.Dispose()
        $proc.Dispose()
    }
}

function Git-Text([string[]] $Arguments, [string] $Index) {
    return (Run-Git -Arguments $Arguments -Index $Index).Text.TrimEnd([char[]]"`r`n")
}

$rules = [ordered]@{
    'Known token / key' = '(?i)(?:\bsk-(?:proj-|svcacct-)?[A-Za-z0-9_-]{16,}|\bgh[pousr]_[A-Za-z0-9]{20,}|\bgithub_pat_[A-Za-z0-9_]{20,}|\b(?:AKIA|ASIA)[A-Z0-9]{16}|\bAIza[A-Za-z0-9_-]{30,}|\bxox[baprs]-[A-Za-z0-9-]{15,}|-----BEGIN (?:[A-Z0-9]+ )*PRIVATE KEY-----|\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,})'
    'Credential in URL' = '(?i)\b[a-z][a-z0-9+.-]*://[^\s/:@]+:[^\s/@]+@'
    'User-specific Unix path' = '(?i)/(?:Users|home|mnt|media|Volumes)/[^\s<>"''`]+'
    'Network share path' = '\\\\[A-Za-z0-9_.-]+\\[A-Za-z0-9_$.-]+'
    'Authorization header' = '(?i)\b(?:Bearer|Basic)\s+[A-Za-z0-9+/_=-]{16,}'
}
$credentialPattern = '(?i)(?:["'']?)(?:api[_-]?(?:key|token)|access[_-]?token|auth[_-]?token|refresh[_-]?token|client[_-]?secret|password|passwd|secret[_-]?key|token|secret)(?:["'']?)\s*[:=]\s*["'']?([^\s"''`,;#}]+)'

function Scan-Text([string] $Content, [string] $Location) {
    $lineNo = 0
    foreach ($line in ($Content -split "`n")) {
        $lineNo++
        foreach ($rule in $rules.GetEnumerator()) {
            if ($line -match $rule.Value) { $findings.Add("${Location}:${lineNo}: $($rule.Key)") }
        }
        # Public OS font paths are portable examples, not private machine paths.
        $withoutFonts = [regex]::Replace($line, '(?i)C:[/\\]Windows[/\\]Fonts[/\\][A-Za-z0-9_.-]+', '')
        if ($withoutFonts -match '(?i)\b[A-Z]:[/\\]') {
            $findings.Add("${Location}:${lineNo}: absolute Windows path")
        }
        foreach ($match in [regex]::Matches($line, $credentialPattern)) {
            $value = $match.Groups[1].Value
            # Allow variable references and explicit documentation placeholders only.
            if ($value -notmatch '^(?:\$|<|%[A-Za-z_][A-Za-z0-9_]*%$|\*+$)' -and
                $value -notmatch '^(?i:YOUR_[A-Z0-9_]+|REPLACE_ME|CHANGEME|EXAMPLE|PLACEHOLDER|REDACTED|NONE|NULL|TRUE|FALSE)$') {
                $findings.Add("${Location}:${lineNo}: literal credential assignment")
            }
        }
    }
}

function Scan-Tree([string] $Tree, [string] $Context) {
    $entries = (Git-Text @('ls-tree', '-r', '-z', $Tree)).Split([char]0)
    foreach ($entry in $entries) {
        if (-not $entry) { continue }
        if ($entry -notmatch '^([0-9]+) (\w+) ([0-9a-f]+)\t([\s\S]+)$') { throw 'Cannot parse Git tree.' }
        $mode, $type, $oid, $path = $Matches[1], $Matches[2], $Matches[3], $Matches[4]
        if ($mode -notin @('100644', '100755') -or $type -ne 'blob') {
            $findings.Add("${Context}: ${path}: links and submodules require manual review")
            continue
        }
        if ($path -match '(?i)(^|/)(\.env(?:\.(?!example$|sample$)[^/]+)?|auth\.json|credentials(?:\.[^/]+)?\.json|id_(rsa|ed25519)|secrets|\.ssh|\.aws|\.codex|\.gemini)(/|$)|\.(pem|key|p12|pfx)$') {
            $findings.Add("${Context}: ${path}: sensitive filename (including already tracked files)")
        }
        if ($checkedBlobs.ContainsKey($oid)) { continue }
        $checkedBlobs[$oid] = $true
        $size = [long](Git-Text @('cat-file', '-s', $oid))
        if ($size -gt 5MB) {
            $findings.Add("${Context}: ${path}: file exceeds 5 MB; cannot automatically approve")
            continue
        }
        $blob = Run-Git @('cat-file', 'blob', $oid)
        try { $content = $utf8.GetString($blob.Bytes) } catch {
            $findings.Add("${Context}: ${path}: not UTF-8 text; requires manual review")
            continue
        }
        if ($content.IndexOf([char]0) -ge 0) {
            $findings.Add("${Context}: ${path}: binary content; requires manual review")
            continue
        }
        Scan-Text $content "${Context}: ${path}"
    }
}

function Assert-CleanScan {
    if ($findings.Count -gt 0) {
        Write-Host ''
        foreach ($finding in $findings) { Write-Host ('BLOCKED: ' + $finding) -ForegroundColor Yellow }
        throw 'Safety check failed. No content was pushed. Remove the flagged data or arrange manual review; matched values are not printed.'
    }
}

function Scan-Outgoing {
    $commits = Git-Text @('rev-list', '--reverse', 'origin/main..HEAD')
    foreach ($commit in ($commits -split "`n")) {
        if ($commit) {
            $context = 'unpushed commit ' + $commit.Substring(0, 8)
            Scan-Tree $commit $context
            Scan-Text (Git-Text @('log', '-1', '--format=%B', $commit)) ($context + ' message')
        }
    }
}

try {
    foreach ($name in @('GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE')) {
        if ([Environment]::GetEnvironmentVariable($name)) { throw "Unset $name before running this script." }
    }
    $script:gitExe = Find-Git
    $top = Git-Text @('rev-parse', '--show-toplevel')
    if ([IO.Path]::GetFullPath($top).TrimEnd('\', '/') -ne [IO.Path]::GetFullPath($repo).TrimEnd('\', '/')) {
        throw 'Run this script from the root of its own Git repository.'
    }
    if ((Git-Text @('symbolic-ref', '--short', 'HEAD')) -ne 'main') { throw 'Switch to main before syncing.' }
    foreach ($kind in @('get-url', 'get-url --push')) {
        $remoteArgs = @('remote') + ($kind -split ' ') + @('--all', 'origin')
        if ((Git-Text $remoteArgs) -cne $expectedRemote) { throw 'origin does not match the expected agent-skills repository. Nothing was pushed.' }
    }
    foreach ($marker in @('MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'rebase-merge', 'rebase-apply', 'index.lock')) {
        $markerPath = Git-Text @('rev-parse', '--git-path', $marker)
        if (-not [IO.Path]::IsPathRooted($markerPath)) { $markerPath = Join-Path $repo $markerPath }
        if (Test-Path -LiteralPath $markerPath) { throw "Finish the existing Git operation first: $marker" }
    }
    if (Git-Text @('ls-files', '--unmerged')) { throw 'Resolve existing conflicts before syncing.' }
    if (-not $CheckOnly) {
        Write-Host '[1/4] Fetching origin (no automatic merge or rebase)...'
        $null = Run-Git @('fetch', 'origin')
    } else {
        Write-Host 'Check-only mode: no fetch, commit, push, or changes to your staging area.'
    }
    $null = Run-Git @('rev-parse', '--verify', 'origin/main')
    $ancestor = Run-Git @('merge-base', '--is-ancestor', 'origin/main', 'HEAD') -AllowFailure
    if ($ancestor.Code -ne 0) { throw 'Remote main has changes missing locally. Reconcile them first (git pull --rebase after saving local changes), then retry. No force push is used.' }

    Write-Host '[2/4] Scanning the proposed snapshot and ALL unpushed commit snapshots...'
    $null = Run-Git @('read-tree', 'HEAD') -Index $tempIndex
    $null = Run-Git @('add', '-A', '--', '.') -Index $tempIndex
    $candidateTree = Git-Text @('write-tree') $tempIndex
    Scan-Tree $candidateTree 'proposed files'
    Scan-Outgoing
    if ($Message) { Scan-Text $Message 'proposed commit message' }
    Assert-CleanScan
    Write-Host 'Safety check passed (pattern-based; not a guarantee against every kind of secret).' -ForegroundColor Green
    $summary = Git-Text @('diff', '--cached', '--stat', 'HEAD') $tempIndex
    if ($summary) { Write-Host $summary } else { Write-Host 'No file changes.' }
    if (-not $CheckOnly) {
        if ($candidateTree -ne (Git-Text @('rev-parse', 'HEAD^{tree}'))) {
            Write-Host '[3/4] Committing checked changes...'
            if ([string]::IsNullOrWhiteSpace($Message)) { $Message = 'Sync skills: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz') }
            $null = Run-Git @('add', '-A', '--', '.')
            if ((Git-Text @('write-tree')) -ne $candidateTree) { throw 'Files changed during the check. Nothing was committed or pushed; rerun the script.' }
            $commitResult = Run-Git @('commit', '-m', $Message)
            Write-Host $commitResult.Text.Trim()
        } else { Write-Host '[3/4] No new commit needed; any pending local commits will still be pushed.' }
        # Hooks may change the committed tree. Recheck the actual history before publishing.
        Scan-Outgoing
        Assert-CleanScan
        $head = Git-Text @('rev-parse', 'HEAD')
        Write-Host '[4/4] Pushing the checked commit to origin/main...'
        $pushResult = Run-Git @('push', '--no-follow-tags', 'origin', ($head + ':refs/heads/main'))
        $null = Run-Git @('branch', '--set-upstream-to=origin/main', 'main')
        $remoteHead = Git-Text @('ls-remote', 'origin', 'refs/heads/main')
        if (($remoteHead -split '\s+')[0] -ne $head) { throw 'Push finished, but remote verification differs. Check the remote before retrying.' }
        Write-Host ('Synced: ' + $expectedRemote) -ForegroundColor Green
        Write-Host ('Commit: ' + $head)
        if (Git-Text @('status', '--porcelain')) { Write-Host 'Additional local changes remain (possibly made while syncing); review them and run again.' -ForegroundColor Yellow }
    }
} catch {
    Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host 'If a commit was already created, it is retained locally. After fixing the issue, run this script again.'
    $exitCode = 1
} finally {
    foreach ($file in @($tempIndex, ($tempIndex + '.lock'))) {
        if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force }
    }
}
exit $exitCode
