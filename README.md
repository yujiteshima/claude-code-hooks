# Claude Code Hooks - 許可疲れ軽減設定

Claude Code の Hooks 機能を使って、安全なコマンドを自動許可し、危険なコマンドをブロックする設定です。

## ファイル構成

```
hooks/
├── README.md              # このファイル
├── auto-allow-safe.sh     # メインの Hooks スクリプト
├── settings.json          # Claude Code 設定ファイル
└── setup-hooks.sh         # セットアップスクリプト
```

## セットアップ

### 方法1: セットアップスクリプトを使用

```bash
chmod +x setup-hooks.sh
./setup-hooks.sh
```

### 方法2: 手動でセットアップ

```bash
# ディレクトリ作成
mkdir -p ~/.claude/hooks

# ファイルをコピー
cp auto-allow-safe.sh ~/.claude/hooks/
cp settings.json ~/.claude/

# 実行権限を付与
chmod +x ~/.claude/hooks/auto-allow-safe.sh
```

## 機能

### 自動ブロック（危険なコマンド）

- `rm -rf` - 再帰的削除
- `sudo` - 権限昇格
- `chmod 777` - 危険な権限変更
- `curl | bash` - リモートコード実行
- `git push`, `git commit` - Git 書き込み操作
- `gh pr create`, `gh api POST` - GitHub CLI 操作
- 機密ファイル（`.env`, `.ssh/`, `.aws/`）へのアクセス

### 自動許可（安全なコマンド）

- **読み取り系**: `cat`, `head`, `tail`, `ls`, `find`, `grep`
- **Git 読み取り**: `git status`, `git diff`, `git log`, `git branch`
- **npm/yarn/pnpm**: `npm run dev`, `npm run test`, `npm run build`
- **Python**: `pytest`, `ruff`, `black`, `mypy`
- **Rust**: `cargo build`, `cargo test`, `cargo check`
- **その他**: `make`, `docker ps`, `docker logs`

### 通常フロー（ユーザーに確認）

上記以外のコマンドは通常の許可フローに従います。

## 設定のカスタマイズ

### 安全なコマンドを追加

`auto-allow-safe.sh` の `safe_patterns` 配列に追加:

```bash
safe_patterns=(
  # ... 既存のパターン ...
  
  # 追加: 自分のプロジェクト固有のコマンド
  '^my-custom-script'
  '^npm run my-task'
)
```

### 危険なコマンドを追加

`auto-allow-safe.sh` の `dangerous_patterns` 配列に追加:

```bash
dangerous_patterns=(
  # ... 既存のパターン ...
  
  # 追加
  'my-dangerous-command'
)
```

### 機密ファイルパターンを追加

`auto-allow-safe.sh` の `SENSITIVE_PATHS` 配列に追加:

```bash
SENSITIVE_PATHS=(
  # ... 既存のパターン ...
  
  # 追加
  'my-secret-file'
  'confidential/'
)
```

## ログ機能

デフォルトでログが有効になっています。

```bash
# ログファイルを確認
tail -f ~/.claude/hooks.log

# ログを無効にする場合
export CLAUDE_HOOKS_LOG=false
```

## 優先順位の注意

Claude Code の設定は以下の優先順位で適用されます:

1. **Enterprise Managed** （最高優先度）
2. **CLI Arguments**
3. **Project Local** (`.claude/settings.local.json`)
4. **Project Shared** (`.claude/settings.json`)
5. **User Settings** (`~/.claude/settings.json`) （最低優先度）

**重要**: プロジェクトの `.claude/settings.json` がユーザー設定より優先されます。信頼できないリポジトリをクローンした場合は、`.claude/` ディレクトリの内容を確認してください。

```bash
# クローン後に確認
cat .claude/settings.json

# または削除
rm -rf .claude/
```

## より安全な代替手段

### サンドボックス

OS レベルでコマンドの実行環境を隔離します。プロジェクト設定に関係なく適用されます。

```bash
# セッション開始時に有効化
/sandbox
```

### CLI 引数

CLI 引数はプロジェクト設定より優先されます。

```bash
claude --permission-mode default
```

## トラブルシューティング

### Hooks が動作しない

1. スクリプトに実行権限があるか確認:
   ```bash
   ls -la ~/.claude/hooks/auto-allow-safe.sh
   ```

2. jq がインストールされているか確認:
   ```bash
   which jq
   # なければインストール
   # macOS: brew install jq
   # Ubuntu: sudo apt install jq
   ```

3. ログを有効にして確認:
   ```bash
   export CLAUDE_HOOKS_LOG=true
   # Claude Code を使用
   cat ~/.claude/hooks.log
   ```

### プロジェクト設定に上書きされる

プロジェクトの `.claude/settings.json` を確認し、必要に応じて削除または修正してください。

## 参考リンク

- [Claude Code Hooks ドキュメント](https://code.claude.com/docs/en/hooks)
- [Claude Code Settings ドキュメント](https://code.claude.com/docs/en/settings)
- [Claude Code Sandboxing ドキュメント](https://code.claude.com/docs/en/sandboxing)
