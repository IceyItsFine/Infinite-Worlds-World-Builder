<#
.SYNOPSIS
    One-Click VS Code + Cline Installer Helper for IWWB v4 (Venice AI & BYO-API Users).
.DESCRIPTION
    Checks whether VS Code is installed, installs the free Cline agent extension
    (saoudrizwan.claude-dev) automatically, and prints the exact 3 Venice AI
    configuration values to paste into Cline. Never asks for or stores API keys.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\install_cline_vscode.ps1
#>
param(
    [ValidateSet('cline','roo')]
    [string]$Extension = 'cline'
)

$ErrorActionPreference = 'Stop'

$extMap = @{
    cline = @{ Id = 'saoudrizwan.claude-dev'; Name = 'Cline' }
    roo   = @{ Id = 'RooVeterinaryInc.roo-cline'; Name = 'Roo Code' }
}
$target = $extMap[$Extension]

Write-Output "=== IWWB v4 — VS Code + $($target.Name) Setup Helper (Venice AI / BYO-API) ==="

$codeCmd = Get-Command code -ErrorAction SilentlyContinue
if (-not $codeCmd) {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd'),
        (Join-Path $env:ProgramFiles 'Microsoft VS Code\bin\code.cmd'),
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft VS Code\bin\code.cmd')
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) {
            $codeCmd = Get-Item -LiteralPath $c
            break
        }
    }
}

if (-not $codeCmd) {
    Write-Output ""
    Write-Output "[!] VS Code was not found on this machine."
    Write-Output "    1. Download and install VS Code (free): https://code.visualstudio.com/"
    Write-Output "    2. Re-run this script after installing VS Code."
    Write-Output "    3. Full step-by-step guide: tools\VENICE_SETUP.md"
    exit 1
}

$codeExe = if ($codeCmd.PSObject.Properties.Name -contains 'Source') { $codeCmd.Source } else { $codeCmd.FullName }
Write-Output "[OK] Found VS Code: $codeExe"
Write-Output "[..] Installing $($target.Name) ($($target.Id))..."

& $codeExe --install-extension $target.Id --force
if ($LASTEXITCODE -ne 0) {
    Write-Error "Extension install failed with exit code $LASTEXITCODE. You can install '$($target.Name)' manually inside VS Code Extensions (Ctrl+Shift+X)."
    exit $LASTEXITCODE
}

Write-Output ""
Write-Output "[OK] $($target.Name) installed successfully!"
Write-Output ""
Write-Output "=== Next Steps Inside VS Code (Takes ~2 Minutes) ==="
Write-Output "  1. Open VS Code -> click the $($target.Name) icon on the left sidebar."
Write-Output "  2. Pick 'Bring my own API key' -> Continue."
Write-Output "  3. Set API Provider to 'OpenAI Compatible':"
Write-Output "       Base URL : https://api.venice.ai/api/v1"
Write-Output "       API Key  : <paste your Venice Inference API key from venice.ai/settings/api>"
Write-Output "       Model ID : <choose a Venice model with Tool/Function Calling support>"
Write-Output "  4. Click File -> Open Folder... and open your copied world folder."
Write-Output "  5. IMPORTANT: If the $($target.Name) icon disappears, click the blue 'Restricted Mode'"
Write-Output "     badge in the bottom-left corner of VS Code and click 'Trust'."
Write-Output "  6. Click the 'Auto-approve' bar above the chat box and check 'Execute safe commands'."
Write-Output ""
Write-Output "Full walkthrough: tools\VENICE_SETUP.md"
