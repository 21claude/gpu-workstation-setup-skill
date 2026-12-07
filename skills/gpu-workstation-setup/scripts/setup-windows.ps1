#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$Apply,
    [switch]$InstallApps,
    [ValidatePattern('\A[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9.])?\z')][string]$HostAddress,
    [ValidatePattern('\A[A-Za-z_][A-Za-z0-9_.-]*\z')][string]$LinuxUser,
    [ValidatePattern('\A[A-Za-z0-9][A-Za-z0-9_-]{0,63}\z')][string]$Alias = 'gpu-workstation',
    [ValidateRange(1,65535)][int]$Port = 22
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'Run in native Windows PowerShell.' }
if (($HostAddress -and -not $LinuxUser) -or ($LinuxUser -and -not $HostAddress)) {
    throw 'Supply both HostAddress and LinuxUser.'
}
if ($InstallApps -and -not $Apply) { throw 'Use -Apply with -InstallApps.' }

function Find-Application([string]$Name) {
    Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
}

$ssh = Find-Application 'ssh.exe'
$winget = Find-Application 'winget.exe'
$apps = @(
    @{ Id = 'Tailscale.Tailscale'; Name = 'Tailscale'; Pattern = '^Tailscale(\s|$)'; Command = 'tailscale.exe' }
    @{ Id = 'Microsoft.VisualStudioCode'; Name = 'VS Code'; Pattern = '^Microsoft Visual Studio Code(\s|$)'; Command = 'code.cmd' }
    @{ Id = 'Mobatek.MobaXterm'; Name = 'MobaXterm'; Pattern = '^MobaXterm(\s|$)'; Command = 'MobaXterm.exe' }
)
$registryPaths = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$installedNames = (Get-ItemProperty -Path $registryPaths -ErrorAction SilentlyContinue).DisplayName
$extensionId = 'ms-vscode-remote.remote-ssh'
Write-Host "OpenSSH client on PATH: $([bool]$ssh); WinGet on PATH: $([bool]$winget)"
foreach ($app in $apps) {
    $present = [bool]((Find-Application $app.Command) -or ($installedNames -match $app.Pattern))
    Write-Host "$($app.Name) found via PATH or uninstall registry: $present"
    if ($present -or -not $InstallApps) { continue }
    if (-not $winget) {
        Write-Warning 'WinGet unavailable; see the official installer links in the member guide.'
        break
    }
    if ((Read-Host "Install $($app.Name) via WinGet? [y/N]") -ne 'y') { continue }
    & $winget.Source install --id $app.Id --exact --source winget --no-upgrade
    if ($LASTEXITCODE -ne 0) { throw "WinGet failed for $($app.Id) (exit $LASTEXITCODE)." }
}

$code = Find-Application 'code.cmd'
$codePath = if ($code) { $code.Source } else {
    @(
        "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd"
        "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd"
    ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
$extensionRoot = if ($env:VSCODE_EXTENSIONS) { $env:VSCODE_EXTENSIONS } else {
    Join-Path $env:USERPROFILE '.vscode\extensions'
}
$extensionFiles = Get-ChildItem -LiteralPath $extensionRoot -Directory -Filter "$extensionId-*" -ErrorAction SilentlyContinue |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'package.json') -PathType Leaf } |
    Select-Object -First 1
Write-Host "VS Code CLI found: $([bool]$codePath); Remote-SSH files in extension directory: $([bool]$extensionFiles)"
if ($InstallApps -and $codePath) {
    $extensions = & $codePath --list-extensions
    if ($LASTEXITCODE -ne 0) { throw 'VS Code extension detection failed.' }
    if ($extensions -notcontains $extensionId -and (Read-Host 'Install Remote-SSH? [y/N]') -eq 'y') {
        & $codePath --install-extension $extensionId
        if ($LASTEXITCODE -ne 0) { throw 'Remote-SSH installation failed.' }
    }
} elseif ($InstallApps) {
    Write-Warning 'VS Code CLI unavailable; reopen the terminal or install Remote-SSH in VS Code.'
}

if (-not $Apply) { Write-Host 'Check only. Local configuration was not modified.'; return }
if (-not $HostAddress) { return }
if (-not $ssh) { throw 'Install Windows OpenSSH Client before configuring an alias.' }

function Assert-LocalItem([string]$Path, [bool]$Directory = $false) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item -and (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                    $item.PSIsContainer -ne $Directory)) {
        throw 'Unexpected SSH file type or reparse point. Review the local SSH directory manually.'
    }
}

