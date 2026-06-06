# アーキテクチャ強制カスタムLint 実装計画書

## 0. この文書の目的

本プロジェクトは **マルチモジュール構成 + MVVM + クリーンアーキテクチャ** を採用する。
層・パッケージ間の依存方向や責務の境界を、レビューや口頭ルールではなく
**カスタムLint（Dart Analyzer Plugin）で機械的に強制**するための実装計画をまとめる。

実装対象は既存の `tools/sample_lints`（`analysis_server_plugin` 方式）を拡張する形を基本とする。

---

## 1. 対象アーキテクチャの整理（調査結果）

### 1.1 クリーンアーキテクチャの核心
- **依存は内側（ドメイン）へのみ向く**。外側の層は内側を知ってよいが、内側は外側を知らない。
- ドメイン層はフレームワーク非依存（Flutter/UI/データ取得手段を知らない）。

### 1.2 MVVM とのマッピング（Flutter + Riverpod の標準的整理）
| MVVM | 本PJの呼称 | 実体 |
|---|---|---|
| View | View | Widget（画面・UI） |
| ViewModel | Notifier | Riverpod の Notifier/AsyncNotifier |
| State | State | 画面状態を表す不変データクラス |

### 1.3 本PJの層と責務（ユーザー要件の確定整理）
| 層/パッケージ | 役割 | 依存してよい先 | 禁止 |
|---|---|---|---|
| `core` | 共通基盤（utils, 例外, 型, DI基盤等） | （外部の汎用パッケージのみ） | 上位層への依存 |
| `domain` | Entity・値オブジェクト・Repositoryインターフェース | `core` のみ | repository/usecase/feature 等 |
| `repository` | Repository実装（データアクセスの単一窓口） | `domain`, `core` | 他の Repository、usecase/feature |
| `usecase` | 複数Repositoryを束ねた業務機能。Notifierとリポジトリの間に位置 | `repository` + `domain` のEntity（§8.0確定） | 他の UseCase、feature |
| `feature` | 機能単位の `View` / `Notifier` / `State` | `usecase`, `domain`のEntity（§8.0確定）, `core`, デザインシステム | 他 feature、repository直接参照、domainの`*Repository`抽象型 |

> ※ `domain`(Entity) 参照は **§8.0 で「Entityのみ許可」と確定**（`*Repository` 抽象型は禁止）。
| `design_system` | 共通UIコンポーネント | `core` | 業務ロジック層 |

### 1.4 参考資料
- Flutter App Architecture with Riverpod (codewithandrea)
- import_rules / import_guard / clean_architecture_linter（依存境界Lintの既存実装）

---

## 2. 前提とモジュール構成（要確認の仮定を含む）

> ⚠️ **要確認事項**。ユーザー記述「repositoryパッケージ」「usecaseパッケージ」「featureパッケージ配下に機能単位でディレクトリ」から、
> **各層は1パッケージで、内部を機能/項目ごとのディレクトリで分割する**前提とする。
> （「リポジトリごとに別パッケージ」ではない、と解釈）

### 2.1 想定リポジトリレイアウト（pub workspace によるモノレポ）
```
.
├─ pubspec.yaml                 # workspace ルート
├─ app/                         # 実行用アプリ（全パッケージを結線）
├─ packages/
│  ├─ core/                     # package:core
│  ├─ domain/                   # package:domain
│  │   └─ lib/src/<context>/...
│  ├─ repository/               # package:repository
│  │   └─ lib/src/<name>/<name>_repository.dart   # 項目ごとにディレクトリ
│  ├─ usecase/                  # package:usecase
│  │   └─ lib/src/<name>/<name>_usecase.dart      # 項目ごとにディレクトリ
│  ├─ feature/                  # package:feature
│  │   └─ lib/<feature>/        # 機能ごとにディレクトリ
│  │        ├─ view/            #   View（Widget）
│  │        ├─ notifier/        #   Notifier（ViewModel）
│  │        └─ state/           #   State（不変データ）
│  └─ design_system/            # package:design_system
└─ tools/
   └─ sample_lints/             # 本Lintプラグイン（拡張対象）
```

### 2.2 層・項目・役割を識別する規約（Lintの判定根拠）
Lintは「自分がどの層・どの項目・どの役割に属すか」を以下で**確定的に**判定する。
**規約に強く依存する**ため、命名・配置規約をプロジェクト標準として固定する。

