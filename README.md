# claude-code-ntfy

[Claude Code](https://claude.ai/code) が権限確認や入力待ちになったときに [ntfy](https://ntfy.sh) でスマートフォンにプッシュ通知を送る Windows 向けセットアップです。

Claude Code away from keyboard? This sends push notifications via [ntfy](https://ntfy.sh) when Claude Code needs your attention on Windows.

## 通知のタイミング / When notifications fire

| イベント | 内容 | 優先度 |
|---------|------|--------|
| PermissionRequest | ツール実行の権限確認ダイアログが表示されたとき | 🔴 urgent |
| Stop | Claude が応答を終えて入力待ちになったとき（最終操作から 60 秒以上経過した場合のみ） | 🔔 high |

> **コンパクション後も動作します**: `PermissionRequest` はセッション内で既承認のツールには発火しないため、`Stop` フックを併用することでコンパクション後も通知を受け取れます。

## 必要なもの / Prerequisites

- Windows 10 / 11
- [Claude Code](https://claude.ai/code) インストール済み
- スマートフォンに [ntfy](https://ntfy.sh) アプリをインストール済み
- `C:\Windows\System32\curl.exe`（Windows 10 1803 以降は標準搭載）

## セットアップ / Setup

### 1. ntfy トピックを作成

ntfy アプリを開き、任意のトピック名を購読します（例: `my-claude-alerts`）。  
トピック名は URL に使われるため、**推測されにくいユニークな名前**にしてください。

### 2. このリポジトリをクローン

```powershell
git clone https://github.com/OkazakiBolte/claude-code-ntfy.git
cd claude-code-ntfy
```

### 3. セットアップスクリプトを実行

```powershell
.\setup.ps1
```

トピック名の入力を求められます。または引数で渡すこともできます:

```powershell
.\setup.ps1 -NtfyTopic "your-unique-topic-name"
```

スクリプトは以下を自動で行います:
- フックスクリプト 3 本を `~\.claude\` にコピー
- `~\.claude\ntfy_topic.txt` にトピック名を保存
- `~\.claude\settings.json` にフック設定を追記
- テスト通知を送信

### 4. Claude Code を再起動

設定を反映させるために Claude Code を再起動してください。

## 手動セットアップ / Manual setup

自動スクリプトを使わない場合:

1. `hooks\` 内の 3 つの `.ps1` ファイルを `%USERPROFILE%\.claude\` にコピー
2. `%USERPROFILE%\.claude\ntfy_topic.txt` を作成してトピック名を記入（改行なし）
3. `%USERPROFILE%\.claude\settings.json` の `hooks` セクションに以下を追加:

```json
{
  "hooks": {
    "PermissionRequest": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NonInteractive -NoProfile -File \"%USERPROFILE%\\.claude\\notify_permission.ps1\""
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NonInteractive -NoProfile -File \"%USERPROFILE%\\.claude\\record_prompt_time.ps1\""
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NonInteractive -NoProfile -File \"%USERPROFILE%\\.claude\\notify_stop.ps1\""
          }
        ]
      }
    ]
  }
}
```

> `%USERPROFILE%` は実際のパス（例: `C:\Users\yourname`）に置き換えてください。

## 仕組み / How it works

```
PermissionRequest  →  notify_permission.ps1  →  ntfy (urgent)
                         ↳ stdin の JSON から tool_name を読み取って通知

UserPromptSubmit   →  record_prompt_time.ps1
                         ↳ %TEMP%\claude_last_prompt.txt に現在時刻を記録

Stop               →  notify_stop.ps1        →  ntfy (high) ※条件付き
                         ↳ 最終操作から 60 秒以上経過していれば通知
                         ↳ stop_hook_active の無限ループを防止
```

## 閾値の変更 / Adjusting the idle threshold

`Stop` フックが通知を送るまでのアイドル時間（デフォルト: 60 秒）を変更するには、`~\.claude\notify_stop.ps1` の以下の行を編集してください:

```powershell
$threshold = 60  # seconds
```

## アンインストール / Uninstall

1. `~\.claude\settings.json` から `hooks` セクションを削除
2. `~\.claude\` 内の `notify_permission.ps1`, `record_prompt_time.ps1`, `notify_stop.ps1`, `ntfy_topic.txt` を削除

## License

MIT
