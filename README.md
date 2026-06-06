# ai_sample_app

AI駆動開発のサンプルプロジェクト。Flutter製のToDoアプリを題材に、
**MVVM＋クリーンアーキテクチャの層境界を強制するカスタムLint（Dart Analyzer Plugin）** を実装しています。

## プロジェクト構成

このリポジトリは **3つの部分** で構成されています（1つのアプリではありません）。

| 部分 | パス | 内容 |
|---|---|---|
| ① アプリ本体 | `lib/` `test/` | Flutter製ToDoサンプルアプリ（`ai_sample_app`） |
| ② カスタムLint | `tools/sample_lints/` | `analysis_server_plugin` 方式のLintプラグイン（独立Dartパッケージ）。本リポジトリの主役 |
| ③ E2Eデモ | `examples/architecture_demo/` | 6パッケージのpub workspace。**意図的に違反を含む**フィクスチャで、Lintの発火を確認する |

設計の詳細は [`docs/architecture-lint-plan.md`](docs/architecture-lint-plan.md)、開発者向けガイドは [`CLAUDE.md`](CLAUDE.md) を参照。

## セットアップ

クローン後、一度だけ実行してください。依存関係の取得とGitフックの有効化を行います。

```bash
./tool/setup.sh
```

## 実行

```bash
flutter run            # 接続中のデバイス/シミュレータで実行
flutter run -d chrome  # ブラウザで実行
```

## 開発ツール

### Formatter

`dart format` を使用します。1行幅は `analysis_options.yaml` の `formatter.page_width`（80）で設定。

```bash
dart format .                          # フォーマット適用
dart format --output=none --set-exit-if-changed .   # CI用（未整形なら失敗）
```

VS Codeでは `.vscode/settings.json` により保存時に自動フォーマットされます。

### Lint / 静的解析

`flutter_lints` をベースに `analysis_options.yaml` で厳格なルールを追加しています。

```bash
flutter analyze
```

### カスタムLint（Dart Analyzer Plugin）

`tools/sample_lints` に、新しい `analysis_server_plugin` 方式の自作Lintを実装しています。
旧来の `custom_lint` と異なり、専用ツールなしで **`flutter analyze` / `dart analyze` だけ**で動作します。

提供ルール:

| ルール | 内容 | Quick Fix |
|---|---|---|
| `avoid_empty_set_state` | 空の `setState(() {})` を警告 | なし |
| `prefer_debug_print` | `print()` を警告し `debugPrint()` を提案 | あり（IDEのライトバルブ） |

有効化はアプリの `analysis_options.yaml` の `plugins:` セクションで行います。
個別ルールは `diagnostics:` で `true` / `false` に切り替えられます。

```yaml
plugins:
  sample_lints:
    path: tools/sample_lints
    diagnostics:
      avoid_empty_set_state: true
      prefer_debug_print: true
```

ルールを追加・変更したら、IDEに反映するため **Dart Analysis Server の再起動**が必要です。
Quick Fix はIDEのコードアクション（電球）で適用できます（`dart fix` CLIはプラグインのFix未対応）。

プラグイン自体のテスト:

```bash
cd tools/sample_lints && dart test
```

#### アーキテクチャ強制ルール（マルチモジュール向け）

MVVM＋クリーンアーキテクチャの層境界を強制する14ルールも実装しています
（設計: `docs/architecture-lint-plan.md`）。層は package 名で判定します（core/domain/repository/usecase/feature/design_system）。

**依存方向（パッケージ間のimport）**

| ルール | 内容 |
|---|---|
| `domain_depends_on_core_only` | domain は core にしか依存しない |
| `repository_dependency_boundary` | repository は domain / core にしか依存しない |
| `usecase_dependency_boundary` | usecase は repository / domain / core にしか依存しない |
| `feature_dependency_boundary` | feature は repository を直接参照不可（usecase経由）・他feature参照不可 |
| `design_system_dependency_boundary` | design_system は業務ロジック層に依存しない |

**兄弟参照禁止（同一層内）**

| ルール | 内容 |
|---|---|
| `no_sibling_repository_import` | 他の Repository を参照しない |
| `no_sibling_usecase_import` | 他の UseCase を参照しない |
| `no_notifier_to_notifier_import` | Notifier は他の Notifier を参照しない |

**配置・命名**

| ルール | 内容 |
|---|---|
| `domain_only_contains_domain` | domain に Widget / Notifier 等を置かない |
| `feature_only_view_notifier_state` | feature 配下は View / Notifier / State の役割ディレクトリだけ |
| `layer_naming_convention` | 層/役割に応じたファイル名・クラス名のサフィックス（例 `*_repository.dart` / `*Repository`） |

**意味的**

| ルール | 内容 |
|---|---|
| `view_import_scope` | View は自機能の State/Notifier と design_system だけ参照 |
| `state_has_no_logic` | State はロジック（メソッド）を持たない |
| `no_entity_reference_in_view_state` | View / State は domain の Entity を参照しない（変換は Notifier） |

動作するサンプル（意図的な違反を含むモノレポ）は `examples/architecture_demo` にあります。

```bash
cd examples/architecture_demo && dart pub get && dart analyze
```

> 本アプリ（`ai_sample_app`）は単一パッケージのため、これらの層ルールは no-op です。
> マルチモジュール構成のプロジェクトで `analysis_options.yaml` の `plugins.sample_lints.diagnostics` で有効化してください。

### Git フック

`./tool/setup.sh` で `.githooks/pre-commit` が有効化され、コミット前に
フォーマットチェックと `flutter analyze` が自動実行されます。

### CI

`.github/workflows/ci.yml` により、push / PR 時に2つのジョブを実行します。

- **app**: アプリの format チェック・`flutter analyze`・`flutter test`
- **custom_lints**: `tools/sample_lints` の `dart analyze`・`dart test`

Flutter は再現性のため `3.38.7` に固定しています。

## テスト

```bash
flutter test
```