$directory = Join-Path $env:USERPROFILE '.ssh'
$config = Join-Path $directory 'config'
$lockPath = Join-Path $directory '.gpu-workstation-setup.lock'
$keyName = "id_ed25519_$Alias"
$key = Join-Path $directory $keyName
$publicKey = "$key.pub"
$encoding = New-Object System.Text.UTF8Encoding($false, $true)
# Host * restores the original scope for global options after the new Host block.
$entry = @(
    "# gpu-workstation-setup: $Alias"
    "Host $Alias"
    "    HostName $HostAddress"
    "    User $LinuxUser"
    "    Port $Port"
    "    IdentityFile ~/.ssh/$keyName"
    '    IdentitiesOnly yes'
    '    StrictHostKeyChecking ask'
    'Host *'
    ''
    ''
) -join [string][char]10

Assert-LocalItem $directory $true
if (-not (Test-Path -LiteralPath $directory)) {
    if ((Read-Host "Create the local SSH directory and configure alias '$Alias'? [y/N]") -ne 'y') { return }
    New-Item -ItemType Directory -Path $directory | Out-Null
}
Assert-LocalItem $directory $true
Assert-LocalItem $lockPath
$lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
try {
    Assert-LocalItem $config
    Assert-LocalItem $key
    Assert-LocalItem $publicKey
    $hadConfig = Test-Path -LiteralPath $config
    $old = if ($hadConfig) { $encoding.GetString([IO.File]::ReadAllBytes($config)) } else { '' }
    if ($old.StartsWith([string][char]0xFEFF, [StringComparison]::Ordinal) -or $old.IndexOf([char]0) -ge 0) {
        throw 'SSH config encoding is unsupported. Review it manually.'
    }

    # Skip ambiguous configurations without invoking OpenSSH (Match exec can run commands).
    $hostDirectives = [regex]::Matches($old, '(?im)^[\t ]*Host(?:[\t ]*=[\t ]*|[\t ]+)([^\r\n]+)')
    foreach ($directive in $hostDirectives) {
        $patterns = (($directive.Groups[1].Value -split '#', 2)[0] -replace '"', '') -split '\s+'
        if ($patterns -contains $Alias) {
            $sameEntry = $old.Replace([string][char]13, '').Contains($entry)
            if ($sameEntry -and (Test-Path -LiteralPath $key) -and (Test-Path -LiteralPath $publicKey)) {
                Write-Host "Alias '$Alias' and its key files already match; no changes made."
                return
            }
            throw 'Alias already exists with a different configuration or missing key files. Review it manually.'
        }
    }
    if ($old -match '(?im)^[\t ]*(Include|Match)(?:[\t ]|=|$)') {
        throw 'SSH config uses Include or Match. Review the effective configuration and add the alias manually.'
    }
    if ((Test-Path -LiteralPath $key) -ne (Test-Path -LiteralPath $publicKey)) {
        throw 'Only one file of the SSH key pair exists. Review it manually.'
    }
    if ((Read-Host "Write SSH alias '$Alias' to your local configuration? [y/N]") -ne 'y') { return }
    if (-not (Test-Path -LiteralPath $key)) {
        $keygen = Find-Application 'ssh-keygen.exe'
        if (-not $keygen) { throw 'OpenSSH ssh-keygen.exe is missing.' }
        & $keygen.Source -t ed25519 -f $key -C $Alias -q
        if ($LASTEXITCODE -ne 0) { throw 'SSH key generation failed. Inspect the local key files before retrying.' }
    }
    if (-not ((Test-Path -LiteralPath $key -PathType Leaf) -and (Test-Path -LiteralPath $publicKey -PathType Leaf))) {
        throw 'SSH key pair is incomplete.'
    }

    Assert-LocalItem $config
    if ($hadConfig -ne (Test-Path -LiteralPath $config) -or
        ($hadConfig -and $old -cne $encoding.GetString([IO.File]::ReadAllBytes($config)))) {
        throw 'SSH config changed during setup. Existing configuration was preserved. Retry after reviewing it.'
    }
    $temporary = Join-Path $directory ('.gpu-workstation-config-' + [guid]::NewGuid().ToString('N'))
    try {
        [IO.File]::WriteAllText($temporary, $entry + $old, $encoding)
        if ($hadConfig) { [IO.File]::Replace($temporary, $config, "$temporary.bak") }
        else { [IO.File]::Move($temporary, $config) }
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
    }
    Write-Host "Alias '$Alias' saved locally. Share only the file '$keyName.pub' from your SSH directory."
    Write-Host 'Review the effective SSH settings and obtain the trusted host fingerprint before connecting manually.'
} finally {
    $lock.Dispose()
}
