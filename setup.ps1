#Requires -Version 5.1
param(
    [Parameter(Mandatory=$false)]
    [string]$NtfyTopic
)

$ErrorActionPreference = "Stop"

Write-Host "Claude Code ntfy Notification Setup" -ForegroundColor Cyan
Write-Host "====================================`n"

if (-not $NtfyTopic) {
    $NtfyTopic = Read-Host "Enter your ntfy topic name (e.g., my-claude-notifications)"
}
if (-not $NtfyTopic) {
    Write-Error "ntfy topic name is required."
    exit 1
}

$ClaudeDir = "$env:USERPROFILE\.claude"
$ScriptDir = $PSScriptRoot

if (-not (Test-Path $ClaudeDir)) {
    New-Item -ItemType Directory -Path $ClaudeDir | Out-Null
    Write-Host "Created $ClaudeDir"
}

Write-Host "Copying hook scripts..."
Copy-Item "$ScriptDir\hooks\notify_permission.ps1" "$ClaudeDir\notify_permission.ps1" -Force
Copy-Item "$ScriptDir\hooks\record_prompt_time.ps1" "$ClaudeDir\record_prompt_time.ps1" -Force
Copy-Item "$ScriptDir\hooks\notify_stop.ps1" "$ClaudeDir\notify_stop.ps1" -Force

$NtfyTopic | Out-File -FilePath "$ClaudeDir\ntfy_topic.txt" -Encoding utf8 -NoNewline
Write-Host "ntfy topic saved: $NtfyTopic"

$settingsPath = "$ClaudeDir\settings.json"
if (Test-Path $settingsPath) {
    $settings = [System.IO.File]::ReadAllText($settingsPath) | ConvertFrom-Json
} else {
    $settings = [PSCustomObject]@{}
}

$hooksDef = [PSCustomObject]@{
    PermissionRequest = @(
        [PSCustomObject]@{
            hooks = @(
                [PSCustomObject]@{
                    type    = "command"
                    command = "powershell.exe -NonInteractive -NoProfile -File `"$ClaudeDir\notify_permission.ps1`""
                }
            )
        }
    )
    UserPromptSubmit  = @(
        [PSCustomObject]@{
            hooks = @(
                [PSCustomObject]@{
                    type    = "command"
                    command = "powershell.exe -NonInteractive -NoProfile -File `"$ClaudeDir\record_prompt_time.ps1`""
                }
            )
        }
    )
    Stop              = @(
        [PSCustomObject]@{
            hooks = @(
                [PSCustomObject]@{
                    type    = "command"
                    command = "powershell.exe -NonInteractive -NoProfile -File `"$ClaudeDir\notify_stop.ps1`""
                }
            )
        }
    )
}

if ($settings.PSObject.Properties['hooks']) {
    foreach ($prop in $hooksDef.PSObject.Properties) {
        $settings.hooks | Add-Member -MemberType NoteProperty -Name $prop.Name -Value $prop.Value -Force
    }
} else {
    $settings | Add-Member -MemberType NoteProperty -Name "hooks" -Value $hooksDef
}

$json = $settings | ConvertTo-Json -Depth 10
[System.IO.File]::WriteAllText($settingsPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Settings updated: $settingsPath"

Write-Host "`n[Test] Sending a test notification to ntfy..."
$result = & "C:\Windows\System32\curl.exe" -s -o NUL -w "%{http_code}" `
    -X POST "https://ntfy.sh/$NtfyTopic" `
    -H "Title: Claude Code" `
    -H "Tags: white_check_mark" `
    -d "Setup complete! Claude Code notifications are ready."
if ($result -eq "200") {
    Write-Host "Test notification sent successfully." -ForegroundColor Green
} else {
    Write-Host "Warning: Test notification failed (HTTP $result). Check your topic name." -ForegroundColor Yellow
}

Write-Host "`nSetup complete! Restart Claude Code to apply the changes." -ForegroundColor Green
