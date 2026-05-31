#!/usr/bin/env bash
# 開発環境の初期セットアップ。リポジトリのクローン後に一度実行してください。
set -euo pipefail

cd "$(dirname "$0")/.."

echo "▶ アプリの依存関係を取得..."
flutter pub get

echo "▶ カスタムLint(tools/sample_lints)の依存関係を取得..."
(cd tools/sample_lints && dart pub get)

echo "▶ Git フックを有効化 (.githooks)..."
git config core.hooksPath .githooks
chmod +x .githooks/* 2>/dev/null || true

echo "✓ セットアップ完了。コミット時にフォーマット/解析が自動チェックされます。"
