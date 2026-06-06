# architecture_demo

`tools/sample_lints` のアーキテクチャ強制ルールを実演する最小モノレポ（pub workspace）。
**各ファイルは意図的にルール違反を含みます**（Lintが発火することを示すためのサンプル）。

## レイアウト
```
packages/
  core/          # 共通基盤
  domain/        # Entity（+ 違反例: Widgetの配置）
  repository/    # Repository実装（+ 違反例: 兄弟Repository参照）
  usecase/       # UseCase
  feature/       # home/{view,notifier,state} ＋ settings（+ 各種違反例）
  design_system/ # 共通UI（+ 違反例: domain参照）
```

## 実行
```bash
dart pub get
dart analyze   # 各層の違反が info として報告される
```

ルールの有効化は `analysis_options.yaml` の `plugins.sample_lints.diagnostics` を参照。
ルールの設計意図は `../../docs/architecture-lint-plan.md`。
