# Antigravity harness の運用

- Date: 2026-12-05
- 出典: 同梱スキル `agy-customizations`（`SKILL.md` / `docs/rules.md` / `docs/hooks.md` / `docs/skills.md`） / 同梱スキル `antigravity-guide`（`SKILL.md` / `references/app.md` / `references/cli.md` / `references/ide.md`） / 同梱スキル `plugin`（`SKILL.md`） / [Rules](https://antigravity.google/docs/rules.md) / [Hooks](https://antigravity.google/docs/hooks.md) / [Permissions](https://antigravity.google/docs/permissions.md) / [Terminal Sandbox](https://antigravity.google/docs/sandbox.md)（いずれも 2026-12-03 確認） / macOS の Antigravity 2.0 session での `chezmoi apply` 直後の実測（2026-12-03） / macOS・Windows の Antigravity 2.0 session での実行シェル実測（2026-12-05） / ユーザーによる Windows・macOS の UI ターミナルの実機確認の報告（2026-12-05）

`dot_gemini/config/` は chezmoi で `~/.gemini/config/`（Windows は `%USERPROFILE%\.gemini\config\`）へ配布する Antigravity 向け設定。契約と 4 つのスキルは `dot_claude/` および `dot_codex/` と同じ意図で書いている。違えているのは runtime の仕組みが異なる箇所だけ。

## 構成

`~/.gemini/config/` は Antigravity 2.0 App、IDE、CLI（`agy`）が共通で読むグローバル設定ルート。運用契約は [`dot_gemini/config/GEMINI.md`](../../dot_gemini/config/GEMINI.md) の 1 枚に集約し、`rules/` には分けない（理由は [memory-surface-design.md](./memory-surface-design.md)）。

- グローバルルールの名前: Antigravity は `GEMINI.md` と `AGENTS.md` の両方を読む。公式 docs と同梱ガイドの先頭・優先ファイル名が `GEMINI.md` のため、既定に合わせて `GEMINI.md` を使う。
- 既定プロンプトとの重複の削除: Antigravity のシステムプロンプトは、権限・sandbox 境界の迂回禁止と、必要な単一コマンドだけを分離して `BypassSandbox: true` で申請する規律を既定で持つ。関連スキルを自動で読む指示も既定にある。そのため `GEMINI.md` と `skills/git-commit` からは、これらと重なる行を外している（[harness-design-principles.md](./harness-design-principles.md) の「削る基準」）。
- 返答の文体と日本語の維持: Antigravity には Claude Code の `outputStyle` に当たる設定キーが無い。`PostToolUse` も空オブジェクト `{}` のみを期待するため、`additionalContext` による日本語リマインドを載せられない。そのため `Concise` の要点と、非日本語ソース読取後も日本語を保つ規定を `GEMINI.md` の「返答」に置いている。
- 独立した review: 自作の reviewer agent は置かない。`skills/lapidary` は既定で subagent を起動せず、条件に当たる変更でだけ別コンテキスト（`self` subagent）によるレビューを提案する。
- スクリプトの OS 分岐: `skills/git-commit/scripts/` には macOS 用の `.sh` と Windows 用の `.ps1`・`.cs` のテンプレートを置く。不要な OS 側のファイルは `.chezmoiignore` で配布対象から外している。
- `dot_claude/mods/usage-band/` は Claude Code 専用の React mod のため移植しない。

## config.json と自前 PreToolUse hook を配布しない理由

`~/.gemini/config/config.json` は `userSettings`、`globalPermissionGrants`、plugin の状態を持つ。Antigravity 本体と Language Server がこのファイルをアトミックに書き換える。同梱の `plugin` スキルも手編集を禁じているため、chezmoi の管理対象にしない。

`dot_claude/settings.json` の `deny` に相当する自前の `PreToolUse` hook も置かない。理由は 3 つある。

- 既定の保護範囲が広い。Antigravity の Terminal Sandbox は既定で `.env`、`~/.ssh`、`~/.git-credentials`、ワークスペース外を不可視化する。Non-Workspace File Access も既定でワークスペース外の読み書きを止める。Claude Code のように既定で PC 全体を読める前提ではない。
- 本体にネイティブの拒否機構がある。Settings の Permission Grants（`Deny > Ask > Allow`）と Command Denylist はインプロセスで評価される。ワークスペース内の `.env`・`secrets` や `git push` の明示的な拒否は、本体の設定で足りる（手順は `README.md` の「手作業が要るもの」）。
- 同期 hook の実行コストと保守負債を避ける。`PreToolUse` は同期実行でエージェントのループを止める。ファイル操作やコマンドのたびに外部プロセス（特に Windows の `powershell.exe`）を起動して自前のシェル構文解析器を走らせる構成は、遅延と抜け穴の保守を増やす。

## 実行シェル

エージェントのコマンド実行（`run_command`）と、ユーザーが UI から開く対話用ターミナルは、起動するシェルが異なる場合がある。

- Windows の `run_command`: Windows PowerShell 5.1（`powershell.exe`）が使われる。2026-12-05 に Windows 実機の Antigravity 2.0 session で実測したところ、PATH 上に `pwsh.exe` がある環境でも `$PSVersionTable.PSVersion` は `5.1.26100.10068`、実行ファイルは `powershell.exe` だった。そのため `&&` / `||` のチェーン、PowerShell 7+ 固有の構文、POSIX ユーティリティは前提にできない。
- Windows の UI ターミナル: 同じ端末でも、Antigravity App の UI から開く対話用ターミナルでは `pwsh` が起動する（2026-12-05 のユーザー報告）。
- macOS の `run_command`: 既定ではユーザーのログインシェル（`$SHELL`）が使われる。2026-12-05 に macOS 実機の Antigravity 2.0 session で実測したところ、`/bin/zsh` 固定ではなく、`$SHELL` に設定された `/opt/homebrew/bin/zsh` が `$0` として起動した。
- macOS の UI ターミナル: Antigravity App の UI から開く対話用ターミナルでは `zsh` が起動する（2026-12-05 のユーザー報告）。

## chezmoi repo 内での注意

Antigravity は CWD からリポジトリルートへ遡って `GEMINI.md` と `AGENTS.md` を読む。リポジトリルートを CWD にしている間は下位の `dot_gemini/config/GEMINI.md` は読まれない。`dot_gemini/config/` を直接 CWD にすると、未適用の source が配布済みの `~/.gemini/config/GEMINI.md` と重なって読まれる。

## 適用前後の確認

配布前に macOS では `chezmoi diff ~/.gemini`、Windows では `chezmoi diff ~\.gemini` で差分を確認する。既存の `config.json` に影響しないことを確かめてから `chezmoi apply` を実行する。適用後は `chezmoi managed` と展開先の実体を突き合わせる。

2026-12-03 に macOS の Antigravity 2.0 の実行中 session で、`chezmoi apply` 直後の turn に次を確認した。

- session を開き直さなくても、直後の turn から `~/.gemini/config/GEMINI.md`（`user_global` rule）と `~/.gemini/config/skills/` の 4 つのスキルが読み込まれた。配布先の `SKILL.md` と `references/` も `read_file` で読めた。
- `~/.gemini/config/skills/git-commit/scripts/` には `check-identifiers.sh` だけが展開され、Windows 用の `.ps1` と `.cs` は除外された。
- 標準 sandbox の中から `sh ~/.gemini/config/skills/git-commit/scripts/check-identifiers.sh` を実行でき、終了コード 0 で終わった。一方、`~/.gemini/config` 直下の `ls` は `Operation not permitted` になり、`config.json` のある階層は sandbox から読めなかった。

## 未確認

- Windows 実機で `chezmoi apply` した後の `GEMINI.md` と 4 つのスキルの読み込み、および `git-commit` からの `check-identifiers.ps1` の実行。
- Antigravity App の Settings 画面（Permission Grants / Command Denylist）に `.env`、`secrets`、`git push` を登録した時の実機での拒否動作。