1. **層の判定（一次根拠）**: 解析対象ファイルの **package URI / パス**（例 `package:repository/` 配下 = repository層）。
2. **項目（兄弟）の判定**: 各層パッケージ内の **第1階層ディレクトリ**を1項目（item key）とみなす。
   - repository: `package:repository/src/<item>/...` の `<item>`
   - usecase: `package:usecase/src/<item>/...` の `<item>`
   - feature: `package:feature/<feature>/...` の `<feature>`
   - 例 `.../user/...` と `.../order/...` は別項目。
3. **役割（View/Notifier/State）の判定（確定方式）**:
   - **一次判定 = ディレクトリ配置**。feature内サブディレクトリ `view/` / `notifier/` / `state/` で役割を決める。
   - **補助検証 = クラス命名サフィックス**（`*View`/`*Notifier`/`*State`）。
   - **不一致時の扱い**: ディレクトリと命名が食い違うファイル（例 `state/` に `*Notifier` を置く）は
     役割判定の対象外とせず、構造ルール `feature_only_view_notifier_state` の**違反として報告**する。
   - これにより後続の全ルール（`state_has_no_logic` 等）は「ディレクトリ配置」を単一の根拠に実装できる。
4. **Notifierクラスの判定（§8.0確定）**: Riverpod 新世代の `Notifier`/`AsyncNotifier` を継承するクラス。
   レガシー `StateNotifier` は対象外。補助的に `notifier/` 配下かつ `*Notifier` 命名で検証。

---

## 3. 強制するLintルール一覧

ルールは4グループに分類する。各ルールに **ID / 対象 / 検出内容 / OK例・NG例 / 実装方式** を定義する。

### グループA: パッケージ間の依存方向（importディレクティブ解析）

| ID | 対象ファイル | 違反となるimport | 由来要件 |
|---|---|---|---|
| `domain_depends_on_core_only` | `package:domain/**` | `core` 以外の自社パッケージ（repository/usecase/feature/design_system） | domainはCoreにしか依存しない |
| `repository_dependency_boundary` | `package:repository/**` | `domain`,`core` 以外の自社パッケージ | repositoryはDomain+Coreにしか依存しない |
| `usecase_dependency_boundary` | `package:usecase/**` | `repository`,`domain`(Entity),`core` 以外の自社パッケージ（§8.0で domain Entity 許可と確定） | usecaseはRepositoryにしか依存しない |
| `feature_dependency_boundary` | `package:feature/**` | `repository` の直接import、**`domain` の Repositoryインターフェース（`*Repository` 抽象型）**のimport/参照、他featureの項目 | NotifierはUseCaseに依存／feature独立 |
| `design_system_dependency_boundary` | `package:design_system/**` | `core` 以外の自社業務層（domain/repository/usecase/feature）。※`package:flutter/`・外部UIパッケージ・`core` は許可 | デザインシステムは業務ロジックに依存しない |

> **Notifier→UseCase→Repository の強制**: feature層からの `package:repository/` import を禁止するだけでなく、
> 抜け道となる「`domain` の Repositoryインターフェース直接利用」も禁止する。
> feature が `domain` から参照してよいのは **Entity / 値オブジェクトのみ**（`*Repository` 抽象型は不可）。
> この Entity/Repository の粒度判定は `feature_dependency_boundary` 内で行う（型名サフィックス `*Repository` を抽象インターフェースとみなす）。

### グループB: 同一層内の兄弟参照禁止（intra-package isolation）

| ID | 対象 | 検出内容 | 由来要件 |
|---|---|---|---|
| `no_sibling_repository_import` | repository層 | 自項目ディレクトリ以外の repository 項目を import | 他のRepositoryは参照しない |
| `no_sibling_usecase_import` | usecase層 | 自項目ディレクトリ以外の usecase 項目を import | 他のUseCaseは参照しない |
| `no_notifier_to_notifier_import` | feature層 Notifier | **Notifierクラスを宣言するファイルが、別のNotifierクラスを宣言するいかなるファイルも import**（自ファイル内は除く。同一feature内・他feature問わず一律禁止） | Notifierは他のNotifierを参照しない |

### グループC: 配置・構造ルール

