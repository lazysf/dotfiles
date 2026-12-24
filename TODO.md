# 残タスク

- Date: 2026-12-24

着手を保留した項目を、記載日と見つけた時の作業が分かるように並べる。

## OS と harness ごとの apply 後の確認

- 記載: 2026-11-15（2026-11-09〜11-14 の commit と notes の「未確認」の振り返り）

結果は、括弧の notes に書く。

- [ ] **git-commit の commit の単位**（`12cf37b`）。doc や試験を、それが説明する変更と同じ commit に入れるか。Claude Code で、次に commit を頼んだ時に分け方を見る。mac の Claude Code では、2026-11-15 に apply した後の session で 1 回、記録 2 つと TODO を別の commit に分けた（`git-commit-skill-design.md`）。
  - 完了の条件: doc を、それが説明する変更と同じ commit に入れた例を 1 回確かめる。

## Windows の初回セットアップ

- 記載: 2026-10-22（machine profile の導入、セットアップスクリプトの統合、`chezmoi apply` からのセットアップ実行）

条件がそろった項目は、ユーザーが `setup.ps1` を `personal` 指定で手動実行して確認する。

- [ ] **1Password**。未設定の状態で Developer の設定画面が開く。CLI 連携と SSH agent を設定して Enter を押すと setup が再開する。
- [ ] **Parsec**。未導入の状態で管理者権限のない Windows PowerShell から実行すると UAC が表示される。承認するとインストールが進む。（2026-11-02 追加）
- [ ] **VB-CABLE**。未導入の状態で手動 setup を実行すると公式ページがブラウザーで開く。（2026-11-02 追加）
- [ ] **Meltype**。未導入の状態で手動 setup を実行すると GitHub Releases からインストーラーを取得して導入され（UAC 承認後に完了）、導入後は skip される。（2026-12-12 追加）
- [ ] **Steam**。未導入の状態で setup を実行すると winget から導入され、2 回目以降は skip される。（2026-12-14 追加）
- [ ] **DLsiteNest**。未導入の状態で手動 setup を実行すると公式ページがブラウザーで開く。（2026-12-14 追加）
- [ ] **Wox**。未導入の状態で setup を実行すると winget から導入されて初回起動し、2 回目以降は skip される。（2026-12-24 更新）

## skill と契約の見直しで保留したもの

- 記載: 2026-11-11（Claude と Codex の設定と skill の見直し、coding の `paths`、識別子の検査の同梱）

どれも急がない。surface に触れる項目は、着手する時に `AGENTS.md` の「surface を直す時」の確認を通す。

- [ ] **契約の優先の明記が効いたかを確かめる**。2026-11-13 に、harness が shell を勧めても Read / Edit / Write を優先すると契約へ明記した。apply 後の auto mode の session の記録で、`cat`、`sed -n`、heredoc でのファイルの読み書きが減ったかを数える。減っていなければ、PreToolUse hook で止めるかを判断する（`docs/notes/claude-md-design.md` の「tool の使い分けを契約に置く理由」）。2026-11-14 時点で、この repo の mac の session では、契約を変えた commit `4b87314` の前（11-08 以降の 9 本）は Bash 403 回のうち読み取り 57、書き込み 55。後（4 本）は Bash 74 回のうち読み取り 9、書き込み 1。再開した session に写った呼び出しは、最初の session でだけ数えた。

## 自作キーボード向け PCB 設計ツールチェーン

- 記載: 2026-12-22（SolidCraft 導入後に、AI エージェント経由の PCB 設計ツールを検討）

- [ ] **PCB 設計ツールチェーンの選定と setup スクリプトへの追加**。キーボードの仕様（キー数、分割か一体か、有線か無線か）を決めたうえで、KiCad・Ergogen・Freerouting・tscircuit・atopile のうち導入する構成を選び、個人用 setup スクリプト（`scripts/macos/setup.sh`、`scripts/windows/setup.ps1`）へ追加するかを判断する。
  - 完了の条件: 採用する構成を決め、setup スクリプトへの追加（または見送り）を完了する。
  - 関連: [`docs/notes/keyboard-pcb-toolchain-evaluation.md`](docs/notes/keyboard-pcb-toolchain-evaluation.md)

## macOS の初期設定

- 記載: 2026-12-24（Mac の設定点検と Homebrew tap 整理）

- [ ] **macOS 初期設定の dotfiles 管理の要否判断**。`displaysleep`（`pmset`）、Finder の `FXDefaultSearchScope` / `_FXSortFoldersFirst`、`NSAutomaticPeriodSubstitutionEnabled` などの macOS 初期設定を dotfiles で管理対象に含めるかを検討する。管理する場合は、対象項目・実行タイミング・管理者権限の扱い（`pmset`）を決める。
  - 完了の条件: 管理対象に含めるかを見送りまたは採用で決め、採用する場合はスクリプトへの組み込みを完了する。
