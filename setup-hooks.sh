#!/bin/bash
# ============================================
# Claude Code Hooks セットアップスクリプト
# ============================================
#
# 使い方:
#   chmod +x setup-hooks.sh
#   ./setup-hooks.sh
#
# ============================================

set -euo pipefail

echo "=========================================="
echo "Claude Code Hooks セットアップ"
echo "=========================================="
echo ""

# ディレクトリ作成
CLAUDE_DIR="$HOME/.claude"
HOOKS_DIR="$CLAUDE_DIR/hooks"

echo "1. ディレクトリを作成..."
mkdir -p "$HOOKS_DIR"
echo "   ✓ $HOOKS_DIR"

# スクリプトをコピー
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "2. Hooks スクリプトをコピー..."
if [ -f "$SCRIPT_DIR/auto-allow-safe.sh" ]; then
  cp "$SCRIPT_DIR/auto-allow-safe.sh" "$HOOKS_DIR/"
  chmod +x "$HOOKS_DIR/auto-allow-safe.sh"
  echo "   ✓ auto-allow-safe.sh"
else
  echo "   ✗ auto-allow-safe.sh が見つかりません"
  exit 1
fi

# 設定ファイルをコピー（既存があればバックアップ）
echo ""
echo "3. settings.json を設定..."
if [ -f "$CLAUDE_DIR/settings.json" ]; then
  BACKUP_FILE="$CLAUDE_DIR/settings.json.backup.$(date +%Y%m%d_%H%M%S)"
  cp "$CLAUDE_DIR/settings.json" "$BACKUP_FILE"
  echo "   ⚠ 既存の設定をバックアップしました: $BACKUP_FILE"
fi

if [ -f "$SCRIPT_DIR/settings.json" ]; then
  cp "$SCRIPT_DIR/settings.json" "$CLAUDE_DIR/"
  echo "   ✓ settings.json"
else
  echo "   ✗ settings.json が見つかりません"
  exit 1
fi

echo ""
echo "=========================================="
echo "セットアップ完了！"
echo "=========================================="
echo ""
echo "インストールされたファイル:"
echo "  - $HOOKS_DIR/auto-allow-safe.sh"
echo "  - $CLAUDE_DIR/settings.json"
echo ""
echo "ログ機能（デフォルトで有効）:"
echo "  ログファイル: ~/.claude/hooks.log"
echo "  確認: tail -f ~/.claude/hooks.log"
echo "  無効化: export CLAUDE_HOOKS_LOG=false"
echo ""
echo "⚠ 注意:"
echo "  プロジェクトの .claude/settings.json がユーザー設定より"
echo "  優先されます。信頼できないリポジトリでは確認してください。"
echo ""