| ID | 対象 | 検出内容 | 由来要件 |
|---|---|---|---|
| `domain_only_contains_domain` | domain層 | Widget/Notifier/Repository実装/UseCase 等、ドメイン以外の宣言の配置 | domainにはドメイン層のものだけ |
| `feature_only_view_notifier_state` | feature層 各機能dir | `view`/`notifier`/`state` 以外の責務（Repository/UseCase実装等）の配置 | featureにはView/Notifier/Stateだけ |
| `layer_naming_convention` | repository/usecase/feature各役割 | ファイル名・クラス名のサフィックス不一致（例 repository層が `*_repository.dart`/`*Repository` でない） | 適切な階層に適切な命名 |

### グループD: 意味的（セマンティック）ルール

| ID | 対象 | 検出内容 | 由来要件 |
|---|---|---|---|
| `view_import_scope` | feature層 View | **自機能ディレクトリ（§2.2の項目key）と一致するパスの `state`/`notifier` 以外の feature参照**、`design_system`/Flutter/core 以外への参照 | Viewは自dir内のState/Notifierとデザインシステムだけ参照 |
| `state_has_no_logic` | feature層 State | State クラスに「ロジック」を持つメンバ（自明でない本体を持つメソッド等）が存在 | Stateはロジックを持たない |
| `no_entity_reference_in_view_state` | feature層 View/State | View または State の中で `domain` の Entity 型を参照（= Entity→State変換がNotifier外に漏れている兆候） | Entity→State変換はNotifierが行う（近似） |

> グループDは import だけでは判定できず AST 解析が必要なため、誤検知リスクと「許可する例外」を §3補足で厳密に定義する。
> なお「**Notifier が変換責務を持つことの能動的検証**」は誤検知が大きく第一段階スコープ外とし、§8 のユーザー確認事項に置く。
> 本ルール `no_entity_reference_in_view_state` はその対偶（View/Stateで変換しない）を近似的に強制するもの。

### 3補足: セマンティックルールの許可/禁止の線引き（要レビュー）
- `state_has_no_logic`（§8.0で `freezed` 採用と確定）:
  - **許可**: `freezed` 生成物（`copyWith`/`when`/`map`/`maybeWhen`/`_$...` 等）、フィールド、`const`/factoryコンストラクタ、
    `==`/`hashCode`/`toString`、単純な getter（式本体でフィールド参照のみ）。
  - **検出対象（禁止）**: State クラスへ**手書きで追加されたメソッド**のうち、制御フロー（if/for/while/switch）や
    複数文を含む本体・外部呼び出し・非同期処理を持つもの。
  - freezed の `part`/mixin 生成境界を踏まえ、生成コード（`*.freezed.dart`）は §解析除外（analysis_options の exclude）と整合させる。
- `view_import_scope`（能動・受動の両制約を明記）:
  - **許可**: 自機能ディレクトリ配下（相対import、または `package:feature/<自feature>/state|notifier/...` の項目key一致）、
    `package:design_system/`、`package:flutter/`、`dart:` 基本、Riverpod等のフレームワーク。
  - **禁止**: `package:usecase/`,`package:repository/`,`package:domain/` の直接import、
    **`package:feature/<他feature>/...`（項目keyが自分と不一致な feature 絶対import）**、他機能dir。
  - 判定: import先が feature層のとき、§2.2の項目key（第1階層 `<feature>`）が**自分と完全一致**する場合のみ許可。
  - `package:core/` をViewが参照可とするかは §8-5 で確定（UIユーティリティに限定する案）。
- `no_entity_reference_in_view_state`:
  - 「変換」の能動検出は曖昧なため、第一段階は **「ViewとStateの中で `domain` の Entity 型を参照していたら警告」** という近似で実装する。
  - これは「State が Entity を持たない＝変換はNotifierで完了している」を促す追加制約であり、要件原文にない解釈のため §8-6 でユーザー確認する。
  - 厳密な「Notifierでの変換強制」検出は将来拡張（スコープ外）。

---

## 4. 実装方式（analysis_server_plugin）

### 4.1 層判定ユーティリティ
- 解析中ファイルのパス/URIを `RuleContext` 経由で取得し、`LayerResolver` を実装。
  - 入力: 現在ファイルのURI、import先URI。
  - 出力: `Layer { core, domain, repository, usecase, feature, designSystem, unknown }` と項目キー（第1階層ディレクトリ名）。
- パッケージ名は設定可能にする（後述の設定スキーマ）。デフォルトは §2 の命名。

