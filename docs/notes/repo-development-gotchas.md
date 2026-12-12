# リポジトリ開発の Gotchas

- Date: 2026-12-12
- 出典: chezmoi v2.75.0 での実測（2026-12-12）、[chezmoi includeTemplate](https://www.chezmoi.io/reference/templates/functions/includeTemplate/)、[Manage different types of file](https://www.chezmoi.io/user-guide/manage-different-types-of-file/)、および repo の commit 履歴（`53c80f6`, `2a678e7`, `1edb9f5`, `d49c186`, `1547756`, `b1b6ab9`, `c22ef02`, `d9d7918`, `7b015e6`, `788b782`, `bf5ecf5`, `d9e5b52`, `648a80f`, `6d3073e`）

この dotfiles repo の保守で実際に踏んだ制約と、再発しやすい落とし穴をまとめた記録。すでに個別のノートに詳細がある項目は、要点と正本へのリンクだけに留める。検証コマンドの正本は [`DEVELOPMENT.md`](../../DEVELOPMENT.md) にある。

## chezmoi テンプレートと配布

- **`chezmoi:modify-template` で `.chezmoitemplates/` を呼ぶ時は `includeTemplate` を使う**: `modify_` テンプレートは単独でパースされ、`.chezmoitemplates/` の定義を自動で読み込まない。Go 標準の `{{ template "name" . }}` は `chezmoi execute-template --with-stdin` では通るが、実機の `chezmoi apply` で `template "..." not defined` エラーになる（2026-12-12、chezmoi v2.75.0 でユーザー実機報告・再現確認、`53c80f6`）。`{{ includeTemplate "name" . }}` を使い、検証は `DEVELOPMENT.md` の手順どおり一時 `--destination` への `chezmoi apply` で通す。
- **`run_onchange_after_*.tmpl` の末尾は `{{ end -}}` で閉じる**: 条件ブロック全体を `{{- end -}}` で閉じると、直前の改行まで削られ展開後のスクリプトに末尾改行が無くなる（2026-12-12、chezmoi v2.75.0 実測、`53c80f6`）。左ハイフンの無い `{{ end -}}` を使う。
- **Windows 用 `run_onchange_after_*.cmd.tmpl` は ASCII のみで書く**: chezmoi は展開結果を一時 `.cmd` ファイルへ書き出して `cmd` で実行するため、非 ASCII 文字は文字化けの原因になる（正本: `run_onchange_after_install-packages.cmd.tmpl` のコメント）。
- **`modify_` テンプレートは元の dict を破壊せず、無変更時は `.chezmoi.stdin` を返す**: `setValueAtPath` は渡した dict をその場で書き換えるため、比較用の元の値は別に読む。全管理キーの値が既に一致する時は `.chezmoi.stdin` をそのまま返し、インデントや書式差で毎回 `chezmoi apply` の差分やプロンプトが出るのを防ぐ（`c22ef02`, `d9d7918`, `d49c186`）。ネストしたキーへ書く前に親キーが map であることを検証し、既存の非オブジェクト値を黙って潰さない。
- **`.chezmoiignore` と `.gitignore`、削除時の残留は別に確かめる**: 配布範囲（OS や `personal` / `work`）は `.chezmoiignore` で切り分ける。source から消したファイルは target に残るため、`chezmoi managed` と実体を突き合わせる（正本: `AGENTS.md`）。

## prek（pre-commit）・lint・実行環境

- **`.json` 拡張子の modify テンプレートは `prek.toml` の `check-json` から除外する**: `chezmoi:modify-template` は `.tmpl` を付けず `.json` 拡張子のまま置く必要があるため、`check-json` hook が Go テンプレートを JSON として解釈して失敗する（2026-12-12 実測、`d49c186`, `53c80f6`）。追加時は `prek.toml` の `check-json` `exclude` に加える（除外一覧の正本は `prek.toml`）。
- **`.json.tmpl` の構文検査と `.ps1` の UTF-8 BOM**: `.json.tmpl` には `check-json` が掛からないため `check-settings-template` の対象を確認する。日本語を含む `.ps1` は Windows PowerShell 5.1 が ANSI として誤読しないよう UTF-8 with BOM を維持する。詳細は [lint-and-pre-commit-execution.md](./lint-and-pre-commit-execution.md)。
- **`rg` には検索パス（`.` 等）を明示する**: Windows の Antigravity `run_command` など非 TTY の標準入力が付く環境では、パスを省略した `rg` が標準入力待ちで止まる（`1547756`）。
- **Windows の Antigravity `run_command` は Windows PowerShell 5.1 で動く**: PowerShell 7 専用構文（`?:`、`??` 等）や AppContainer sandbox 外の起動に依存しない。詳細は [antigravity-harness-operation.md](./antigravity-harness-operation.md)（`b1b6ab9`）。

## セットアップスクリプト（`setup.sh` / `setup.ps1`）

### macOS（`scripts/macos/setup.sh`）

- **Homebrew の skip 判定と tap 表示名**: `brew list --formula -1` / `brew list --cask -1` は basename のみ出力するため、tap 経由（`user/tap/name`）は `${name##*/}` で判定する。`brew tap` の表示名は小文字に正規化され、`homebrew-` 接頭辞の無いリポジトリは URL を第 2 引数で渡す（2026-12-12 実測、`1edb9f5`）。
- **同一実行内の重複 skip**: 同じパッケージや tap が複数スタックに現れるため、新規導入後にインメモリの `installed_*` 変数へ足して 2 回目を skip させる（`788b782`）。
- **`osacompile` で作った applet のアイコン差し替え**: bundle 内のリソースや `Info.plist` を書き換えると ad-hoc 署名が壊れ Launch Services のキャッシュも古くなる。`codesign --force --sign -` で再署名し、`lsregister -f` で登録を更新する（`d9e5b52`）。

### Windows（`scripts/windows/setup.ps1`）

- **`winget list` の skip 判定はトークン一致にする**: 部分一致だと `Parsec.Parsec` が `Parsec.ParsecVDD` の行に当たるため、空白境界の正規表現で一致させる（`7b015e6`）。
- **PowerShell 5.1 のエラー制御**: `$ErrorActionPreference = 'Stop'` は native command の非ゼロ exit を例外化しないため `$LASTEXITCODE` を明示確認する。逆に PowerShell 5.1 では native command の stderr が `Stop` 下で例外になるため、stderr を無視する照会関数では `$ErrorActionPreference = 'Continue'` に緩める。
- **常駐プロセスを起動するインストーラーの待機**: `Start-Process -Wait` は子孫プロセス（常駐アプリ）まで待ってハングする。`-PassThru`、`$null = $process.Handle`（PowerShell 5.1 で終了後の `ExitCode` が `$null` になる対策）、`$process.WaitForExit()` を組み合わせる（`2a678e7`）。
- **実行ポリシーと `ConvertFrom-Json`**: `-ExecutionPolicy Bypass` で起動したスクリプト内では `Get-ExecutionPolicy` が `Process` スコープを返すため、個別スコープごとに未設定を判定する（`bf5ecf5`）。また `ConvertFrom-Json` へパイプ渡しすると PowerShell 5.1 は空配列も 1 件に数えるため `-InputObject` で渡す。

## 追従漏れ・保守

- **setup 変更時のドキュメント追従**: `scripts/macos/setup.sh` / `scripts/windows/setup.ps1` でパッケージや手動手順を変えたら、`README.md`（`work のマシン`、`手作業が要るもの`）と `TODO.md`（未確認の初回セットアップ項目）の追従を確認する。
- **doc 追加・廃止時の索引更新**: `docs/notes/` や `docs/adr/` を追加・廃止したら、`docs/README.md` の一覧を同じ commit で更新する（`6d3073e`）。
- **agent surface の横展開と配置前提**: `dot_claude/`・`dot_codex/`・`dot_gemini/` のどれかに意図のある変更を入れたら他 2 つへの反映を確認する。`dot_claude/CLAUDE.md` の source が session の context へ二重に入る問題などの前提は [harness-design-principles.md](./harness-design-principles.md) と `AGENTS.md` に従う（`648a80f`）。
