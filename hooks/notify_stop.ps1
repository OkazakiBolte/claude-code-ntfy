$json = [Console]::In.ReadToEnd()

try {
    $data = $json | ConvertFrom-Json
    if ($data.stop_hook_active -eq $true) { exit 0 }
} catch {}

$topicFile = Join-Path $PSScriptRoot "ntfy_topic.txt"
if (-not (Test-Path $topicFile)) { exit 0 }
$topic = (Get-Content $topicFile -Raw).Trim()

$timeFile = "$env:TEMP\claude_last_prompt.txt"
$threshold = 60

if (Test-Path $timeFile) {
    try {
        $lastTimeStr = (Get-Content $timeFile -Raw).Trim()
        $lastTime = [DateTime]::FromFileTimeUtc([long]$lastTimeStr)
        $elapsed = ([DateTime]::UtcNow - $lastTime).TotalSeconds
        if ($elapsed -lt $threshold) { exit 0 }
    } catch {}
}

& "C:\Windows\System32\curl.exe" -s -X POST "https://ntfy.sh/$topic" `
    -H "Title: Claude Code" `
    -H "Priority: high" `
    -H "Tags: bell" `
    -d "Claude Code is waiting for your input"
