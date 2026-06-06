# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This repo contains **two separate Dart packages plus a demo workspace**, not one app:

1. **`ai_sample_app`** (repo root: `lib/`, `test/`) — a Flutter ToDo sample app. Standard Flutter package.
2. **`tools/sample_lints`** — a custom **Dart Analyzer Plugin** (`analysis_server_plugin` method, not the legacy `custom_lint`). This is where the real engineering lives. It is a standalone Dart (non-Flutter) package with its own `pubspec.yaml` / `dart pub get`.
3. **`examples/architecture_demo`** — a pub workspace of 6 packages (core/domain/repository/usecase/feature/design_system) used as an **E2E test fixture** for the lint plugin. Its source files **intentionally contain rule violations**; `dart analyze` is expected to report them.

The root app's `analysis_options.yaml` activates `tools/sample_lints` via the `plugins:` section and excludes `examples/**` and `tools/**` from the app's own analysis.

## Commands

App (run from repo root):
```bash
flutter pub get
flutter run                     # or: flutter run -d chrome
flutter analyze                 # static analysis (loads the custom lint plugin)
flutter test                    # all tests
flutter test test/widget_test.dart --plain-name 'ToDoを追加できる'   # single test
dart format .                   # formatter (page_width=80, set in analysis_options.yaml)
```

Lint plugin (run from `tools/sample_lints/`):
```bash
dart pub get
dart analyze
dart test                                       # all plugin tests
dart test test/layer_resolver_test.dart         # single test file
dart test -n 'view_import_scope'                # single group/test by name
```

E2E demo (run from `examples/architecture_demo/`):
```bash
dart pub get
dart analyze                    # should report the intentional architecture violations
```

First-time setup: `./tool/setup.sh` runs `pub get` for the app and the lint plugin, and enables the git hooks (`git config core.hooksPath .githooks`). The `.githooks/pre-commit` hook runs `dart format --set-exit-if-changed .` then `flutter analyze` and blocks the commit on failure.

## Lint plugin architecture (`tools/sample_lints`)

Entry point is `lib/main.dart` — a top-level `final plugin = ...` (required name) whose `register()` registers every rule (`registry.registerWarningRule(...)`) and fix (`registry.registerFixForRule(...)`). **The `diagnostics:` list in a consumer's `analysis_options.yaml` is the source of truth for the rule set** — keep it in sync with `register()` and with the tables in `docs/architecture-lint-plan.md`.

Two rule families:
- **Basic rules**: `avoid_empty_set_state`, `prefer_debug_print` (+ a Quick Fix `replace_print_with_debug_print`).
- **Architecture rules (14)** enforcing MVVM + Clean Architecture layer boundaries. Shared foundation:
  - `lib/src/architecture/layer.dart` — `LayerResolver` maps a `package:` URI to a `Layer` + item key + feature role, purely from the **package name** (core/domain/repository/usecase/feature/design_system) and directory convention (`lib/src/<item>/` for repository/usecase; `lib/<feature>/{view,notifier,state}/` for feature). This is pure logic and is unit-tested directly.
  - `lib/src/architecture/layer_import_rule.dart` — `LayerImportRule` base for all import-direction / sibling rules. Subclasses implement `appliesToSelf(self)` and `isForbidden(self, selfUri, target, targetUri)`; the base handles visiting `ImportDirective`, resolving the current file's layer (`context.libraryElement?.uri`) and the import target's layer, and reporting. `selfLocation(context)` is the helper AST rules use to gate on the current layer.
  - Rule files: `dependency_boundaries.dart` (group A, 5), `sibling_isolation.dart` (group B, 3), `placement_rules.dart` + `naming_convention.dart` + `state_rules.dart` (group C/D AST rules), `feature_view_import_rules.dart` (group D import rules).

The full design, the layer/dependency rules, and confirmed decisions live in **`docs/architecture-lint-plan.md`** (read this before changing architecture rules). Layer/dependency summary is also in `MEMORY.md`-linked memory.

### Plugin gotchas (important)

- **Pinned to analyzer 12.x / Dart 3.10.** `analyzer ^13` requires SDK 3.11 and will not resolve here. Do not bump `analyzer`/`analysis_server_plugin` without checking the SDK constraint.
- **This analyzer's `ClassDeclaration` has no `name`/`members` getters** (experimental "enhanced parts" AST). Get the class name via `node.namePart` → cast to `NameWithTypeParameters` → `.typeName`. Iterate methods with `registry.addMethodDeclaration(...)` rather than `node.members`.
- After changing rules, the **Dart Analysis Server must be restarted** for IDEs to pick them up.
- **`dart fix` (CLI) does not apply analyzer-plugin Quick Fixes** — they only appear as IDE code actions. Test rule detection, not the fix, via CLI.

### Testing strategy for rules

- Import-based rules (groups A/B and the import rules in group D) are tested as **pure logic**: construct `LayerLocation`s via `LayerResolver` and assert `appliesToSelf` / `isForbidden`. No analyzer harness needed.
- The analyzer test harness (`analyzer_testing` + `test_reflective_loader`, see `avoid_empty_set_state_test.dart`) can only analyze a file in the `test` package, so it cannot drive layer rules that key off `package:domain/` etc. Those (and the AST rules) are verified **end-to-end via `examples/architecture_demo` + `dart analyze`**.

## Conventions

- Japanese is used for diagnostic messages, doc comments, commit messages, and docs.
- Commit messages end with the `Co-Authored-By` trailer; commit on a feature branch, not `main`.
