# Claude Code Instructions

このリポジトリは、Claude Code の hooks を使って ntfy でプッシュ通知を送る Windows 向けセットアップです。

## セットアップ

ユーザーにセットアップを依頼されたら以下を実行してください。

### 1. ntfy トピックの確認

`~/.claude/ntfy_topic.txt` が存在するか確認します。

```powershell
Test-Path "$env:USERPROFILE\.claude\ntfy_topic.txt"
```

存在しない場合はユーザーに ntfy トピック名を聞いてください。

### 2. setup.ps1 の実行

```powershell
.\setup.ps1 -NtfyTopic "<ユーザーが答えたトピック名>"
```

これにより以下が自動的に行われます:
- `hooks/*.ps1` を `~/.claude/` にコピー
- `~/.claude/ntfy_topic.txt` にトピック名を保存
- `~/.claude/settings.json` の `hooks` セクションを追加・更新
- テスト通知を送信

### 3. Claude Code の再起動を案内

設定反映のために Claude Code の再起動をユーザーに伝えてください。

## 動作確認

ユーザーに動作確認を依頼されたら、以下の4つのテストをすべて実行してください。

### テスト 1: PermissionRequest フック（権限確認通知）

```powershell
echo '{"tool_name":"Bash"}' | powershell.exe -NonInteractive -NoProfile -File "$env:USERPROFILE\.claude\notify_permission.ps1"
```

**期待する結果**: ntfy から JSON レスポンスが返り、スマートフォンに "Permission required: Bash" の urgent 通知が届く。

### テスト 2: UserPromptSubmit フック（タイムスタンプ記録）

```powershell
echo '{}' | powershell.exe -NonInteractive -NoProfile -File "$env:USERPROFILE\.claude\record_prompt_time.ps1"
cat "$env:TEMP\claude_last_prompt.txt"
```

**期待する結果**: 数字（Windows ファイル時刻）が出力される。

### テスト 3: Stop フック — 抑制される場合（60 秒以内）

テスト 2 の直後に実行します。

```powershell
echo '{"stop_hook_active":false}' | powershell.exe -NonInteractive -NoProfile -File "$env:USERPROFILE\.claude\notify_stop.ps1"
```

**期待する結果**: 何も出力されない（60 秒以内なので通知を抑制）。

### テスト 4: Stop フック — 通知される場合（アイドル状態の模擬）

```powershell
([DateTime]::UtcNow.AddMinutes(-2).ToFileTimeUtc()) | Out-File -FilePath "$env:TEMP\claude_last_prompt.txt" -Encoding utf8 -NoNewline
echo '{"stop_hook_active":false}' | powershell.exe -NonInteractive -NoProfile -File "$env:USERPROFILE\.claude\notify_stop.ps1"
```

**期待する結果**: ntfy から JSON レスポンスが返り、スマートフォンに "Claude Code is waiting for your input" の通知が届く。

## フックの仕組み

| hooks イベント | スクリプト | 動作 |
|--------------|-----------|------|
| `PermissionRequest` | `notify_permission.ps1` | stdin の JSON から `tool_name` を読み取り、urgent 通知を送信 |
| `UserPromptSubmit` | `record_prompt_time.ps1` | `%TEMP%\claude_last_prompt.txt` に現在の UTC 時刻を記録 |
| `Stop` | `notify_stop.ps1` | 最終操作から 60 秒以上経過していれば通知。`stop_hook_active` チェックで無限ループを防止 |

## 重要な注意点

- すべてのスクリプトは `[Console]::In.ReadToEnd()` で stdin を消費してから処理する（消費しないとフックが正常終了しない）
- `curl.exe` はフルパス `C:\Windows\System32\curl.exe` を使う（PATH の違いによる失敗を防ぐ）
- コンパクション後も `Stop` フックが通知を担保する（`PermissionRequest` はセッション内で既承認のツールには発火しないため）
- テスト実行には Bash ツールでなく PowerShell ツールか `powershell.exe` 経由の Bash を使う
