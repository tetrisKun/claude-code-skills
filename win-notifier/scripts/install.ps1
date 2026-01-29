# Windows Notifier Installation Script for Claude Code Hooks
# Automatically configures hooks in Claude Code settings

param(
    [Parameter(Position=0)]
    [ValidateSet("install", "uninstall", "status", "test", "help")]
    [string]$Command = "install",

    [string]$StopSound = "Notification.Default",
    [string]$PermissionSound = "Notification.IM",
    [string]$ElicitationSound = "Notification.Reminder"
)

# Script paths
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$NotifyScript = Join-Path $ScriptDir "notify.ps1"
$ClaudeSettingsDir = Join-Path $env:USERPROFILE ".claude"
$ClaudeSettingsFile = Join-Path $ClaudeSettingsDir "settings.json"

# Colors for output
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Blue
}

function Write-Success {
    param([string]$Message)
    Write-Host "[SUCCESS] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Ensure settings directory exists
function Ensure-SettingsDir {
    if (!(Test-Path $ClaudeSettingsDir)) {
        Write-Info "Creating Claude settings directory..."
        New-Item -ItemType Directory -Path $ClaudeSettingsDir -Force | Out-Null
    }
}

# Ensure settings file exists
function Ensure-SettingsFile {
    if (!(Test-Path $ClaudeSettingsFile)) {
        Write-Info "Creating new settings file..."
        "{}" | Out-File -FilePath $ClaudeSettingsFile -Encoding UTF8
    }
}

# Backup existing settings
function Backup-Settings {
    if (Test-Path $ClaudeSettingsFile) {
        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $backupFile = "$ClaudeSettingsFile.backup.$timestamp"
        Copy-Item $ClaudeSettingsFile $backupFile
        Write-Info "Backed up existing settings to: $backupFile"
    }
}

# Generate hooks configuration
function Get-HooksConfig {
    param(
        [string]$StopSound,
        [string]$PermissionSound,
        [string]$ElicitationSound
    )

    $escapedNotifyScript = $NotifyScript -replace '\\', '\\'

    return @{
        "Stop" = @(
            @{
                "hooks" = @(
                    @{
                        "type" = "command"
                        "command" = "powershell.exe -ExecutionPolicy Bypass -File `"$NotifyScript`" -Message `"Task completed`" -Sound $StopSound"
                    }
                )
            }
        )
        "PermissionRequest" = @(
            @{
                "hooks" = @(
                    @{
                        "type" = "command"
                        "command" = "powershell.exe -ExecutionPolicy Bypass -File `"$NotifyScript`" -Message `"Permission needed`" -Sound $PermissionSound"
                    }
                )
            }
        )
        "Notification" = @(
            @{
                "matcher" = "elicitation_dialog"
                "hooks" = @(
                    @{
                        "type" = "command"
                        "command" = "powershell.exe -ExecutionPolicy Bypass -File `"$NotifyScript`" -Message `"Input needed for MCP tool`" -Sound $ElicitationSound"
                    }
                )
            }
        )
    }
}

# Install hooks
function Install-Hooks {
    param(
        [string]$StopSound,
        [string]$PermissionSound,
        [string]$ElicitationSound
    )

    Write-Info "Installing Windows Notifier hooks..."

    # Read current settings
    $currentSettings = Get-Content $ClaudeSettingsFile -Raw | ConvertFrom-Json

    # Generate new hooks config
    $hooksConfig = Get-HooksConfig -StopSound $StopSound -PermissionSound $PermissionSound -ElicitationSound $ElicitationSound

    # Add or merge hooks
    if ($null -eq $currentSettings.hooks) {
        $currentSettings | Add-Member -MemberType NoteProperty -Name "hooks" -Value $hooksConfig
    } else {
        # Merge with existing hooks
        Write-Info "Merging with existing hooks configuration..."
        foreach ($key in $hooksConfig.Keys) {
            if ($currentSettings.hooks.PSObject.Properties.Name -contains $key) {
                $currentSettings.hooks.PSObject.Properties.Remove($key)
            }
            $currentSettings.hooks | Add-Member -MemberType NoteProperty -Name $key -Value $hooksConfig[$key]
        }
    }

    # Save settings
    $currentSettings | ConvertTo-Json -Depth 10 | Out-File -FilePath $ClaudeSettingsFile -Encoding UTF8

    Write-Success "Hooks installed successfully!"
}

# Uninstall hooks
function Uninstall-Hooks {
    Write-Info "Uninstalling Windows Notifier hooks..."

    if (!(Test-Path $ClaudeSettingsFile)) {
        Write-Warning "Settings file not found. Nothing to uninstall."
        return
    }

    # Read current settings
    $currentSettings = Get-Content $ClaudeSettingsFile -Raw | ConvertFrom-Json

    if ($null -eq $currentSettings.hooks) {
        Write-Warning "No hooks configured."
        return
    }

    # Remove hooks that contain notify.ps1
    $hooksToRemove = @("Stop", "PermissionRequest", "Notification")

    foreach ($hookType in $hooksToRemove) {
        if ($null -ne $currentSettings.hooks.$hookType) {
            $filteredHooks = $currentSettings.hooks.$hookType | Where-Object {
                $_.hooks | Where-Object { $_.command -notlike "*notify.ps1*" }
            }

            if ($filteredHooks.Count -eq 0) {
                $currentSettings.hooks.PSObject.Properties.Remove($hookType)
            } else {
                $currentSettings.hooks.$hookType = $filteredHooks
            }
        }
    }

    # Remove hooks property if empty
    if ($currentSettings.hooks.PSObject.Properties.Count -eq 0) {
        $currentSettings.PSObject.Properties.Remove("hooks")
    }

    # Save settings
    $currentSettings | ConvertTo-Json -Depth 10 | Out-File -FilePath $ClaudeSettingsFile -Encoding UTF8

    Write-Success "Hooks uninstalled successfully!"
}

# Show status
function Show-Status {
    Write-Info "Current hooks status:"
    Write-Host ""

    if (!(Test-Path $ClaudeSettingsFile)) {
        Write-Warning "Settings file not found: $ClaudeSettingsFile"
        return
    }

    $currentSettings = Get-Content $ClaudeSettingsFile -Raw | ConvertFrom-Json

    if ($null -eq $currentSettings.hooks) {
        Write-Host "No hooks configured."
    } else {
        $currentSettings.hooks | ConvertTo-Json -Depth 10
    }
}

# Test notification
function Test-Notification {
    Write-Info "Testing notification..."
    & powershell.exe -ExecutionPolicy Bypass -File $NotifyScript -Message "Windows Notifier installed successfully!" -Sound "Notification.Default"
    Write-Success "If you saw a notification, the installation is working!"
}

# Show help
function Show-Help {
    Write-Host "Windows Notifier Installation Script for Claude Code"
    Write-Host ""
    Write-Host "Usage: install.ps1 [COMMAND] [OPTIONS]"
    Write-Host ""
    Write-Host "Commands:"
    Write-Host "  install     Install hooks to Claude Code settings (default)"
    Write-Host "  uninstall   Remove hooks from Claude Code settings"
    Write-Host "  status      Show current hooks configuration"
    Write-Host "  test        Test notification functionality"
    Write-Host "  help        Show this help message"
    Write-Host ""
    Write-Host "Options for install:"
    Write-Host "  -StopSound SOUND           Sound for task completion (default: Notification.Default)"
    Write-Host "  -PermissionSound SOUND     Sound for permission prompt (default: Notification.IM)"
    Write-Host "  -ElicitationSound SOUND    Sound for MCP elicitation (default: Notification.Reminder)"
    Write-Host ""
    Write-Host "Available sounds:"
    Write-Host "  Notification.Default, Notification.IM, Notification.Mail,"
    Write-Host "  Notification.Reminder, Notification.SMS, Notification.Looping.Alarm"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\install.ps1 install"
    Write-Host "  .\install.ps1 install -StopSound Notification.Mail -PermissionSound Notification.IM"
    Write-Host "  .\install.ps1 uninstall"
    Write-Host "  .\install.ps1 status"
}

# Main execution
switch ($Command) {
    "install" {
        Ensure-SettingsDir
        Ensure-SettingsFile
        Backup-Settings
        Install-Hooks -StopSound $StopSound -PermissionSound $PermissionSound -ElicitationSound $ElicitationSound
        Test-Notification
        Write-Host ""
        Write-Info "Restart Claude Code for changes to take effect."
    }
    "uninstall" {
        Backup-Settings
        Uninstall-Hooks
    }
    "status" {
        Show-Status
    }
    "test" {
        Test-Notification
    }
    "help" {
        Show-Help
    }
}
