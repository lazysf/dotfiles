# 0053: Codex surface を再び廃止し Claude Code と Antigravity の 2 体制にする

- Date: 2026-12-24
- Status: Accepted
- Supersedes: 0043, 0044, 0047, 0048, 0049

## 背景

ADR 0043 で Codex surface（`dot_codex/`）を再導入し、以降 Claude Code、Codex、Antigravity の 3 体制で設定や skills を並行保守してきた。現在の実運用では Codex を使っておらず、3 系統の同期や設定管理に掛かる保守コストに見合う利益が無い。

## 決定

Codex surface を廃止し、Claude Code（`dot_claude/`）と Antigravity（`dot_gemini/`）の 2 体制にする。

- `dot_codex/` 配下すべて（`AGENTS.md`、`modify_private_config.toml`、`rules/destructive.rules`、`skills/`）を削除する。
- root `AGENTS.md`、`.tombi.toml`、`README.md` などの Codex 向け参照を外す。
- 関連する運用ノート `docs/notes/codex-harness-operation.md` を削除する。
- 将来 Codex を再び使う必要が生じた時は、その時点の最新仕様で作り直す。

## 検討した代替案

- **3 体制を維持して共通部分だけテンプレート化する**: 使っていない surface の検証や差分確認が引き続き発生し、リポジトリをシンプルに保つ目的に合わない。却下。
- **Codex のファイルは残しつつ更新だけ止める**: 古い設定や参照が repo に残り続け、保守対象の見通しを悪くする。却下。

## 影響

次の ADR は対象となる `dot_codex/` が無くなったため、本 ADR で `Superseded` にする。各 ADR の本文は履歴として保持する（ADR 0022）。

- **0043**（現行 Claude 設定から Codex surface を再導入する）: 再導入した `dot_codex/` を削除した。共通の意図を保ちつつ runtime 固有の差を残す方針は、Claude Code と Antigravity の間で継続する。
- **0044**（Codex の runtime 設定を作業機ごとに管理する）: 対象の Codex 設定自体を管理から外した。
- **0047**（Codex のエージェント用の鍵での署名をやめる）: 対象の Codex surface が存在しない。
- **0048**（Codex の commit は sandbox の外で都度承認する）: 対象の Codex surface が存在しない。
- **0049**（Codex の `config.toml` の一部のキーだけを chezmoi で上書きする）: 対象の `dot_codex/modify_private_config.toml` を削除した。選択キーのみを `modify_` テンプレートで上書きする手法自体は Antigravity（ADR 0051）や Meltype で継続する。

chezmoi は source から消したファイルを配布先から自動削除しないため、適用済みの作業機では `~/.codex/` 配下を手動で片付ける必要がある。
