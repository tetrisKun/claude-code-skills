# Windows Notifier for Claude Code
# Sends native Windows notifications when Claude Code events occur

param(
    [Alias("t")]
    [string]$Title = "Claude Code",

    [Alias("m")]
    [string]$Message = "",

    [Alias("s")]
    [string]$Sound = "Notification.Default",

    [string]$Subtitle = "",

    [switch]$NoSound,

    [Alias("h")]
    [switch]$Help
)

# Show help message
if ($Help) {
    Write-Host "Usage: notify.ps1 [OPTIONS]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -Title, -t          Notification title (default: 'Claude Code')"
    Write-Host "  -Message, -m        Notification message (required)"
    Write-Host "  -Sound, -s          Sound name (default: 'Notification.Default')"
    Write-Host "  -Subtitle           Notification subtitle"
    Write-Host "  -NoSound            Disable sound"
    Write-Host "  -Help, -h           Show this help message"
    Write-Host ""
    Write-Host "Available sounds:"
    Write-Host "  Notification.Default       Default notification sound"
    Write-Host "  Notification.IM            Instant message sound"
    Write-Host "  Notification.Mail          Mail notification"
    Write-Host "  Notification.Reminder      Reminder sound"
    Write-Host "  Notification.SMS           SMS notification"
    Write-Host "  Notification.Looping.Alarm Alarm sound"
    Write-Host "  Notification.Looping.Call  Call sound"
    Write-Host "  ms-winsoundevent:Notification.Default  System default"
    exit 0
}

# Read from stdin if message is empty (for hook integration)
if ([string]::IsNullOrEmpty($Message)) {
    try {
        $stdinData = $input | Out-String
        if (![string]::IsNullOrEmpty($stdinData)) {
            $Message = "Task completed"
        }
    } catch {
        # Ignore stdin errors
    }
}

# Validate message
if ([string]::IsNullOrEmpty($Message)) {
    $Message = "Notification"
}

# Combine title and subtitle
$displayTitle = $Title
if (![string]::IsNullOrEmpty($Subtitle)) {
    $displayTitle = "$Title - $Subtitle"
}

# Function to send toast notification (Windows 10+)
function Send-ToastNotification {
    param(
        [string]$Title,
        [string]$Message,
        [string]$Sound
    )

    # Load required assemblies
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null

    # Define app ID (can be any string for PowerShell notifications)
    $AppId = 'ClaudeCode'

    # Build toast XML
    # Add ms-winsoundevent: prefix if not already present
    $soundUri = if ($Sound -notmatch '^ms-winsoundevent:') { "ms-winsoundevent:$Sound" } else { $Sound }
    $soundAttribute = if ($NoSound) { 'silent="true"' } else { "src='$soundUri'" }

    $toastXml = @"
<toast>
    <visual>
        <binding template="ToastGeneric">
            <text>$([System.Security.SecurityElement]::Escape($Title))</text>
            <text>$([System.Security.SecurityElement]::Escape($Message))</text>
        </binding>
    </visual>
    <audio $soundAttribute />
</toast>
"@

    try {
        # Create XML document
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml($toastXml)

        # Create toast notification
        $toast = [Windows.UI.Notifications.ToastNotification]::new($xml)

        # Show notification
        $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId)
        $notifier.Show($toast)

        return $true
    } catch {
        return $false
    }
}

# Function to send balloon tip notification (fallback for older Windows)
function Send-BalloonNotification {
    param(
        [string]$Title,
        [string]$Message
    )

    Add-Type -AssemblyName System.Windows.Forms

    $notification = New-Object System.Windows.Forms.NotifyIcon
    $notification.Icon = [System.Drawing.SystemIcons]::Information
    $notification.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
    $notification.BalloonTipTitle = $Title
    $notification.BalloonTipText = $Message
    $notification.Visible = $true

    $notification.ShowBalloonTip(10000)

    # Play sound if not disabled
    if (!$NoSound) {
        try {
            $soundPlayer = New-Object System.Media.SoundPlayer
            $soundPlayer.SoundLocation = "$env:SystemRoot\Media\Windows Notify.wav"
            $soundPlayer.Play()
        } catch {
            # Ignore sound errors
        }
    }

    # Keep notification visible longer to ensure it displays
    Start-Sleep -Seconds 2
    $notification.Dispose()
}

# Use balloon notification (more reliable on some systems)
# Toast notifications may be blocked by Windows notification settings
try {
    Send-BalloonNotification -Title $displayTitle -Message $Message
} catch {
    # Fallback: try toast notification
    try {
        $success = Send-ToastNotification -Title $displayTitle -Message $Message -Sound $Sound
        if (!$success) {
            throw "Toast notification failed"
        }
    } catch {
        # Last resort: write to console
        Write-Host "[$displayTitle] $Message"
    }
}
