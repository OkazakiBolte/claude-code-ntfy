$null = [Console]::In.ReadToEnd()
[DateTime]::UtcNow.ToFileTimeUtc() | Out-File -FilePath "$env:TEMP\claude_last_prompt.txt" -Encoding utf8 -NoNewline
