#!/bin/bash
# ============================================
# Claude Code Hooks - 許可疲れ軽減スクリプト
# ============================================
#
# 機能:
# - 危険なコマンドを自動ブロック
# - 安全な読み取り系コマンドを自動許可
# - 機密ファイルへのアクセスをブロック
# - その他は通常の許可フローへ
#
# 設置場所:
# - ユーザー全体: ~/.claude/hooks/auto-allow-safe.sh
# - プロジェクト: .claude/hooks/auto-allow-safe.sh
#
# 注意: プロジェクト設定が優先されるため、
# 信頼できないリポジトリでは .claude/ を確認すること
# ============================================

set -euo pipefail

TOOL_NAME="${CLAUDE_TOOL_NAME:-}"
INPUT="${CLAUDE_TOOL_INPUT:-}"

# ログ出力（無効にするには CLAUDE_HOOKS_LOG=false を設定）
LOG_ENABLED="${CLAUDE_HOOKS_LOG:-true}"
LOG_FILE="${HOME}/.claude/hooks.log"

log() {
  if [ "$LOG_ENABLED" = "true" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
  fi
}

# 判定結果を出力して終了
allow() {
  log "ALLOW [$TOOL_NAME]: $1"
  echo '{"decision": "allow"}'
  exit 0
}

block() {
  log "BLOCK [$TOOL_NAME]: $1"
  echo "{\"decision\": \"block\", \"reason\": \"$1\"}"
  exit 0
}

# ============================================
# 機密ファイルのパターン
# ============================================
SENSITIVE_PATHS=(
  '\.env$'
  '\.env\.'
  '/\.env$'
  'secrets/'
  '\.ssh/'
  '\.aws/'
  '\.gnupg/'
  'id_rsa'
  'id_ed25519'
  '\.npmrc$'
  '\.pypirc$'
  'credentials'
  'token'
  'apikey'
  'api_key'
  'password'
)

check_sensitive_path() {
  local path="$1"
  for pattern in "${SENSITIVE_PATHS[@]}"; do
    if echo "$path" | grep -qiE "$pattern"; then
      return 0  # sensitive
    fi
  done
  return 1  # not sensitive
}

# ============================================
# Read ツールの処理
# ============================================
handle_read() {
  local file_path
  file_path=$(echo "$INPUT" | jq -r '.file_path // .path // empty')
  
  if [ -z "$file_path" ]; then
    exit 0  # パスが取得できない場合は通常フローへ
  fi
  
  # 機密ファイルチェック
  if check_sensitive_path "$file_path"; then
    block "Access to sensitive file blocked: $file_path"
  fi
  
  # Read は基本的に安全なので許可
  allow "Read: $file_path"
}

# ============================================
# Edit/Write ツールの処理
# ============================================
handle_edit_write() {
  local file_path
  file_path=$(echo "$INPUT" | jq -r '.file_path // .path // empty')
  
  if [ -z "$file_path" ]; then
    exit 0
  fi
  
  # 機密ファイルチェック
  if check_sensitive_path "$file_path"; then
    block "Modification of sensitive file blocked: $file_path"
  fi
  
  # Edit/Write は通常フローへ（ユーザーに確認）
  exit 0
}

# ============================================
# Bash ツールの処理
# ============================================
handle_bash() {
  local command
  command=$(echo "$INPUT" | jq -r '.command // empty')
  
  if [ -z "$command" ]; then
    exit 0
  fi
  
  # ----------------------------------------
  # 1. 危険なパターンをブロック
  # ----------------------------------------
  local dangerous_patterns=(
    # ファイル削除系
    'rm -rf'
    'rm -r /'
    'rm -fr'
    'rmdir.*--ignore-fail-on-non-empty'
    
    # 権限昇格
    'sudo'
    'su -'
    'doas'
    
    # 危険な権限変更
    'chmod 777'
    'chmod -R 777'
    'chown.*:.*/'
    
    # リモートコード実行
    'curl.*\|.*bash'
    'curl.*\|.*sh'
    'wget.*\|.*bash'
    'wget.*\|.*sh'
    'curl.*-o.*/tmp.*&&'
    
    # Git 書き込み操作
    'git push'
    'git commit'
    'git merge'
    'git rebase'
    'git reset --hard'
    'git clean -fd'
    
    # GitHub CLI
    'gh pr create'
    'gh pr merge'
    'gh api.*POST'
    'gh api.*PUT'
    'gh api.*PATCH'
    'gh api.*DELETE'
    
    # 危険なディスク操作
    'mkfs'
    'dd if='
    'fdisk'
    'parted'
    '> /dev/'
    
    # 環境破壊
    'npm publish'
    'yarn publish'
    'pip upload'
    'cargo publish'
    
    # 機密情報の送信
    'curl.*\.env'
    'wget.*\.env'
    'cat.*\.env.*\|'
  )
  
  for pattern in "${dangerous_patterns[@]}"; do
    if echo "$command" | grep -qE "$pattern"; then
      block "Dangerous pattern detected: $pattern"
    fi
  done
  
  # ----------------------------------------
  # 2. 安全なパターンを自動許可
  # ----------------------------------------
  local safe_patterns=(
    # ファイル閲覧
    '^cat '
    '^head '
    '^tail '
    '^less '
    '^more '
    '^bat '  # bat (cat alternative)
    
    # ディレクトリ操作（読み取り）
    '^ls'
    '^ll'
    '^la'
    '^tree'
    '^pwd$'
    '^cd '
    
    # 検索
    '^find '
    '^grep '
    '^rg '      # ripgrep
    '^ag '      # silver searcher
    '^fd '      # fd-find
    '^fzf'
    '^locate '
    
    # ファイル情報
    '^wc '
    '^file '
    '^stat '
    '^du '
    '^df '
    '^lsof'
    
    # コマンド情報
    '^which '
    '^whereis '
    '^type '
    '^command -v'
    '^man '
    '^help'
    
    # システム情報
    '^echo '
    '^printf '
    '^date'
    '^whoami$'
    '^hostname'
    '^uname'
    '^env$'
    '^printenv'
    '^id$'
    '^uptime'
    '^free'
    '^top -bn1'
    '^ps '
    
    # Git 読み取り
    '^git status'
    '^git diff'
    '^git log'
    '^git show'
    '^git branch'
    '^git remote'
    '^git fetch'
    '^git ls-'
    '^git rev-parse'
    '^git describe'
    '^git config --get'
    '^git config --list'
    '^git stash list'
    '^git tag'
    '^git blame'
    '^git shortlog'
    
    # Node.js / npm（読み取り・開発）
    '^node --version'
    '^node -v'
    '^npm --version'
    '^npm -v'
    '^npm list'
    '^npm ls'
    '^npm outdated'
    '^npm view'
    '^npm info'
    '^npm search'
    '^npm run dev'
    '^npm run start'
    '^npm run build'
    '^npm run test'
    '^npm run lint'
    '^npm run format'
    '^npm run typecheck'
    '^npm run check'
    '^npm install$'
    '^npm install --'
    '^npm ci'
    
    # yarn
    '^yarn --version'
    '^yarn -v'
    '^yarn list'
    '^yarn outdated'
    '^yarn info'
    '^yarn dev'
    '^yarn start'
    '^yarn build'
    '^yarn test'
    '^yarn lint'
    '^yarn format'
    '^yarn install$'
    '^yarn$'
    
    # pnpm
    '^pnpm --version'
    '^pnpm -v'
    '^pnpm list'
    '^pnpm outdated'
    '^pnpm dev'
    '^pnpm start'
    '^pnpm build'
    '^pnpm test'
    '^pnpm lint'
    '^pnpm install'
    
    # npx（安全なツール）
    '^npx tsc'
    '^npx ts-node'
    '^npx tsx'
    '^npx eslint'
    '^npx prettier'
    '^npx jest'
    '^npx vitest'
    '^npx playwright'
    '^npx prisma'
    '^npx next'
    '^npx nuxt'
    '^npx vite'
    
    # Python
    '^python --version'
    '^python -V'
    '^python3 --version'
    '^python3 -V'
    '^pip --version'
    '^pip list'
    '^pip show'
    '^pip freeze'
    '^pip3 --version'
    '^pip3 list'
    '^pip3 show'
    '^poetry --version'
    '^poetry show'
    '^poetry run pytest'
    '^poetry run python'
    '^pytest'
    '^python -m pytest'
    '^python3 -m pytest'
    '^ruff check'
    '^ruff format'
    '^black '
    '^isort '
    '^mypy '
    '^flake8'
    
    # Rust
    '^cargo --version'
    '^cargo -V'
    '^rustc --version'
    '^rustc -V'
    '^cargo build'
    '^cargo run'
    '^cargo test'
    '^cargo check'
    '^cargo clippy'
    '^cargo fmt'
    '^cargo doc'
    
    # Go
    '^go version'
    '^go build'
    '^go run'
    '^go test'
    '^go fmt'
    '^go vet'
    '^go mod'
    
    # Docker（読み取り系）
    '^docker --version'
    '^docker ps'
    '^docker images'
    '^docker logs'
    '^docker inspect'
    '^docker-compose ps'
    '^docker-compose logs'
    
    # その他開発ツール
    '^make$'
    '^make build'
    '^make test'
    '^make lint'
    '^make check'
    '^cmake --version'
    '^mvn --version'
    '^gradle --version'
  )
  
  for pattern in "${safe_patterns[@]}"; do
    if echo "$command" | grep -qE "$pattern"; then
      allow "Safe command: $command"
    fi
  done
  
  # ----------------------------------------
  # 3. その他は通常フローへ
  # ----------------------------------------
  log "PASSTHROUGH [Bash]: $command"
  exit 0
}

# ============================================
# メイン処理
# ============================================
case "$TOOL_NAME" in
  "Read")
    handle_read
    ;;
  "Edit"|"Write")
    handle_edit_write
    ;;
  "Bash")
    handle_bash
    ;;
  *)
    # その他のツールは通常フローへ
    exit 0
    ;;
esac
