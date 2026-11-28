#requires -Version 7.0

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $Workspace,

    [Parameter(Mandatory, ParameterSetName = 'List')]
    [switch] $ListModels,

    [Parameter(Mandatory, ParameterSetName = 'Frontend')]
    [switch] $Frontend,

    [Parameter(Mandatory, ParameterSetName = 'Launch')]
    [Parameter(ParameterSetName = 'Frontend')]
    [ValidateNotNullOrEmpty()]
    [string] $Model,

    [Parameter(ParameterSetName = 'Launch')]
    [Parameter(Mandatory, ParameterSetName = 'Frontend')]
    [string] $PromptFile,

    [Parameter(ParameterSetName = 'Launch')]
    [switch] $TrustWorkspace
)

$ErrorActionPreference = 'Stop'
if ($Frontend -and [string]::IsNullOrWhiteSpace($Model)) {
    throw 'Confirm the model with the user, then pass -Model explicitly. No model was invoked.'
}
$projectDirectory = Get-Item -LiteralPath $Workspace
if ($projectDirectory -isnot [IO.DirectoryInfo]) {
    throw "Expected a workspace directory: $Workspace"
}

$agyExe = Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe'
if (-not (Test-Path -LiteralPath $agyExe -PathType Leaf)) {
    $agyExe = (Get-Command -Name 'agy.exe' -CommandType Application).Source
}

if ($ListModels) {
    Push-Location -LiteralPath $projectDirectory.FullName
    try {
        & $agyExe models
        $agyExitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    exit $agyExitCode
}

if ($PromptFile) {
    $promptText = Get-Content -LiteralPath $PromptFile -Raw -Encoding utf8
    if ([string]::IsNullOrWhiteSpace($promptText)) {
        throw 'The prompt file is empty.'
    }
}

if ($Frontend) {
    Push-Location -LiteralPath $projectDirectory.FullName
    try {
        & $agyExe --model $Model --mode plan --print $promptText --output-format text --print-timeout 6m
        $agyExitCode = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    exit $agyExitCode
}

$startInfo = [Diagnostics.ProcessStartInfo]::new()
$startInfo.FileName = $agyExe
$startInfo.WorkingDirectory = $projectDirectory.FullName
$startInfo.UseShellExecute = $true
$startInfo.WindowStyle = [Diagnostics.ProcessWindowStyle]::Normal
$startInfo.ArgumentList.Add('--model')
$startInfo.ArgumentList.Add($Model)

if ($TrustWorkspace) {
    $sessionSettings = @{ trustedWorkspaces = @($projectDirectory.FullName) } | ConvertTo-Json -Compress
    $startInfo.ArgumentList.Add('--settings')
    $startInfo.ArgumentList.Add($sessionSettings)
}

if ($PromptFile) {
    $startInfo.ArgumentList.Add('--prompt-interactive')
    $startInfo.ArgumentList.Add($promptText)
}

$agyProcess = [Diagnostics.Process]::Start($startInfo)
[pscustomobject]@{
    ProcessId = $agyProcess.Id
    Workspace = $projectDirectory.FullName
    Model = $Model
}