### 4.2 import系ルール（グループA・B、view_import_scope）
- `registry.addImportDirective(this, visitor)` で `ImportDirective` を訪問。
- `node.libraryImport?.uri` または解決済み `element` から import 先URIを取得。
- `LayerResolver` で「現在層／import先層・項目」を判定し、禁止パターンなら `reportAtNode(node.uri)`。

### 4.3 配置・構造ルール（グループC）
- `CompilationUnit` のトップレベル宣言を走査し、層に許可された宣言種別かを判定。
  - 例: domain層に `extends StatelessWidget/StatefulWidget` や `*Notifier` が現れたら違反。
- feature層は所属サブディレクトリ（view/notifier/state）と宣言種別の整合を確認。

### 4.4 セマンティックルール（グループD）
- `state_has_no_logic`: `ClassDeclaration`（State判定）→ `MethodDeclaration` を走査し、許可リスト外で本体が自明でないものを検出。
- `no_entity_reference_in_view_state`: 近似実装として、View/State ファイル内での `domain` Entity 型参照を検出。

### 4.5 設定スキーマ（`analysis_options.yaml`）
**第一段階では層→パッケージ名のマッピングを §2 の命名で規約固定**し、`analysis_options.yaml` では
各ルールの ON/OFF（`diagnostics:`）のみを制御する。マッピングを設定で渡す仕組み（プラグイン設定読み取り）は
実装難度が高いため将来拡張とする（§7）。
**この `diagnostics:` 一覧を全ルールの正典（single source of truth）とし**、ルール追加時は
本一覧と §3 の表（A5 + B3 + C2 + D3 = 計13ルール）を同時更新する。
```yaml
plugins:
  sample_lints:
    path: tools/sample_lints
    diagnostics:
      domain_depends_on_core_only: true
      repository_dependency_boundary: true
      usecase_dependency_boundary: true
      feature_dependency_boundary: true
      design_system_dependency_boundary: true
      no_sibling_repository_import: true
      no_sibling_usecase_import: true
      no_notifier_to_notifier_import: true
      domain_only_contains_domain: true
      feature_only_view_notifier_state: true
      view_import_scope: true
      state_has_no_logic: true
      no_entity_reference_in_view_state: true
```

---

## 5. テスト戦略
- 既存方針どおり `analyzer_testing` + `test_reflective_loader` でルール単体テスト。
- **マルチパッケージ間importは単体テストで再現可能（検証済み）**:
  `analyzer_testing` の `PubPackageResolutionTest` には `newPackage(name).addFile(localPath, content)` と
  `writeTestPackageConfig(PackageConfigFileBuilder)` が実在し、`package:domain/...` 等を
  解決可能な別パッケージとして登録できる
  （`.pub-cache/.../analyzer_testing-0.2.5/lib/src/analysis_rule/pub_package_resolution.dart`）。
  → グループA/Bの境界ルールも `dart analyze` 統合テストに頼らず単体テスト可能。
- セマンティックルール（グループC/D）は正常系/異常系の両方を必ず用意（誤検知の回帰防止）。
- 補助として、§2 の最小モノレポ雛形を1つ用意し `dart analyze` で End-to-End 確認（M1）。

---

## 6. ビルド vs バイ（既存パッケージ活用の検討）
- 依存方向・兄弟参照（グループA・B）は `import_rules` / `import_guard` が YAML 設定だけで実現可能。
- 一方、グループC・D（配置・State無ロジック・View参照範囲・Entity変換）は既存に乏しく**自作価値が高い**。
- **推奨案（要レビュー）**: グループA・Bは `import_rules` の採用も比較検討し、自作プラグインは
  自社固有のセマンティックルール（C・D）に注力する二択を提示。ただし学習目的・一元管理を優先するなら全て自作も可。

---

## 7. 段階的導入計画（マイルストーン）
0. **M0 意思決定（コード着手前・ブロッカー）**: §8 の確認事項を確定する。特に
   (a) モジュール粒度と兄弟単位、(b) usecase の domain 参照可否、(c) 状態管理（Riverpod）と Notifier 基底クラス、
   (d) `freezed` 等のデータクラス生成採用可否（`state_has_no_logic` の許可リストを左右）。
