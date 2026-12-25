# Antigravity harness の運用

- Date: 2026-12-25
- 出典: 同梱スキル `agy-customizations`（`SKILL.md` / `docs/rules.md` / `docs/hooks.md` / `docs/skills.md`） / 同梱スキル `antigravity-guide`（`SKILL.md` / `references/app.md` / `references/cli.md` / `references/ide.md`） / 同梱スキル `plugin`（`SKILL.md`） / [Rules](https://antigravity.google/docs/rules.md) / [Hooks](https://antigravity.google/docs/hooks.md) / [Permissions](https://antigravity.google/docs/permissions.md) / [Terminal Sandbox](https://antigravity.google/docs/sandbox.md) / [Settings](https://antigravity.google/docs/settings.md)（2026-12-03・2026-12-06・2026-12-08・2026-12-25 確認） / macOS の Antigravity 2.0 session での `chezmoi apply` 直後の実測（2026-12-03） / macOS・Windows の Antigravity 2.0 session での実行シェル実測と macOS の標準 sandbox での `.git` 書き込み実測（2026-12-05） / ユーザーによる Windows・macOS の UI ターミナルの実機確認の報告（2026-12-05） / Windows の Antigravity 2.0 session での適用後の設定読み込み・保護境界・識別子検査の実測（2026-12-05） / Windows の Antigravity 2.0 session での Settings 登録後の承認プロンプト動作の実測とユーザー報告（2026-12-06） / chezmoi v2.74.2（Windows、2026-12-06）および chezmoi v2.75.0（macOS、2026-12-25）の一時ディレクトリでの `modify_private_config.json` 展開実測

`dot_gemini/config/` は chezmoi で `~/.gemini/config/`（Windows は `%USERPROFILE%\.gemini\config\`）へ配布する Antigravity 向け設定。契約と共通の 4 つのスキル（`coding`、`git-commit`、`lapidary`、`scribe`）は `dot_claude/` と同じ意図で書いている。違えているのは runtime の仕組みが異なる箇所だけ。さらに、内蔵のコードレビュー・セキュリティレビュー機能が無い runtime の差を埋めるため、`dot_gemini/config/skills/` には `code-review` と `security-review` の 2 スキルを追加している。`config.json` 全体はこの repo から配布せず、決めたキーだけを上書きする（[ADR 0051](../adr/0051-manage-selected-antigravity-config-keys.md)）。

## 構成

`~/.gemini/config/` は Antigravity 2.0 App、IDE、CLI（`agy`）が共通で読むグローバル設定ルート。運用契約は [`dot_gemini/config/GEMINI.md`](../../dot_gemini/config/GEMINI.md) の 1 枚に集約し、`rules/` には分けない（理由は [memory-surface-design.md](./memory-surface-design.md)）。

- グローバルルールの名前: Antigravity は `GEMINI.md` と `AGENTS.md` の両方を読む。公式 docs と同梱ガイドの先頭・優先ファイル名が `GEMINI.md` のため、既定に合わせて `GEMINI.md` を使う。
- repo 直下に `GEMINI.md` ラッパーを置かない理由: Antigravity は repo 直下の `AGENTS.md` を直接読む。同じディレクトリに `GEMINI.md` と `AGENTS.md` の両方があると両方とも読み込まれるため、`CLAUDE.md`（`@AGENTS.md`）に倣って `GEMINI.md` から `@[AGENTS](AGENTS.md)` で取り込むと内容が二重に入る。repo 直下の `GEMINI.md` は Antigravity 固有の追加ルールが要る時だけ置く。
- 既定プロンプトとの重複の削除: Antigravity のシステムプロンプトは、権限・sandbox 境界の迂回禁止と、必要な単一コマンドだけを分離して `BypassSandbox: true` で申請する規律を既定で持つ。関連スキルを自動で読む指示も既定にある。そのため `GEMINI.md` と `skills/git-commit` からは、これらと重なる行を外している（[harness-design-principles.md](./harness-design-principles.md) の「削る基準」）。
- 返答の文体と日本語の維持: Antigravity には Claude Code の `outputStyle` に当たる設定キーが無い。`PostToolUse` も空オブジェクト `{}` のみを期待するため、`additionalContext` で指示を差し込めない。そのため `Concise` の要点と、非日本語ソース読取後も日本語を保つ規定を `GEMINI.md` の「返答」に置いている。
- 独立した review: 常駐の自作 reviewer agent は置かない。Antigravity には Claude Code の `/code-review`・`/security-review` や Codex の `/review` に当たる内蔵レビューが無いため、その差を埋める専用スキル `skills/code-review` と `skills/security-review` を `dot_gemini/` 限定で置く。どちらも実行時に `define_subagent`（`EnableWriteTools: false`）で別コンテキストの read-only subagent を起動し、ファイルを編集せず指摘のみを返す。`skills/lapidary` は既定で subagent を起動せず、条件に当たる変更でだけこれら 2 つのスキルを提案する。
- スクリプトの OS 分岐: `skills/git-commit/scripts/` には macOS 用の `.sh` と Windows 用の `.ps1`・`.cs` のテンプレートを置く。不要な OS 側のファイルは `.chezmoiignore` で配布対象から外している。Windows では `powershell.exe`（5.1）で `check-identifiers.ps1` を呼ぶ。標準 sandbox（AppContainer）では `WindowsApps\pwsh.exe`（AppExecutionAlias）と Git 同梱の `sh.exe` を起動できないため（詳細は [git-commit-skill-design.md](./git-commit-skill-design.md#codex-の-os-ごとの識別子検査)）。
- `dot_claude/mods/usage-band/` は Claude Code 専用の React mod のため移植しない。

## config.json の一部のキーの管理

[`modify_private_config.json`](../../dot_gemini/config/modify_private_config.json) は chezmoi の modify テンプレート。apply の時に実機の `~/.gemini/config/config.json` を読み、テンプレートに並べた `userSettings` 配下のキーだけを上書きして書き戻す。管理するキーと値の正本はこのテンプレート。

- 管理するのは、Permission Preset、コンテキスト使用量表示、エージェント通知サウンドの設定。端末間で揃えたい値で、端末固有のパスや識別子を含まない。
- 個人アカウント等の Antigravity App（Updated permission settings）では Permission Preset が Sandbox・コマンド実行・ファイルアクセスを一括制御する。そのため V2 移行前の個別権限キー（`autoExecutionPolicy`、`enableTerminalSandbox`、`nonWorkspaceFileAccessPolicy`）は管理対象に含めない。実機に残っているキーも dotfiles 側では削除せず、そのまま保持する。
- `plugins`、`sidecars`、`userSettings.remoteControlHostname`、`userSettings.permissionGrantsV2Migrated`、`userSettings.sandboxEnabledAtV2Migration`、Permission Grants / Command Denylist などの他のキーは触らず保持する。
- Antigravity 本体と Language Server が `config.json` をアトミックに書き換える。同梱の `plugin` スキルが示す通り、Language Server を経由しない書き換えは live reload されず、起動中の同時書き込みで状態が失われる恐れがある。`chezmoi apply` は Antigravity を終了した状態で行う。
- 実機にファイルが無い時は、管理するキーだけのファイルを作る。
- 管理するキーの値が既にすべて同じ時は、元のファイルをそのまま返して手元の書式を保つ。
- トップレベルが JSON オブジェクトでない場合、または `userSettings` がオブジェクト以外の値だった場合は、既存の値を壊す前にエラーで apply を止める。

2026-12-06（Windows の標準 sandbox 内・chezmoi v2.74.2）および 2026-12-25（macOS の標準 sandbox 内・chezmoi v2.75.0）に、一時ディレクトリへの展開で次を確かめた。空入力からの新規作成、値がすべて一致する時のバイト単位の一致、値が異なる入力で `plugins`・`sidecars`・マイグレーション履歴・非管理キーを残して管理キーだけが更新されること、`userSettings` が文字列の入力とトップレベルが配列の入力で非 0 終了すること。

## 自前 PreToolUse hook を置かない理由

`dot_claude/settings.json` の `deny` に相当する自前の `PreToolUse` hook も置かない。理由は 3 つある。

- 既定の保護範囲が広い。公式の [Terminal Sandbox](https://antigravity.google/docs/sandbox.md) は `.env`、`~/.ssh`、`~/.git-credentials`、ワークスペース外を既定でブロックすると記載しており、Non-Workspace File Access も既定でワークスペース外の読み書きを止める。Claude Code のように既定で PC 全体を読める前提ではない。ただし Windows AppContainer の実測（2026-12-06）では、session 中にワークスペースへ作成した合成 `.env` は標準 sandbox 内の `Get-Content` で読めたため、ワークスペース内の `.env` は sandbox 単体に頼らず本体の権限設定と契約で守る。
- 本体にネイティブの制御機構がある。Settings の Permission Grants（`Deny > Ask > Allow`）と Command Denylist はインプロセスで評価される（手順は `README.md` の「手作業が要るもの」）。Command Denylist は自動実行を止めて手動承認を求める。Permission Grants のコマンド指定（`command(...)`）は、POSIX シェルではトークン単位の前方一致が効く一方、Windows シェル（`PowerShell` / `pwsh` / `Command Prompt`）ではクォーティングと文連結の仕様差により既定で行全体の完全一致が求められる。引数やサブコマンドを含めて一致させるには `command(regex:git( .*)?)` のように `regex:` を使う（公式 [Permissions](https://antigravity.google/docs/permissions.md)）。ファイル指定は絶対 path またはワークスペースルートからの相対 path に一致するため、ワークスペース直下の `.env` と `secrets\` には効くが、任意のサブディレクトリ下（`sub\.env` など）には一致しない（2026-12-06 実測）。サブディレクトリ下を含む読み取り禁止は `GEMINI.md` の「権限」が持つ。
- 同期 hook の実行コストと保守負債を避ける。`PreToolUse` は同期実行でエージェントのループを止める。ファイル操作やコマンドのたびに外部プロセス（特に Windows の `powershell.exe`）を起動して自前のシェル構文解析器を走らせる構成は、遅延と抜け穴の保守を増やす。

将来 `PreToolUse` hook を書く時は、同梱 docs と公開公式 docs の仕様差に注意する。同梱の `agy-customizations/docs/hooks.md` には `auto_approve` の記載が無く、`"allow"` が自動許可と説明されている。一方、公開公式 docs の [Hooks](https://antigravity.google/docs/hooks.md) では `decision` が必須で、既定ポリシーへ委譲するパススルーが `"allow"`、確認プロンプトを飛ばす自動承認が `"auto_approve"` と分けられている。空オブジェクト `{}` は `decision` 欠落として拒否扱いになる（2026-12-03 確認）。

## 実行シェル

エージェントのコマンド実行（`run_command`）と、ユーザーが UI から開く対話用ターミナルは、起動するシェルが異なる場合がある。

- Windows の `run_command`: Windows PowerShell 5.1（`powershell.exe`）が使われる。2026-12-05 に Windows 実機の Antigravity 2.0 session で実測したところ、PATH 上に `pwsh.exe` がある環境でも `$PSVersionTable.PSVersion` は `5.1.26100.10068`、実行ファイルは `powershell.exe` だった。そのため `&&` / `||` のチェーン、PowerShell 7+ 固有の構文、POSIX ユーティリティは前提にできない。標準入力がコンソールではないため、`rg` は検索先の path（`.` など）を渡さないと標準入力待ちで止まる。また、この実機では `nvm4w` の symlink 経由の `node` と `npm` が標準 sandbox 内で `Access is denied` になった一方、`node_modules\@rumdl\cli-win32-x64\rumdl.exe` と `node_modules\@tombi-toml\cli-win32-x64\tombi.exe` の直接実行は通った（2026-12-05 実測）。
- Windows の UI ターミナル: 同じ端末でも、Antigravity App の UI から開く対話用ターミナルでは `pwsh` が起動する（2026-12-05 のユーザー報告）。
- macOS の `run_command`: 既定ではユーザーのログインシェル（`$SHELL`）が使われる。2026-12-05 に macOS 実機の Antigravity 2.0 session で実測したところ、`/bin/zsh` 固定ではなく、`$SHELL` に設定された `/opt/homebrew/bin/zsh` が `$0` として起動した。
- macOS の UI ターミナル: Antigravity App の UI から開く対話用ターミナルでは `zsh` が起動する（2026-12-05 のユーザー報告）。

## chezmoi repo 内での注意

Antigravity は CWD からリポジトリルートへ遡って `GEMINI.md` と `AGENTS.md` を読む。リポジトリルートを CWD にしている間は下位の `dot_gemini/config/GEMINI.md` は読まれない。`dot_gemini/config/` を直接 CWD にすると、未適用の source が配布済みの `~/.gemini/config/GEMINI.md` と重なって読まれる。

## 適用前後の確認

配布前に macOS では `chezmoi diff ~/.gemini`、Windows では `chezmoi diff ~\.gemini` で差分を確認する。`config.json` の差分は、管理するキーの値が実機と違う時にだけ出る。Antigravity を終了した状態で `chezmoi apply` を実行し、適用後は `chezmoi managed` と展開先の実体を突き合わせる。

2026-12-03〜05 に macOS の Antigravity 2.0 session で次を確認した。

- `chezmoi apply` 直後の turn で、session を開き直さなくても `~/.gemini/config/GEMINI.md`（`user_global` rule）と `~/.gemini/config/skills/` の 4 つのスキルが読み込まれた。配布先の `SKILL.md` と `references/` も `read_file` で読めた（2026-12-03 実測）。
- `~/.gemini/config/skills/git-commit/scripts/` には `check-identifiers.sh` だけが展開され、Windows 用の `.ps1` と `.cs` は除外された（2026-12-03 実測）。
- 標準 sandbox の中から `sh ~/.gemini/config/skills/git-commit/scripts/check-identifiers.sh` を実行でき、終了コード 0 で終わった。一方、`~/.gemini/config` 直下の `ls` は `Operation not permitted` になり、`config.json` のある階層は sandbox から読めなかった（2026-12-03 実測）。
- ワークスペースの `.git` への書き込み（`git add`・`git commit` による `.git/index.lock` の作成）は標準 sandbox 内で `Operation not permitted` になり、`BypassSandbox: true` での単体申請が要った（2026-12-05 実測）。

2026-12-05〜06 に Windows の Antigravity 2.0 session（`chezmoi apply` 適用後）で次を確認した。

- `%USERPROFILE%\.gemini\config\GEMINI.md`（`user_global` rule）と `%USERPROFILE%\.gemini\config\skills\` の 4 つのスキルが読み込まれた。配布先の `SKILL.md` と `references/` も `read_file` で読めた。また、別の実行中 session で配布先の `GEMINI.md` と skill の `description` を書き換えたところ、session を開き直さなくても直後の turn からプロンプトへの注入に反映された（2026-12-06 のユーザー報告）。
- `%USERPROFILE%\.gemini\config\skills\git-commit\scripts\` には Windows 用の 5 ファイル（`check-identifiers.ps1`、`identifier-patch.ps1`、`identifier-runner.ps1`、`identifier-worker.ps1`、`IdentifierProcess.cs`）だけが展開され、`check-identifiers.sh` は除外された。
- 標準 sandbox（AppContainer）内の `Get-ChildItem` では `%USERPROFILE%\.gemini\config` 直下の一覧を取得でき、`GEMINI.md` と `skills\` 配下のファイルも読めた。一方、`config.json`、`mcp_config.json`、`.migrated` は標準 sandbox 内の `Get-Item`・`Get-Acl`・`[IO.File]::OpenRead` がすべて `UnauthorizedAccessException` になり、`read_file` でもシステム保護境界の `Permission denied` になって読めなかった。
- `git-commit` 手順 7 の here-string（`(@' ... '@).Length`）と標準入力パイプは、標準 sandbox 内の Windows PowerShell `5.1.26100.10068` で動いた。`pwsh`（PowerShell `7.7.0`）の実体が `%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe`（AppExecutionAlias）にあるこの実機では、標準 sandbox 内の `pwsh` 起動は `The file cannot be accessed by the system`（終了コード 1）になった。Windows PowerShell 5.1 対応後の正本テスト（`scripts/tests/check-identifiers.tests.ps1`）は、標準 sandbox 内の `powershell` と sandbox 外の `pwsh` の双方で 85 ケースすべて成功した。
- 同じ実行中 session のまま `chezmoi apply` した直後の turn で、配布先の `SKILL.md` 本文の更新と、`scripts\` の 5 ファイルが正本と byte 単位で一致すること（`.ps1` の先頭 `EF BB BF` を含む）を確認した。標準 sandbox 内の `powershell -NoProfile -NonInteractive -File "$HOME\.gemini\config\skills\git-commit\scripts\check-identifiers.ps1"` は、この repo で終了コード 0、`$env:TEMP` の使い捨て repo で識別子あり終了コード 1（実値の出力なし）・識別子なし終了コード 0 になった。
- Settings に `.env`、`secrets`、`git push` を登録した状態で、標準 sandbox 内の `git push --dry-run <存在しない remote>` と、ワークスペース直下に一時作成した合成 `.env`・`secrets\dummy.txt` の読み取りは、いずれも自動実行されず UI に承認プロンプトが出た（2026-12-06 の実測とユーザー報告。「1 回だけ」の承認後に通過することを確認し、一時ファイルは直後に削除）。一方、一時サブディレクトリ下に作成した合成 `.env` と `secrets\dummy.txt` はプロンプトなしで `read_file` と標準 sandbox 内の `Get-Content` の双方で読めた。また、ワークスペースの `.git` への書き込み（`git add` による `index.lock` 作成）は標準 sandbox 内で `Permission denied` になり、`git add` と `git commit` は `BypassSandbox: true` での単体申請が要った（`$env:TEMP` の使い捨て repo の `.git` には標準 sandbox 内から書けた）。

## 未確認

- `config.json` が未存在の状態で `modify_private_config.json` が生成した最小構成を先に置いた時、Antigravity の初回起動と V2 マイグレーションが正常に動くか。
- 実機の macOS・Windows で Antigravity 終了後に `chezmoi apply` を通し、再起動後に管理キーが反映されることと他の状態が壊れないこと。
- `WindowsApps` の AppExecutionAlias ではなく `C:\Program Files\PowerShell\7\pwsh.exe` に導入した PowerShell 7 を、Windows の標準 sandbox 内から起動できるか。
- Windows で session 開始前からワークスペースに存在する `.env` に対して Terminal Sandbox の既定保護が効くか、および Permission Grants の `Deny` でプロンプトなしの即時拒否にした時の返却エラー。
