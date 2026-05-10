$json = [Console]::In.ReadToEnd()

$topicFile = Join-Path $PSScriptRoot "ntfy_topic.txt"
if (-not (Test-Path $topicFile)) { exit 0 }
$topic = (Get-Content $topicFile -Raw).Trim()

try {
    $data = $json | ConvertFrom-Json
    $tool = $data.tool_name
    $body = if ($tool) { "Permission required: $tool" } else { "Claude Code needs your approval" }
} catch {
    $body = "Claude Code needs your approval"
}

& "C:\Windows\System32\curl.exe" -s -X POST "https://ntfy.sh/$topic" `
    -H "Title: Claude Code" `
    -H "Priority: urgent" `
    -H "Tags: rotating_light" `
    -d $body