1. **M1 基盤**: `LayerResolver` + 設定の骨子、モノレポ雛形（最小パッケージ）と統合テスト土台。
2. **M2 依存方向（グループA）**: 4ルール実装＋テスト。
3. **M3 兄弟参照（グループB）**: 3ルール実装＋テスト。
4. **M4 配置（グループC）**: 2ルール実装＋テスト。
5. **M5 セマンティック（グループD）**: 3ルール実装＋テスト（誤検知調整含む）。
6. **M6 CI/ドキュメント**: CIに統合、README/規約ドキュメント整備、既存コードへの段階適用（warning→error昇格）。

---

## 8. 未決事項・確認したいこと（★=実装ブロッカー、コード着手前に確定必須）

### 8.1 実装ステータス（2026-05-31）
- **M1〜M5 実装完了**: `LayerResolver` + 全13ルールを `tools/sample_lints` に実装。
- 単体テスト 32件パス（LayerResolver + import系10ルールのロジック + 既存ルール）。
- E2E 検証: `examples/architecture_demo`（pub workspace）で `dart analyze` を実行し、
  9ルールが実発火・残4ルールは違反フィクスチャ無しで正しく沈黙することを確認。
- 残：§8-5/§8-7（design_systemのcore参照範囲・ビルドvsバイ）、warning→error 昇格運用（M6）。

### 8.0 確定済み（M0決定 / 2026-05-31）
- **§8-1/2 モジュール粒度・兄弟単位**: 「各層1パッケージ＋内部の第1階層ディレクトリで項目分割」で**確定**。兄弟境界は第1階層ディレクトリ。
- **§8-3 状態管理**: **Riverpod 新世代のみ**（`Notifier`/`AsyncNotifier`）。レガシー `StateNotifier` は対象外。Notifier判定はこの基底クラスで行う。
- **§8-4 データクラス生成**: **`freezed` を使用**。`state_has_no_logic` は生成コード（`copyWith`/`when`/`map`/`_$...`）を許可し、手書きロジックメソッドのみ検出。
- **§8-6 usecase/feature の domain 参照**: **Entity / 値オブジェクトのみ許可**（`domain` の `*Repository` 抽象型は禁止）。`usecase_dependency_boundary` は `repository`+`domain`(Entity)+`core` を許可。
- 残：§8-5（design_system名・Viewのcore参照範囲）、§8-7（ビルドvsバイ）は実装着手の前提ではないため後続で確定。



1. ★ **モジュール粒度**: 「repository/usecase/feature は各1パッケージ＋内部ディレクトリ分割」で確定してよいか（§2の仮定）。
2. ★ **兄弟の単位**: 兄弟（別Repository等）の境界を「パッケージ内第1階層ディレクトリ」で定義してよいか。
3. ★ **状態管理**: Riverpod 前提でよいか（Notifier の基底クラス判定（§2.2-4）に直結）。
   新世代 `Notifier`/`AsyncNotifier` のみを正とするか、レガシー `StateNotifier` も検出対象に含めるかも確定する。
4. ★ **データクラス生成**: `freezed`/`json_serializable` を使うか（`state_has_no_logic` の許可リストが大きく変わるため M0 で確定）。
5. **デザインシステム**: パッケージ名は `design_system` でよいか。Viewが許可する参照先（特に `core` 参照の可否）の正確な一覧。
6. ★ **usecase / feature の domain 参照（要件矛盾の確定）**:
   - ユーザー原文は「usecaseは**Repositoryにしか依存しない**」だが、UseCase は Entity を授受するため実質 `domain` 参照が必要。
     → `usecase_dependency_boundary` で `domain` を**許可するか禁止するか**を確定する必要がある（**確定まで本ルールの domain 許可可否は保留**）。
   - 同様に「featureが `domain` の Entity を参照してよい」（§1.3 表）は要件原文にない解釈。
     `feature_dependency_boundary` / `no_entity_reference_in_view_state` の前提となるため確定必須。
7. **ビルドvsバイ**: グループA・Bを既存パッケージ（`import_rules` 等）に委譲してよいか、全て自作か。

---

## 9. 既知のリスク
- analyzer 12系API依存（Dart 3.10）。将来のDart更新で要追従。
- セマンティックルール（グループD）は誤検知が出やすく、運用初期はwarning運用が無難。
- 全ルールが §2.2 の命名・配置規約に強く依存する。規約から外れたコードは正しく判定できない
  （規約違反自体は `feature_only_view_notifier_state` 等で部分的に検出）。
- マルチパッケージのテスト再現は §5 のとおり `newPackage` で解決済み（リスクから除外）。
