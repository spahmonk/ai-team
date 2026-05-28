$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

$PluginName = "ai-team"
$Marketplace = "github-direct"
$Repo = "spahmonk/ai-team"
$Version = "1.0.0"
$InstallDir = Join-Path $HOME ".copilot/installed-plugins/$Marketplace/$PluginName"
$SettingsPath = Join-Path $HOME ".copilot/settings.json"
$StagingRoot = Join-Path $HOME ".copilot/installer-staging/$PluginName"

Write-Output "⚙️  Installing $PluginName plugin..."

if (Test-Path $StagingRoot) {
  Remove-Item -Recurse -Force $StagingRoot
}
New-Item -ItemType Directory -Path $StagingRoot -Force | Out-Null

$StagingRepo = Join-Path $StagingRoot "repo"
if ((Get-Command gh -ErrorAction SilentlyContinue) -and (& gh auth status *> $null; $LASTEXITCODE -eq 0)) {
  & gh repo clone $Repo $StagingRepo -- --depth=1 --quiet
} elseif (Get-Command git -ErrorAction SilentlyContinue) {
  & git clone --depth=1 --quiet "https://github.com/$Repo.git" $StagingRepo
} else {
  $ArchivePath = Join-Path $StagingRoot "repo.zip"
  Invoke-WebRequest -Uri "https://github.com/$Repo/archive/refs/heads/master.zip" -OutFile $ArchivePath
  Expand-Archive -Path $ArchivePath -DestinationPath $StagingRoot -Force
  $Extracted = Get-ChildItem -Path $StagingRoot -Directory | Where-Object { $_.Name -like "$($Repo.Split('/')[1])-*" } | Select-Object -First 1
  if (-not $Extracted) {
    throw "Unable to extract plugin archive."
  }
  $StagingRepo = $Extracted.FullName
}

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Copy-Item -Path (Join-Path $StagingRepo "*") -Destination $InstallDir -Recurse -Force
Remove-Item -Recurse -Force $StagingRoot

Write-Output "   Downloaded to $InstallDir"

if (-not (Test-Path $SettingsPath)) {
  New-Item -ItemType Directory -Path (Split-Path -Parent $SettingsPath) -Force | Out-Null
  "{}" | Set-Content -Path $SettingsPath -Encoding utf8
}

$settings = $null
try {
  $raw = Get-Content -Raw -Path $SettingsPath
  if ([string]::IsNullOrWhiteSpace($raw)) {
    $settings = @{}
  } else {
    $settings = $raw | ConvertFrom-Json -AsHashtable
  }
} catch {
  $settings = @{}
}

if (-not $settings.ContainsKey("installed_plugins")) {
  $settings["installed_plugins"] = @()
}

$settings["installed_plugins"] = @(
  @($settings["installed_plugins"]) |
    Where-Object { -not (($_["name"] -eq $PluginName) -and ($_["marketplace"] -eq $Marketplace)) }
)

$settings["installed_plugins"] += @{
  name = $PluginName
  marketplace = $Marketplace
  version = $Version
  installed_at = [DateTime]::UtcNow.ToString("o")
  enabled = $true
  cache_path = $InstallDir
}

if (-not $settings.ContainsKey("enabledPlugins")) {
  $settings["enabledPlugins"] = @{}
}
$settings["enabledPlugins"]["$PluginName@$Marketplace"] = $true

$settings | ConvertTo-Json -Depth 10 | Set-Content -Path $SettingsPath -Encoding utf8
Write-Output "   Registered in settings.json"

Write-Output ""
Write-Output "Python/runtime prerequisites:"
$pythonCmd = Get-Command python3 -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
  $pythonCmd = Get-Command python -ErrorAction SilentlyContinue
}

if ($pythonCmd) {
  $pythonExec = if (-not [string]::IsNullOrWhiteSpace($pythonCmd.Path)) { $pythonCmd.Path } else { $pythonCmd.Name }
  $pythonVersion = & $pythonExec -c "import sys; print(sys.version.split()[0])"
  Write-Output "   ✅ Python detected: $pythonVersion"
  & $pythonExec -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)" *> $null
  if ($LASTEXITCODE -ne 0) {
    Write-Output "   ⚠️  Python 3.10+ is recommended for ai-team runtime features."
  }

  $originalPyPath = $env:PYTHONPATH
  $separator = [IO.Path]::PathSeparator
  if ([string]::IsNullOrEmpty($originalPyPath)) {
    $env:PYTHONPATH = $InstallDir
  } else {
    $env:PYTHONPATH = "$InstallDir$separator$originalPyPath"
  }
  & $pythonExec -m runtime.ai_team_core.cli --help *> $null
  if ($LASTEXITCODE -eq 0) {
    Write-Output "   ✅ runtime module import check passed (runtime.ai_team_core.cli)."
  } else {
    Write-Output "   ⚠️  Could not import runtime.ai_team_core.cli. Reinstall plugin and verify Python path."
  }
  $env:PYTHONPATH = $originalPyPath
} else {
  Write-Output "   ⚠️  Python not found."
  Write-Output "      Install Python 3.10+ and ensure python/python3 is available in PATH."
}

Write-Output ""
Write-Output "✅  ai-team plugin installed!"
Write-Output "   Restart Copilot CLI, then run:"
Write-Output "     skill init-project"
