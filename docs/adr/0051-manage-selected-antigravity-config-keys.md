# 0051: Antigravity の config.json の一部のキーだけを chezmoi で上書きする

- Date: 2026-12-06
- Status: Accepted

## 背景

`~/.gemini/config/config.json` は Antigravity 本体と Language Server が書き換えるファイルであり、`plugins` や `sidecars`、`remoteControlHostname`、マイグレーション履歴など端末固有の状態を含む。そのためファイル全体の配布を行わず、権限設定のデフォルトや表示設定を端末ごとに手で揃えていた。

## 決定

[`dot_gemini/config/modify_private_config.json`](../../dot_gemini/config/modify_private_config.json) の chezmoi の modify テンプレートで、`userSettings` 配下の決めたキーだけを上書きする。他のキーは実機のファイルにあるまま残す。実機にファイルが無い時は、管理するキーだけのファイルを作る。

管理するキーと運用手順の詳細は [Antigravity harness の運用](../notes/antigravity-harness-operation.md#configjson-の一部のキーの管理) にある。

## 検討した代替案

- **ファイル全体を配布する**: `plugins`、`sidecars` の UUID、`remoteControlHostname`、マイグレーション状態など端末固有の値が apply のたびに消える。
- **管理しないまま続ける**: Permission Preset（`Auto`）や Terminal Sandbox などの既定値が端末間でずれ、セットアップ時の手作業が残る。
- **ファイルが無い時は作成しない**: 初回起動時の内部初期化やマイグレーションとの衝突を避けられる一方、新規マシンでは Antigravity 初回起動後にもう一度 `chezmoi apply` が要る。Codex の [ADR 0049](./0049-manage-selected-codex-config-keys.md) と揃えて新規作成する形を選んだ。

## 影響

- Language Server を経由しない書き換えは live reload されず、起動中の同時書き込みで状態が失われる恐れがあるため、`chezmoi apply` は Antigravity を終了した状態で行う。
- 管理するキーを Antigravity の UI で変えても、次の `chezmoi apply` で repo の値に戻る。
- `config.json` のキー構造は公式スキーマで固定公開されていないため、Antigravity の更新でキー名や階層が変わった時はテンプレートの追従が要る。
- `config.json` が存在しない状態で 5 キーだけのファイルを先に置いた時の Antigravity 初回起動とマイグレーションの挙動は未確認。
