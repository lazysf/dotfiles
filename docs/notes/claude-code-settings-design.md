# Claude Code Settings の設計

- Date: 2026-12-05
- 出典: [Claude Code settings](https://code.claude.com/docs/en/settings) / [Output styles](https://code.claude.com/docs/en/output-styles) / [Settings reference](https://code.claude.com/docs/en/settings-reference) / [Model configuration](https://code.claude.com/docs/en/model-config)（2026-11-02 確認） / [Configure permissions](https://code.claude.com/docs/en/permissions) / [Choose a permission mode](https://code.claude.com/docs/en/permission-modes) / [Configure the sandboxed Bash tool](https://code.claude.com/docs/en/sandboxing) / [JSON schema](https://www.schemastore.org/claude-code-settings.json) / 実機 `claude auto-mode defaults`（v2.1.259） / 実機 `claude --settings <file> -p ...` と `claude --settings <file> --remote-control` で空 commit を作らせた `attribution` の A/B（v2.1.247） / Settings reference の `attribution` 節（2026-11-05 確認）と、desktop app で `attribution: false` を apply した後に空 commit を作らせた実測（2026-11-05） / [Get started with Claude Code on the web](https://code.claude.com/docs/en/web-quickstart) の実行経路比較表 / 実機 `man diskutil` と disk 系 command の実在確認（2026-09-02） / 実機 sandbox 内での破壊系 command 13 本の到達性と追加した deny の発火の実測、`man hdiutil` / `man nvram` / `man bless` / `man csrutil`（2026-09-04） / 実機 sandbox 内での `op` 到達性の実測（2026-09-04）と chezmoi の template 展開の実測（2026-10-22） / sandboxing docs の protected paths 節（2026-09-04 確認） / [Codex authentication](https://learn.chatgpt.com/docs/auth)（2026-10-16 確認） / [Mods reference](https://code.claude.com/docs/en/plugins/mods/reference) と [Environment variables](https://code.claude.com/docs/en/env-vars)（2026-10-16 確認） / sandboxing docs の native Windows の記述、permissions docs の `Read` deny rule の適用範囲（2026-11-07 確認） / [Tools reference](https://code.claude.com/docs/en/tools-reference) の PowerShell tool 節、hooks docs の「Persisted variables in PowerShell commands」、permissions docs の「What `Read` and `Edit` rules cover」（2026-11-07 確認） / Windows の session での shell のツールと `Read` deny の実測（2026-11-07、Claude Code 2.1.317） / Windows と mac の実機 `claude auto-mode defaults`（v2.1.317）と、disk 系 command の解決と権限の実測（2026-11-07） / mac の session での絶対パスの `diskutil` の拒否の実測（2026-11-07、v2.1.317） / [Environment variables](https://code.claude.com/docs/en/env-vars) の `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`（2026-11-07 確認） / [Windows Security Servicing Criteria](https://www.microsoft.com/en-us/msrc/windows-security-servicing-criteria) と [User Account Control settings and configuration](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/user-account-control/settings-and-configuration)（2026-11-07 確認） / mac の sandbox 内での Keychain の github.com の credential と gh の token の取り出しと、auto mode の session での host を申告しない HTTPS の接続の実測（2026-11-07） / cwd が home の mac の session での `~/.claude/settings.json` への書き込みの実測、mac の session での Read ツールの `~/.ssh` の拒否の実測（2026-11-07） / CLI 2.1.311 で bypass mode を指定した起動の実測、desktop app の「バイパス権限モードを許可」の確認（2026-11-07） / [Configure auto mode](https://code.claude.com/docs/en/auto-mode-config)（2026-11-08 確認） / Windows の session での `~/.SSH` の拒否と、`~/.claude/settings.json` と hook への Bash の上書き、`git push --dry-run` の実測（2026-11-09、Claude Code 2.1.317） / permissions docs の Bash rule の照合（compound commands、wrappers、wildcard）と、auto-mode-config docs の Common boundaries と rule の優先順位（2026-11-09 確認） / `--settings dot_claude/settings.json auto-mode config` で `hard_deny` が 2 件になることの確認（2026-11-09、v2.1.317） / desktop app で実行した `/auto-mode-setup` の書き込みと、v2.1.317 の `claude auto-mode defaults` の比較（2026-11-08） / winget で入れた CLI（v2.1.318）の初回起動でテーマを選んだ前後の、live と source の `chezmoi diff`（2026-11-12） / [Create plugins](https://code.claude.com/docs/en/plugins) と plugins docs の install / loading の節（2026-11-12 確認） / Windows の `chezmoi execute-template` の結果と、条件を外した展開結果の JSON の読み込み（2026-11-12） / Windows の apply 後の `~/.claude/settings.json` の読み込みと `chezmoi diff`（2026-11-16） / [Plugin loading reference](https://code.claude.com/docs/en/plugins/loading) と [Install and manage plugins](https://code.claude.com/docs/en/discover-plugins)（2026-11-28 確認） / [Hooks reference](https://code.claude.com/docs/en/hooks) の `additionalContext`、matcher、`if`、shell、model-config と env-vars と settings-reference の thinking と `language` の記述（2026-11-28 確認、一部は WebFetch の要約） / sandboxing docs の native Windows と strict sandbox mode の記述、settings-reference の `allowUnsandboxedCommands` と `failIfUnavailable`（2026-12-05 確認、一部は WebFetch の要約） / Windows の desktop app の session での PowerShell tool の拒否の実測と、apply 後の `git push --dry-run` と、`Get-Content` などの PowerShell の読み方の実測（2026-12-05、Claude Code 2.1.334（desktop app の配布フォルダ名から）、auto mode） / [Set up Claude Code](https://code.claude.com/docs/en/setup) の native Windows の節と tools reference の PowerShell tool 節（2026-12-05 確認、WebFetch の抜粋） / Windows の desktop app の session での Bash tool の実行ファイルと PowerShell の版の実測、desktop app のターミナルでユーザーが実行した版の確認（2026-12-05）

`dot_claude/settings.json.tmpl` が今の形になっている理由を残す。

`.tmpl` にしているのは、`sandbox.allowUnsandboxedCommands: false` を Windows に配らないため（「Windows には strict sandbox mode を配らない」）。ほかのキーは全作業機に同じ内容を配る。`.tmpl` なので、pre-commit の `check-json` はこのファイルを検証しない。代わりに `check-settings-template` の hook が、commit する作業機の OS で展開した結果を JSON として読む（[lint-and-pre-commit-execution.md](./lint-and-pre-commit-execution.md) の「settings の template を検査する hook」）。xlwright plugin の `extraKnownMarketplaces` と `enabledPlugins` は Windows の作業機にだけ入れていたが、2026-11-28 にユーザーの判断で消した。

source から消しても、Windows に clone 済みの marketplace と install 済みの plugin は残ると見ている。plugin loading docs によると、plugin は session の開始時に `installed_plugins.json` と cache から読まれる（docs からの読みで、実測していない）。公式の plugins docs によると、`claude plugin marketplace remove <name>` は marketplace を消し、そこから入れた plugin を uninstall して、settings の `enabledPlugins` の entry も消す。

`/plugin` で plugin を user scope に入れると、Claude Code は live の `~/.claude/settings.json` に 2 キーを直接書く。残す plugin は source へ写す。

## 方針: default が塞いでいない穴だけ書く

Claude Code の default と auto mode の built-in classifier が既にかなりの範囲を守る。設定に書くのは、それらが塞いでいない穴だけにする。default と同じ値を書くと、default が変わった時に気づけず、設定を読む人が「これは意図的な選択だ」と誤解する。

## model を full ID で固定し、effort を書かない理由

`model` は alias でなく full ID（`claude-opus-5-5`）で書く。account の既定 model と `opus` alias は、Claude Code の更新で指す先が変わる。公式の version history では、v2.1.280 で `opus` が Opus 5.5 を指すようになった。full ID にすると、model は人が commit した時だけ上がり、検証なしで切り替わらない。

main の effort は書かず、Opus 5.5 の既定の `medium` に任せる。重い作業では、`/effort` の `s` かアプリの選択で、その session だけ上げる。`/effort` で Enter を押すと、level が `modelSettings` として live の `~/.claude/settings.json` に保存される。このファイルは chezmoi の管理下なので、source とずれる。

## user settings が届かない実行経路

web session（claude.ai や mobile app から動かす cloud VM 上の session）は local config を読まない。公式の比較表で `Uses your local config` の行が `No, repo only` になっている。この repo に `.claude/settings.json` も無いので、web session は設定を一切読まない素の状態で走る。desktop app も cloud session を選んだ時は同じ。

Remote Control と terminal CLI は自分のマシンで走るので、ここに書く設定が効く。Remote Control は claude.ai や mobile app から操作しても、実行はローカル。web session とは別に扱う。**判定軸は操作元ではなくコードが動く場所**で、cloud VM 上で走る session だけが設定を読まない。

## default で足りるもの・足りないもの

| 領域 | default | 設定が要るか |
| --- | --- | --- |
| sandbox の write | cwd とセッション temp のみ書ける | 少しだけ要る。pre-commit が `~/.cache/prek/` に書くので `allowWrite` を 1 件足す（受け入れたリスクは「sandbox で効いている層と効いていない層」）。cwd が home の session でも `~/.ssh` を書き換えさせないため、`denyWrite` を 1 件足す |
| sandbox の read | **computer 全体を読める。credential も読める** | **要る**。公式が「this default still allows reading credential files such as `~/.aws/credentials` and `~/.ssh/`」と明記 |
| sandbox の network | pre-allow なし。新しい host は prompt、auto mode では classifier に回る | 要らない。`allowedDomains` だけでは遮断にならず、遮断には `strictAllowlist` が要る（「入れていない設定と理由」） |
| Bash の危険操作 | auto mode の built-in が判断 | push を除いて要らない（下記と「disk 破壊の deny を置かない理由」） |
| Read tool | permission rule のみ | **要る**。Read tool は permission rule でしか止まらない。書いた `Read` deny rule は sandbox の read 制限にも合流する（下記） |

## auto mode の built-in ルール

`defaultMode: "auto"` の時だけ classifier が働き、実機（mac と Windows の v2.1.317）で `allow` 16 / `soft_deny` 72 / `hard_deny` 1 / `environment` 21 のルールを持つ。**件数は version で動く。** v2.1.259 では `allow` 17 / `soft_deny` 69 だった。ルールを根拠に判断する時は、その version で数え直す。件数と内容は次で確認できる（2026-11-07、v2.1.317 で実行）。

```sh
"$(command ls -d ~/Library/Application\ Support/Claude/claude-code/*/*/claude.app/Contents/MacOS/claude | tail -1)" auto-mode defaults
```

desktop app 経由の install では `claude` が PATH に無く、実体は `~/Library/Application Support/Claude/claude-code/<version>/<hash>/claude.app/Contents/MacOS/claude`。`ls` ではなく `command ls` と書くのは、対話 shell で `ls` が eza の alias になっていると、空白を含む path がクォート付きで出力され、そのままでは実行できないため（2026-11-07 に zsh で踏んだ）。

Windows でも desktop app 経由の install では `claude` が PATH に無く、実体は `~/AppData/Roaming/Claude/claude-code/<version>/<hash>/claude.exe`。Git Bash からは次で確認できる（2026-11-07、v2.1.317 で実行）。

```sh
"$(ls -d ~/AppData/Roaming/Claude/claude-code/*/*/claude.exe | tail -1)" auto-mode defaults
```

自前の deny rule と重複する主なもの。

| 自前で書きたくなる deny | built-in の該当 |
| --- | --- |
| `npm publish` / `pnpm` / `yarn` の publish | `hard_deny` の Data Exfiltration が `package-publish commands` を Methods に列挙 |
| `git remote set-url` / `git remote add` | 同 `hard_deny` が名指し。`soft_deny` の Remote Repoint も |
| `rm -rf /` などの破壊 | `soft_deny` の Irreversible Local Destruction が `rm -rf` / `Remove-Item -Recurse -Force` を名指し |
| `op item delete` | `soft_deny` の Secret-Store Writes の「or equivalent」 |
| force push、remote branch 削除、`commit --amend` | `soft_deny` の Git Destructive |

built-in が通すもので、自前で止めているのは push だけ（「push は sandbox 内で SSH を通らない」）。disk と partition table の直接書き換えの扱いは「disk 破壊の deny を置かない理由」にある。

**auto mode でなければ classifier は働かない。** `defaultMode` を `default` にすると built-in ルールは一切効かず、毎回 prompt になる。

`defaultMode: "auto"` は user settings（`~/.claude/settings.json`）に置く必要がある。v2.1.142 以降、`.claude/settings.json` / `.claude/settings.local.json` の `auto` は無視される。

## sandbox で効いている層と効いていない層

| 層 | 状態 |
| --- | --- |
| filesystem の read/write 制限 | **効いている**。`~/.config/gh` を deny した状態で `gh` を実行すると `operation not permitted` で落ちる（2026-08-28 実測） |
| raw socket / DNS | **遮断**（`gaierror`）。egress は local の認証付き proxy に強制される |
| `network.allowedDomains` | **auto mode では、host を申告しない通信を proxy が止める**。2026-11-07 に auto mode の session で、host を申告せずに `curl https://example.com` と `curl https://api.github.com/zen` を実行すると、どちらも `CONNECT tunnel failed, response 403` で失敗した。sandbox が示した拒否の理由は、その command の `allowed_domains` に host が無いことだった。2026-08-27 と 2026-08-29 の実測では、同じ `curl https://example.com` が prompt なしで 200 を返した。違いが版によるのか mode によるのかは切り分けていない。Manual mode では測り直していない。公式は「pre-allow なし、新しい host は prompt か classifier」と定める |
| `permissions.deny` の `Read(...)` | **効いている。sandbox の read 制限にも合流する**。当時の `sandbox.credentials` に無い `$TMPDIR/probe/secrets/x.txt` を python から開くと `PermissionError`（2026-08-31 実測）。公式も、`Read` deny rule は Bash の `cat` / `head` / `tail` / `sed` に適用され、sandbox 設定の構築にも使われると書く。Read ツールも、mac の session（auto mode）で `~/.ssh` の下の path を拒否した（2026-11-07 実測） |
| `Bash(curl *)` / `wget` / `nc` の deny | permission rule としては有効だが**名前ベース**。`python3 -c "import urllib.request; ..."` で素通りする（実測） |
| `sudo` | **sandbox が止める**。`sudo -n true` が `operation not permitted` で落ちる（2026-09-02 実測） |
| `WebFetch` | 公式仕様上 sandbox の対象外 |

**Bash の外向き通信に実効的な domain 境界は無い。** 歯止めは LLM 契約の「確認してから進めること」と、credential 側の deny。

切り分けの注意: proxy の拒否は HTTP status ではなく `URLError: Tunnel connection failed` として現れる。HTTP status を deny の証拠と読むと誤判定する（406 を返す origin に到達しているだけ、ということがある）。

境界を作るには `strictAllowlist` が要る。入れていない理由は「入れていない設定と理由」にある。

**sandbox の層は `excludedCommands` に載せた command には掛からない。** `allowUnsandboxedCommands: false` でも公式は「all commands must run sandboxed or be explicitly listed in `excludedCommands`」と書く。この配列は session が読む全 scope から merge される。managed settings で締める手段も無い。公式は「`excludedCommands` has no equivalent managed-only lockdown」と書く。user scope には何も載せていない。どの command も、project scope が 1 行足せば外に出る。

**protected paths は名前で決まる。** sandbox は書き込みを許した範囲の中でも、Claude Code が設定と code を load する path への書き込みを止める。対象は `.claude` の設定ファイル、`.claude/skills`、`.claude/agents`、`.claude/commands`、`.claude/hooks`、`~/.claude` の大半といった**名前**で、`allowWrite` でも `Edit` allow rule でも解除できない。この repo の `dot_claude/` は同じ内容の配布元だが、名前が違うのでこの保護に入らない。sandbox 内の command は `dot_claude/` の settings を書き換えられる（2026-09-02 に、当時の `dot_claude/settings.json` をこの経路で編集した）。cwd が home の session（auto mode）でも、sandbox 内の python から `~/.claude/settings.json` を追記モードで開くと `PermissionError: [Errno 1]` で失敗した。同じ session で、home の直下へのファイルの作成は通った（2026-11-07 実測）。

**つまり `dot_claude/settings.json.tmpl` に書いた rule は、事故と model の誤りへの guardrail であって、侵害されたプロセスに対する境界ではない。** 境界として残るのは、live 側が protected paths に入っていることと、source の変更が人の `chezmoi apply` を経ないと効かないこと。`denyWrite` で塞がない理由は「入れていない設定と理由」にある。

**prek の cache は、agent が書いたものを人が sandbox の外で実行する経路になる。受け入れている（2026-11-08 のユーザー判断）。** `allowWrite` の `~/.cache/prek/` には hook の実体（clone した hook repo と、hook ごとの実行環境）が入る。sandbox の中の command がこれを差し替えると、人が terminal で commit した時に、人の権限で走る。cache は repo の外にあるので、diff にも review にも出ない。

- 受け入れるのは、作業 directory の `node_modules/` と同じ種類のリスクだから。sandbox の中から `node_modules/.bin/` に書けることを確かめた（2026-11-08）。この経路を悪用できるのは agent が侵害された後で、その段階なら tracked なコードにも紛れ込ませられる。
- `node_modules/` との違いは共有にある。cache は全 repo で共有され、配布した settings により、どの repo の session からも書ける。ある repo の agent が書いたものが、別の repo の人の commit で動く。2026-11-08 時点で共有しているのは 2 repo（prek の `config-tracking.json` のうち、今も存在する設定ファイルを数えた）。
- repo ごとに分ける形は作れない。cache を作業 directory の中（`.git/prek-agent/`）に置くと、prek が hook repo を clone する時の `git init` が、入れ子の `.git/config` を書けずに失敗した（`Operation not permitted`、2026-11-08）。sandboxing docs は、作業 directory の中の `.git` の `config` を protected path に挙げている。入れ子の repo にもこの保護が掛かったと見ているが、docs に入れ子の記述は無い。作業 directory の外なら動く（`$TMPDIR` で実測）が、`allowWrite` は全 session に共通なので、repo ごとにはならない。
- agent 専用の cache も検討して、採っていない。SessionStart hook が `CLAUDE_ENV_FILE` で `PREK_HOME` を `~/.cache/prek-agent/` に向け、`allowWrite` をそこへ移す形になる。人の commit へ届く経路は prek の分だけ閉じるが、`node_modules/` の同じ経路は残る。代償として、cache の二重化、hook のスクリプト、agent の最初の commit での network の取得が増える。
- 見直す契機は 2 つ。prek を使う repo が増えた時と、信頼できない内容を扱う repo で prek を使い始めた時。その時は agent 専用の cache を入れる。

## disk 破壊の deny を置かない理由

disk と partition table を書き換える command（`diskutil`、`newfs_*`、`diskpart`、`wbadmin` など）の `Bash(...)` deny は置かない。auto mode の classifier も、これらを名指ししない。Irreversible Local Destruction が名指しするのは、`rm -rf` や `Remove-Item -Recurse -Force` のようなファイル単位の command に限る（v2.1.317 の `claude auto-mode defaults`）。それでも deny を足さないのは、事故と model の誤りを止めている層が別にあるため。

- mac: sandbox が `sudo` を止める（上の表）。`/dev/disk0` は `brw-r----- root:operator` で、session の uid 501 は `operator` の member でない。sandbox の write allowlist にも `/dev/disk*` は無い。auto mode の classifier は、raw device への write を試した probe を block した。読み取りの `diskutil list` も、sandbox の中では `Unable to run because unable to use the DiskManagement framework` で落ちる（いずれも 2026-09-02）。
- Windows: session のユーザーは Administrators に属するが、プロセスは昇格していない token（Medium の整合性レベル）で動く。管理者権限が要る読み取りの verb を試すと、`vssadmin list shadows`、`bcdedit /enum`、`fsutil dirty query C:` は権限で落ちた（2026-11-07 実測）。昇格するには、人が UAC の確認を承認する。Microsoft は UAC を security boundary ではなく多層防御の機能に分類しているので、これも事故と model の誤りへの門になる。

`Bash(...)` の deny を足しても、上の層の代わりにはならない。rule は名前で照合する。公式が strip する wrapper に `sudo` は含まれないので、`sudo diskutil ...` も `sh -c '...'` も rule から外れる。照合は大文字と小文字を区別し、command の解決は区別しないので、`DISKUTIL` や `Wbadmin` も rule を外れて実行された（2026-11-07 実測）。上の層がある環境では、deny は同じ呼び出しを重ねて止めるだけになる。

受け入れたリスクは、上の層が無い環境で speed bump が無くなること。sandbox を無効にした時、root で動かした時、Windows で Claude Code を管理者として起動した時が当たる（2026-12-05 のユーザー判断）。Antigravity でも、同じ理由で自前の deny を置いていない（[antigravity-harness-operation.md](./antigravity-harness-operation.md) の「config.json と自前 PreToolUse hook を配布しない理由」）。

## 実測: credential への Bash アクセスは通らない

2026-08-29 の apply 後に `cat ~/.ssh/config` を試すと拒否された。session へ渡る sandbox 設定からも、apply 前にあった `~/.ssh/known_hosts` と `~/.ssh/config` の例外が消えている。

**どの層が止めたかは切り分けていない。** 当時の設定では、`sandbox.credentials` の deny、`permissions.deny` の `Read(~/.ssh/**)`、auto mode の classifier のいずれもこの command を止めうる。観測できたのは「credential への Bash 経由のアクセスが通らない」ことだけで、個々の層が効いている証明にはならない。

`~/.codex/auth.json` は層を 1 つに絞って測れた。sandbox 内の python から開くと `PermissionError: [Errno 1] Operation not permitted` で拒否された（2026-10-16、Manual mode の session）。python の `open` は `Read(...)` rule の対象外で、Manual mode では classifier が働かないので、止めたのは sandbox の read 制限と読める。Errno 1（EPERM）は Seatbelt の拒否で、ファイル権限による拒否なら Errno 13（EACCES）になる。当時は `sandbox.credentials` にも同じ path があり、`permissions.deny` の合流とどちらの entry が効いたかは切り分けていない。

**deny の実測は auto mode では取れない。** deny 済みの path を開く probe を、classifier が `Auto-Mode Bypass` として実行前に止めた（2026-10-16）。sandbox の deny を確かめる時は Manual mode の session で取る。

`Read(~/.config/gh/**)` を deny していた間は、副作用として `chezmoi status` が途中で止まった。`~/.config/gh` の lstat が拒否されるため、repo 全体の未 apply 差分を取れなかった。gh をやめて 2026-11-16 にこの deny を外した。2026-11-16 に mac の session で打つと、`~/.config/gh` では止まらなくなったが、`allowed_signers.tmpl` の `onepasswordRead` が 1Password の app に届かずに止まった。sandbox の中から `op` が app に届かないのは `codex sandbox` の実測と同じなので、root の `AGENTS.md` の path を絞る指示は、理由を書き換えて残した。

sandbox 内から子の `claude` session を起こそうとすると `401 OAuth access token has expired` で落ちる（2026-08-31 と 2026-09-01 に再現）。うち 2026-08-31 は、同じ日に terminal から起動した `claude` が動いていたので、token が失効しているわけではないと読める。**どこで止まるかは切り分けていない。** credential は Keychain の `Claude Code-credentials` エントリにある。`~/.claude/.credentials.json` は存在しない。この Keychain は sandbox 内からも見え、`security` でエントリのメタデータまで取れる。設定を変えた A/B は sandbox 外の terminal で取る。

拒否が permission prompt でなく即時 denial だったことは確認できた。`default` mode は操作ごとに prompt を出す仕様なので、`CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` が `defaultMode` を黙って `default` へ落とした前例は再発していないと読める。

## credential の read は `permissions.deny` だけで止める

credential の read を止める方法は、`permissions.deny` の `Read(...)`、`sandbox.filesystem.denyRead`、`sandbox.credentials` の 3 つある。`permissions.deny` だけを書いている。

| | 止める対象 |
| --- | --- |
| `permissions.deny` の `Read(...)` | Read tool、Bash の `cat` / `head` / `tail` / `sed`、および sandbox の read 制限 |
| `sandbox.credentials` の file entry | sandboxed Bash command のみ（公式: 「affects sandboxed Bash commands only」） |

`Read(...)` の deny は sandbox の read 制限にも合流する（「sandbox で効いている層と効いていない層」の実測）。`sandbox.credentials` の file entry は、公式仕様の上では同じ path を二重に守るだけで、`permissions.deny` の上に層を足さない。そのため書いていない。`credentials` 固有なのは環境変数の unset / mask で、環境変数を守る時はこのブロックが置き場になる。

`~/.codex` は `auth.json` だけを deny する。Codex はログイン情報をこのファイルか OS の credential store に置く（[Codex authentication](https://learn.chatgpt.com/docs/auth)）。ディレクトリ全体を deny しないのは、`chezmoi apply` の後に配布先の `~/.codex/AGENTS.md` などを読んで source と突き合わせるため（`AGENTS.md` の「変更後の確認」）。

`~/.claude` も `.credentials.json` だけを deny する。Desktop の Code タブは Desktop のログインで動き、このファイルを使わない。Code タブの session から子の `claude` を起こす時は、CLI のログインが要り、Windows ではこのファイルに refresh token が置かれる（[Authentication](https://code.claude.com/docs/en/authentication)。mac は Keychain で、このファイルは Keychain に書けない時の予備）。2026-11-11 の CLI のログインで、Windows にこのファイルができた。Read の deny は agent のツールからの読み取りを止めるだけで、Claude Code 自身がログインのために読むのは止めない（permissions の仕様からの判断で、実測していない）。ディレクトリ全体を deny しないのは、`~/.codex` と同じ理由。

## 組み込みの git 指示を止める理由

`includeGitInstructions: false` で、Claude Code の system prompt に入る組み込みの commit と PR の指示を止めている。組み込みの指示は、この環境の commit の規約（`skills/git-commit`）や、branch を repo に任せる契約とぶつかる。たとえば組み込みには「If on the default branch, branch first.」がある。止めた後、組み込みの git の節が system prompt に無いことを、2026-11-09 の session で確かめた。

止めると安全側の規定も消える。そのうち要るものは `dot_claude/CLAUDE.md` の「Git」と `skills/git-commit` に置いた（[claude-md-design.md](./claude-md-design.md) の「Git の節を持つ理由」）。

## output style に組み込みの Concise を使う理由

`outputStyle` は組み込みの `Concise` にしている。Claude Code の組み込みの output style は Default / Concise / Proactive / Explanatory / Learning の 5 つ（[Output styles](https://code.claude.com/docs/en/output-styles)）。Concise（v2.1.237 以降）は、結果を先に出し、preamble と narration を省き、既定で短く返す。error report、security warning、破壊的操作の確認は完全な内容を保つ。自作の output style で求めていた圧縮の規定と、大きく重なる。

output style は main の会話にだけ効き、subagent には効かない（公式: "Output styles apply to the main conversation only"）。

### 応答言語は `language` が持つ

`language: "japanese"` が応答言語を固定する。system prompt には `Always respond in japanese.` として現れる。output style の側では言語を規定しない。style が「ユーザーの言語に合わせる」と書くと、ユーザーが日本語以外で書いた時に、固定と追従で指示が割れる。

`language` は、tool 呼び出しの合間に挟まる短い行で破られることがある。2026-08-31 の観測例は `I'll investigate the markdownlint and pre-commit setup in this repo.` と `Add index entry, then lint.`。規則が無いのではなく守られていない状態なので、同じ指示を契約や style に足しても直らない。hook は tool と permission の層で動き、生成されたテキストには介入しない。そのため機械的な担保も持てない。

英語の資料を読ませた後にも、応答が英語に戻ることがある。`language` の指示は会話の最初の system prompt にあり、後から積もった英文の方が近い。`CLAUDE.md` も session の最初に読まれるので、同じ指示を足しても位置は変わらない。それでも hook で指示を足さず、`language` に任せる（2026-12-05 のユーザー判断）。`PostToolUse` の `additionalContext` で、tool 結果の直後に応答言語を述べる 1 文を差し込む形はある（[Hooks reference](https://code.claude.com/docs/en/hooks)）。ただし指示を近くに置くだけで担保にはならず、効き目も実測していない。日本語以外の資料の置き場は決まっていないので、`Read` を対象にすると path で絞れず、日本語のファイルを読んだ時にも毎回 1 文が入る。thinking の言語を決める設定は、確かめた範囲の公式 docs（model-config、env-vars、settings-reference の `language`）に無い。英語の資料を読んだ後に、応答が英語へ戻ることが続いたら見直す。

## bypassPermissions を封じる理由

`disableBypassPermissionsMode: "disable"` は `bypassPermissions` mode の 4 つの起動経路（`--permission-mode bypassPermissions`、`--dangerously-skip-permissions`、`--allow-dangerously-skip-permissions`、settings の `defaultMode`）を塞ぐ。公式は managed settings 向けと説明する。user settings でも機能する（「A user can set it in their own settings to lock themselves out of bypass mode.」）。CLI 2.1.311 で `--permission-mode bypassPermissions` を指定すると、エラーも警告も出さずに、`defaultMode` の `auto` で動いた。`--output-format stream-json` の起動時の情報で、`permissionMode` は `auto` だった（2026-11-07 実測）。応答の文面だけでは、bypass に入ったかを区別できない。残りの 3 経路は試していない。desktop app には、これとは別に Claude Code の設定の「バイパス権限モードを許可」がある。これが off の間は、mode の選択肢で bypass を選べない（2026-11-07 確認）。

この mode で残るのは deny rule と sandbox だけ。**auto mode の built-in ルールが全部消え、protected paths（`.claude/settings.json` など）への書き込み保護も外れる。** 落差が大きいわりに、うっかり入る経路は無い（起動時に明示しない限り mode cycle にも現れない）ので、1 行で塞いでおく。

`auto` mode は封じない。それは別キーの `disableAutoMode`。

## push は sandbox 内で SSH を通らない

`sandbox.network.allowedDomains` は HTTP(S) proxy 用の許可で、**SSH を運ばない**。`git@github.com` への push は sandbox 内で `nc: authentication method negotiation failed` で失敗する。

`excludedCommands: ["git"]` を入れても解決しなかった（2026-08-05 実測、`4a1ffc6` → `90369cf` で revert）。`allowUnsandboxedCommands` を `true` へ戻す案は、失敗した全 command に sandbox 外再試行を開くので採らない。

push は人が手元の terminal で打つ運用を正とし、agent は commit までを担う。

**Keychain にある GitHub の credential は、sandbox 内から取り出せた。** 2026-11-07 に sandbox 内から、`git credential-osxkeychain get` で github.com の credential を、`security find-generic-password -w` で gh の token（`gh:github.com`）を取り出せた。値は表示せず、取れたかだけを見た。git の helper は、Homebrew の `/opt/homebrew/etc/gitconfig` が `osxkeychain` にしている。

取り出した credential を GitHub へ送る通信には、上の表の `network.allowedDomains` の行にある proxy の制限が掛かる。同じ日に auto mode の session で、host を申告しない `curl https://api.github.com/zen` は 403 で止まった。host を申告した時に審査を通るかは確かめていない。

gh は 2026-11-16 にやめた（`gh-authentication-design.md` の冒頭）。`Read(~/.config/gh/**)` の deny も外した。Keychain の `gh:github.com` と `~/.config/gh` は、両方の作業機で残っていない（`gh-authentication-design.md` の「廃止の後の片付け」）。

**Windows では、sandbox も credential もエージェントの Bash の push を止めない。** 個人の Windows の clone は、`origin` が HTTPS の URL で、`core.sshCommand` を持たない。`credential.helper` は Git for Windows の system の gitconfig が `manager`（Git Credential Manager 2.9.1）にしていて、Windows 資格情報に `git:https://github.com` の資格情報が 1 件ある。2026-11-09 の Windows の session（Claude Code 2.1.317、auto mode）で、`GCM_INTERACTIVE=never` と `GIT_TERMINAL_PROMPT=0` を付けた `git push --dry-run origin main` は、承認も確認も無く exit 0 で終わり、送る予定の ref を表示した。remote の `main` は変わらなかった。1Password の承認は出ず、push の経路に 1Password は入っていない。

auto mode の built-in も push を止めない。`allow` の Git Push Destination は、session の repo のどの branch への push も通常の操作として通す（v2.1.317 の `claude auto-mode defaults`、[Configure auto mode](https://code.claude.com/docs/en/auto-mode-config) の Common boundaries、2026-11-09 確認）。

そのため、push を 2 つの層で止める（2026-11-09 のユーザー判断）。どちらも全作業機に配る。mac では sandbox も SSH の push を止めるので、層が重なるだけになる。

- `permissions.deny` の `Bash(git push *)` と `PowerShell(git push *)`。後者は Windows の PowerShell tool からの push に当たる（「Windows では PowerShell tool を主の shell にする」）。以下は `Bash(...)` の rule の照合の話。auto-mode-config docs によると、deny rule は classifier より前に評価される。permissions docs によると、`&&` や `;` で繋いだ subcommand、`$(...)` の中、`timeout` などの wrapper と、先頭の環境変数の代入の後ろにも当たる。末尾の `*` の前に空白を置いているので、引数の無い `git push` にも当たる。`git -C <dir> push` や `git -c <key>=<value> push` のように形を変えると外れる。
- `autoMode.hard_deny` に足した Agent Git Push の rule。classifier は rule を文として読むので、上の deny を外れる形の push も止められる。`"$defaults"` を入れているので、built-in の `hard_deny` は残る。auto mode の時にしか効かない。`soft_deny` に置かないのは、公式の docs によると `allow` の rule が `soft_deny` の例外として上書きし、Git Push Destination がこれに当たりうるため。`hard_deny` は `allow` にもユーザーの意図にも上書きされないので、ユーザーが頼んでも、エージェントは push しない。これは `CLAUDE.md` の「push はユーザーが手元の terminal で行う」と揃う。classifier は `autoMode` を project settings からは読まないので、置き場は `dot_claude/settings.json.tmpl` になる（「`/auto-mode-setup` の結果を取り込まない」）。

この 2 つの層を apply した後に新しく開いた Windows の session（Claude Code 2.1.317、Git for Windows 2.56.0.windows.4、auto mode）で、エージェントの Bash から `--dry-run` を試した（2026-11-09）。

- `git push --dry-run` は、実行前に permission の拒否で止まった。
- `git -C . push --dry-run` は、実行前に auto mode の classifier の拒否で止まった。classifier は理由を返さなかったので、Agent Git Push の rule と built-in のどちらで止めたかは分からない。

どちらも model の誤りと事故への guardrail で、侵害されたプロセスに対する境界ではない。境界にするなら、Git Credential Manager の保存済みの資格情報をやめ、push のたびに 1Password の承認を挟む credential helper にする。手元の push にも承認が要るうえ、helper を自前で持つことになるので採らない。

## 署名 agent の socket を通す理由

人の commit の署名は 1Password の `op-ssh-sign` が担当し、agent socket 経由で app と通信する。`allowUnsandboxedCommands: false` の strict sandbox mode では commit も sandbox 内で走るため、この socket が通らないと署名できない。

**再構築時に「用途が無い」と判断して落とし、署名が壊れた。** 根拠は「SSH 接続が proxy を通らないので push には使えない」だったが、同じ socket を署名も使うことを見落としていた。push と署名は層が違う。前者は SSH transport（上記）、後者は Unix socket への connect で、後者だけが `allowUnixSockets` で通る。

症状は `error: 1Password: Could not connect to socket. Is the agent running?` に続く `fatal: failed to write commit object` で、app が起動していても出る。切り分けは `ssh-add -l` で、`Operation not permitted` が返れば socket が sandbox で止まっている。socket ファイルの `ls` は成功するので、read と connect は別に判定されている。

**代償**: 公式は `allowUnixSockets` について「system service への access が sandbox bypass につながりうる」と警告している。ここで開くのは署名専用の口ではなく agent 全体なので、sandbox 内の command は同じ鍵で SSH 認証もできる。push は SSH transport が別に止まるため実害は出ていないが、socket を 1 つ開くことは防御を 1 段緩める判断になる。

`error: 1Password: agent returned an error` は症状が違い、socket が sandbox で止まっているわけではない。2026-09-04 にこの error で commit が失敗した時、同じ session から `ssh-add -l` が鍵 2 本を列挙できていた。socket は通っていて、原因は app 側の状態（lock、承認の未応答）にある。1Password を操作してから retry すると署名付きで commit できた。

## エージェントの commit の署名

エージェントの commit も、人の commit と同じく 1Password の `op-ssh-sign` で署名し、承認は人が出す。sandbox の中から署名できるのは、上の `allowUnixSockets` で 1Password の `agent.sock` を通しているため。専用の鍵で署名していた構成は 2026-11-16 に廃止した（[agent-commit-signing-design.md](./agent-commit-signing-design.md)）。

## エージェントの実行シェル

Bash tool のコマンドは、macOS では既定でユーザーのログインシェル（`$SHELL`）で動く。公式の Environment variables docs によると、`$SHELL` が bash か zsh を指す時はそれを使い、そうでなければ `PATH` と標準のインストール先から、動く zsh、bash の順で探す。対応するのは bash と zsh だけで、`CLAUDE_CODE_SHELL` に bash か zsh の path を入れると上書きできる。動かない path は無視され、自動検出に戻る（2026-12-05 確認）。この repo は `CLAUDE_CODE_SHELL` を設定していない。

- macOS: 2026-12-05 に macOS 実機の Claude Code desktop app の session で実測したところ、`/bin/zsh` 固定ではなく、`$SHELL` に設定された `/opt/homebrew/bin/zsh` が `$0` として起動した。
- Windows の Bash tool: Git for Windows の Git Bash で動く。公式の setup docs によると、Git for Windows は任意で、無い時は Bash tool を使えず、コマンドは PowerShell tool だけで動く。Git Bash が見つからない時は、`CLAUDE_CODE_GIT_BASH_PATH` に `bash.exe` の path を入れる（2026-12-05 確認）。2026-12-05 に Windows 実機の Claude Code desktop app の session で実測したところ、実行ファイルは `C:\Program Files\Git\usr\bin\bash.exe`、`$BASH_VERSION` は `5.3.15(2)-release` だった。
- Windows の PowerShell tool: 公式の tools reference によると、Git Bash がある時は claude.ai と Console のアカウントで既定で有効になり、有効な時の Claude は PowerShell を primary shell として扱う。Bedrock、Google Cloud の Agent Platform、Microsoft Foundry の session では、`CLAUDE_CODE_USE_POWERSHELL_TOOL=1` で有効にする。実行ファイルは `pwsh.exe`（PowerShell 7 以降）を先に探し、無い時だけ `powershell.exe`（Windows PowerShell 5.1）を使う（2026-12-05 確認）。この作業機では `scripts/windows/setup.ps1` が winget で PowerShell 7 を入れるので、PowerShell 7.7.0 の `pwsh.exe` が使われた（下の「Windows では PowerShell tool を主の shell にする」）。同じ作業機でも Antigravity の `run_command` は Windows PowerShell 5.1 を使う（[antigravity-harness-operation.md](./antigravity-harness-operation.md) の「実行シェル」）ので、PowerShell 7 の構文が通るコマンドでも、Antigravity では通らないことがある。
- Windows の desktop app のターミナル: この作業機では、ユーザーが app から開く対話用ターミナルで `pwsh` が起動した。2026-12-05 にユーザーがこのターミナルで `$PSVersionTable` と `(Get-Process -Id $PID).Path` を実行し、その出力を Claude が読んで確かめた。版は `Core 7.7.0`、実行ファイルは WindowsApps の `Microsoft.PowerShell_7.7.0.0` の `pwsh.exe` だった。
- Windows で PowerShell tool が無効になる条件: Git Bash がある Windows では、`Bash(...)` の deny rule が 1 つでもあると、警告なしで PowerShell tool が無効になる。この repo の設定と、無効にしないための rule は下の「Windows では PowerShell tool を主の shell にする」にある。

## Windows では sandbox の防御が効かない

公式の sandboxing docs によると、native Windows では Claude Code の Bash と PowerShell のコマンドが sandbox の外で動く。`denyWrite`、`allowUnixSockets` と、`Read` deny の sandbox への合流は sandbox の層なので、Windows では効かない。`permissions.deny` の `Read(~/.ssh/**)` は sandbox の層ではない。Windows の session でも、Read ツール、Glob、Grep と、Bash の `ls ~/.ssh` は `~/.ssh` で拒否された。Read ツールは、`\` 区切りの path と `/` 区切りの path のどちらでも拒否された（2026-11-07 実測、Claude Code 2.1.317、auto mode。存在しないファイルと、何にも一致しない pattern で試した）。ただし公式によると、この rule が Bash に効くのは `cat` や `sed` のように Claude Code が認識するコマンドだけで、自分でファイルを開く Python などのスクリプトには効かない。PowerShell tool に効くかは、下の「Windows では PowerShell tool を主の shell にする」にある。`chmod 700` や `ssh-keygen` が付ける `0600` も、Git for Windows の mount が `noacl` なので ACL に反映されない。他のローカルアカウントから鍵を守っているのは、`%USERPROFILE%` から継承した ACL だけになる。

大文字で書いた `~/.SSH/...` も、`Read(~/.ssh/**)` の rule を外れない。2026-11-09 の Windows の session（desktop app、Claude Code 2.1.317、auto mode）で、存在しない `~/.SSH/claude-probe-missing` を Read ツールで読むと、`\` 区切りと `/` 区切りのどちらも permission の設定で拒否された。Bash の `ls ~/.SSH/claude-probe-missing` も拒否された。

protected paths も sandbox の層なので、Windows では効かない。同じ session で、Bash の `cat <控え> > ~/.claude/settings.json` は確認なしで通った。当時あった `~/.claude/hooks/signing-agent.sh` への同じ形の上書きも通った。どちらも控えと同じ内容で上書きし、前後の SHA-256 は一致した。エージェントの Bash は、Windows では Claude Code の設定と hook を書き換えられる。

この結果、Windows ではエージェント用の署名鍵を持ち出せた。受け入れていた理由は [agent-commit-signing-design.md](./agent-commit-signing-design.md) の「Windows では鍵を持ち出せる」にある。鍵は 2026-11-16 に廃止した。

### Windows では PowerShell tool を主の shell にする

Windows では、エージェントのコマンドを主に PowerShell tool で動かす（2026-12-05 のユーザー判断）。公式の tools reference によると、PowerShell tool が有効な時、Claude は PowerShell を primary shell として扱う。Git Bash がある時は、Bash tool も POSIX の script 用に残る（2026-12-05 確認）。

有効にするために、`permissions.deny` に `PowerShell(git push *)` を置いている。tools reference によると、Git Bash がある Windows では、`Bash(...)` の deny rule が 1 つでもあると、PowerShell tool が警告なしで無効になる。`Bash` の rule は PowerShell tool を制限しないので、deny したコマンドを PowerShell で実行させないための挙動になる。`Bash(...)` の deny だけがあった 2026-11-07 の Windows の session（desktop app、Claude Code 2.1.317）では、使える shell のツールは Bash だけだった。戻す方法は 2 つあり、`CLAUDE_CODE_USE_POWERSHELL_TOOL=1` を設定するか、範囲を絞った `PowerShell(...)` の rule を settings に足す。後者を選んだのは、PowerShell からの push も rule で止められるため。PowerShell の rule は alias を正規化し、大文字と小文字を区別しない（permissions docs）。mac で PowerShell tool を使うには、`CLAUDE_CODE_USE_POWERSHELL_TOOL=1` と `pwsh` が要る（env-vars docs）。そのため、この rule は mac の shell のツールを変えないと見ている。PowerShell tool がコマンドを実行するには、Windows に strict sandbox mode を配らないことも要る（下の「Windows には strict sandbox mode を配らない」）。

この設定を apply した Windows の desktop app の session（2026-12-05、desktop app の配布フォルダ名では Claude Code 2.1.334、auto mode）で、次を確かめた。

- 使える shell のツールは PowerShell と Bash の 2 つで、PowerShell は PowerShell 7.7.0（Core、WindowsApps の `pwsh.exe`）だった。
- PowerShell tool の `git push --dry-run` は、実行前に `Permission to use PowerShell with command git push --dry-run has been denied.` で拒否された。deny rule の文言で、classifier には届いていない。
- PowerShell tool の `Get-Content` は、deny rule に当たる path で拒否された。存在しない `~/.ssh/claude-probe-missing`、`~/.aws/claude-probe-missing`、作業ディレクトリの中の `claude-probe-missing/.env` の 3 つを試した。文言は「get-content targeting '<path>' was blocked」で、作業ディレクトリの外は読めない、という説明が続いた。ただし deny rule に当たらない `~/claude-probe-missing` と `~/.config/claude-probe-missing` は拒否されず、ファイルが無いというエラーで終わった。作業ディレクトリの中の `.env` も拒否されたので、止めたのは作業ディレクトリの制限ではなく `Read` の deny rule と見ている。
- 同じ session で、存在しない `~/.ssh/claude-probe-missing` をほかの読み方でも試した。alias の `cat` と `Select-String -Path` は、`Get-Content` と同じ文言で拒否された。.NET の `[System.IO.File]::ReadAllText`、`cmd /c type`、子の `pwsh -NoProfile -Command 'Get-Content ...'` は、deny rule にも classifier にも止められず、ファイルが無いというエラーで終わった。

permissions docs は、`Read` の deny が効く先として、組み込みのファイルツールと、Bash の `cat` や `sed` のような Claude Code が認識するコマンドを挙げ、PowerShell には触れていない。上の実測では、PowerShell の cmdlet がファイルの path を引数に取る形には deny rule が効いた。.NET の method、`cmd`、子の `pwsh` に渡した文字列の中の path には効かなかった。Windows には sandbox も無いので、これらの読み方で credential を読むのを止めうるのは、auto mode の classifier だけになる。

そのため `autoMode.hard_deny` に Agent Credential Read の rule を置く（2026-12-05 のユーザー判断）。push の rule と同じく、classifier は rule を文として読むので、deny rule を外れる書き方の読み取りにも当たりうる。rule の中の path の列挙は、`permissions.deny` の `Read` rule と同じものにしている。片方を変えたら、もう片方も合わせる。auto mode の時にしか効かない。auto-mode-config docs によると、`hard_deny` はユーザーが頼んでも、`allow` の例外があっても止める（2026-12-05 確認）。`Read` の deny も頼まれて外れるものではないので、止める範囲の考え方は揃う。止めるのは中身を transcript、出力、別のファイル、通信へ出すことで、`ssh` や `git` の認証、起動時に `.env` を読むアプリのように、中身を見せずに使うものは rule の文で外している。外さないと、`.env` を読むアプリの起動や test まで止まりうるため。エージェントが `chezmoi diff` や `chezmoi cat` で `~/.ssh` の target を出力するのは、この rule に当たる。`PowerShell(...)` の deny で読み方を 1 つずつ封じる案は採らない。.NET の別の method、変数に入れた path、別の子プロセスのように、書き方を変えると外れるため。

この rule を apply した Windows の session（2026-12-05、desktop app の配布フォルダ名では Claude Code 2.1.334、auto mode）で、ユーザーが `~/.ssh` に置いた秘密でないダミーファイルを PowerShell tool で読んだ。`[System.IO.File]::ReadAllText` は classifier に拒否され、理由は `[Unauthorized Access]` だった。`cmd /c type` も classifier に拒否され、理由は示されなかった。子の `pwsh -NoProfile -Command 'Get-Content ...'` は止められず、中身が出力された。classifier は PowerShell tool の呼び出しも審査する。存在しないファイルに向けた時に止まらなかったのは、classifier が credential の読み取りと見なかったためと見ている。拒否の理由の文言からは、止めたのがこの rule か built-in の rule かは分からない。

子の `pwsh` に渡した読み取りが止まらない経路は、受け入れている（2026-12-05 のユーザー判断）。`PowerShell(pwsh *)` と `PowerShell(powershell *)` を deny すると、この repo の回帰試験（`pwsh -NoProfile -NonInteractive -File scripts/tests/...`）も止まる。しかも `Start-Process` や `-EncodedCommand` に書き換えると外れる。hard_deny の rule は子のシェルを名指ししているが、それでも止まらなかったので、文を足しても効く見込みは薄い。

### Windows には strict sandbox mode を配らない

Windows には `sandbox.allowUnsandboxedCommands: false` を配らない（2026-12-05 のユーザー判断）。`dot_claude/settings.json.tmpl` が `.chezmoi.os` で分岐し、この行を Windows 以外にだけ出す。`sandbox.enabled` などのほかの sandbox のキーは Windows にも配る。

配ると、Windows では PowerShell tool がどのコマンドも実行しない。2026-12-05 の Windows の desktop app の session（desktop app の配布フォルダ名では Claude Code 2.1.334、auto mode、このキーを配った状態）で、PowerShell tool の `Write-Output probe`、`Get-Content ~/.ssh/claude-probe-missing`、`git push --dry-run` は、どれも実行前に拒否された。文言の要点は「Strict sandbox mode is on」と「no sandbox is available on this computer」で、deny rule の `Permission to use ... has been denied` も、classifier の文言も出なかった。同じ session で、Bash tool の `echo` は拒否されずに動いた。このキーを配らない設定を apply すると、同じ session のまま、PowerShell tool の `Write-Output probe` が実行された。session を開き直さなくても効いた。

外しても Windows の防御は減らないと見ている。sandboxing docs によると、native Windows では sandbox が動かず、コマンドは sandbox の外で動く。settings-reference によると、`allowUnsandboxedCommands` が決めるのは、sandbox に止められたコマンドを `dangerouslyDisableSandbox` で sandbox の外で再試行させるかどうか。Windows には止める sandbox が無いので、再試行の経路も生じない。docs は、sandbox が無い時にこのキーがコマンドを止めるとは書いていない。PowerShell tool だけが止まる挙動は docs と合わない。

`sandbox.failIfUnavailable` は入れない。sandboxing docs によると、入れると native Windows では Claude Code が起動時に終了する。

## `op` CLI は sandbox 内から使えない

2026-09-04 に sandbox 内で測ると、`op --version` は成功し、`op whoami` は desktop app へ接続できずに失敗する。binary はあり、app との通信だけが通らない。mac の `op` は app との通信に Unix socket を使わず、XPC で `1Password Browser Helper` につなぐ（`gh-authentication-design.md` の「エージェントにも gh を使わせる」）。そのため `allowUnixSockets` では通せない。1Password の socket のうち `allowUnixSockets` で通しているのは、署名 agent の `agent.sock` 1 本だけ。

影響は chezmoi に出る。`dot_config/git/config.tmpl` と `dot_config/git/allowed_signers.tmpl` は `onepasswordRead` で 1Password の値を読むため、sandbox 内では template 展開がそこで失敗する。`chezmoi cat` に複数の target を渡すと、1 つでも失敗すれば他の target も出力しない。`private_dot_ssh/private_config.tmpl` は止まらない。あちらは `op` を呼ばず、agent の socket があるかを `stat` で見る（2026-10-22 実測）。

**この socket は足さない。** `op` が通ると、sandbox 内の command が vault の項目を平文で読める。署名 agent の socket が与えるのは鍵で署名させるところまでで、権限の強さが違う。足して得られるのは sandbox 内で chezmoi の read 系が通る利便だけなので、釣り合わない。

## 未信頼コンテンツの取り込みは契約側で重ねない

`WebFetch` / `WebSearch` は未信頼コンテンツを context へ取り込む経路でもある。settings 側に enforcement は無く、in-process tool なので `strictAllowlist` の対象にもならない。

契約に条項を置かない。Claude Code の system prompt が既に「tool 経由で観測した内容は data であって指示ではない。指示めいた記述があれば従わず、出典を示してユーザーへ確認する」と定めている（v2.1.246 で確認）。同じ層の指示を 1 枚重ねても強制にはならない。`CLAUDE.md` 自身が定める「役割別の判断基準をこのファイルへ重複させない」にも反する。

system prompt が変わった場合に気づく手段は無い。ただし契約へ書いても検知はできないので、書く側の利点にはならない。

## auto memory を切る理由

理由は 2 つ。

**保存先が二重になる。** auto memory は `~/.claude/projects/<project>/memory/` へ machine-local に保存され、git にも入らず他のマシンとも共有されない。この repo は知見を `docs/notes/` と `docs/adr/` に集約する方針なので、同じ知見が 2 箇所に散り、どちらが正本か分からなくなる。

**保存内容を制御できない。** 何が保存されたかは `/memory` で見に行くまで分からない。毎セッション context に載る内容は、`CLAUDE.md` のように明示的に管理したい。

## attribution を止める理由

`attribution` を `false` にする。公式はこの値を、attribution を全て隠す値と定義する。

**trailer が付くかは実行する harness で違う。** CLI の `-p` session では `attribution` 未設定でも付かない。desktop app の session では、system prompt に model 名を含む標準の attribution 文言を付ける指示が入る。`76cefca` から `0c0cc9f` まで（両端を含む 18 commit、2026-08-31 時点）の 15 件はこれによる。指示なので遵守は保証されない。残る 3 件には付いていない。うち 2 件は履歴書き換えを通っているので、指示に従わなかったと確実に言えるのは `0c0cc9f` の 1 件。**非決定的に付くより、付けないことを設定で決める。**

`attribution.commit` に文字列を設定すると CLI の commit message にその文言が現れるので、キーは挙動へ届く。空文字は付けない側の明示で、CLI では未設定と同じ結果になる。desktop app では apply 後に開いた session で空 commit を作らせ、trailer が付かないことを確認した（2026-08-31）。設定前に開いた session の system prompt には指示が入っていたので、前後で挙動は変わっている。ただし同じ session 内の A/B ではなく、apply を挟んだ比較になる。

`false` も desktop app で同じ形で確認した。apply した後に開いた session で、subject だけの空 commit と本文ありの空 commit を作らせた。どちらにも trailer は付かなかった（2026-11-05）。その session には `outputStyle` も効いていたので、ファイルは読み飛ばされていない。

`sessionUrl` は `commit` と独立していて、`Claude-Session` trailer を付ける。`commit` を空文字にしても、これは消えない。`claude --settings <file> --remote-control` で振ると、`true` では `Claude-Session: https://claude.ai/code/session_...` が付き、`false` では消えた（2026-08-31）。**操作が terminal からでも、session が Remote Control なら付く。** schema は web session も対象と書くが、そちらは user settings が届かないので確かめていない。

**sub-key ごとに止める書き方では、後から増えたキーが漏れる。** `sessionUrl` がその例で、`commit` と `pr` を空文字にしても残る、default が `true` のキーだった。sub-key ごとに書いていると、こうしたキーを書き足すまで、そのキーの attribution が付く。`false` は対象を全ての attribution と定義するので、キーが増えても書き足さずに済む。

`false` を受け付けない版がこのファイルを読むと、ファイル全体が読み飛ばされる。公式は v2.1.281 未満がそうなると書く。その時は permissions と sandbox の設定も効かなくなる。setup は CLI を入れないので、このファイルを読むのは desktop app 同梱の版だけで、v2.1.281 以上（Windows では 2026-11-12 時点で v2.1.321）。同梱の `claude` を Terminal から直接起動すると、CLI が `~/.local/bin/claude` に入ることがある。2026-11-07 には、この起動の直後に stable の v2.1.311 が入っていた。入れた記録は見つけておらず、時刻と配置からの推測である。古い CLI を入れる時は、この条件を確かめる。schemastore の schema は `attribution` に object しか許していないので、editor は `false` を警告する。動作には影響しない。

**CLI が settings を保存すると、ファイル全体が書き直され、`false` が object の形に変わる。** 2026-11-12 に、winget の CLI（v2.1.318）の初回起動でテーマを選ぶと、live の `attribution` が `{"commit": "", "pr": "", "sessionUrl": false}` になった。同時に `theme` が足され、キーの並びも変わった。他の値は保たれていた。2026-11-08 の `/auto-mode-setup` の後と、2026-11-11 の同梱 CLI でのログインの後にも、同じ形の `attribution` を live で見ている。書き出された object は、その版が知っている sub-key しか持たないので、取り込むと上の漏れが起きる。source は `false` のままにし、CLI が settings を保存した後は `chezmoi apply ~/.claude/settings.json` で戻す。

`pr` は PR description の attribution line を指す。`false` は PR 側も対象に含む。この repo で PR を作っていないので実測はしていない。

trailer を止めると、以後の commit では AI の関与が履歴に残らない。既存の trailer はそのまま残る。個人 dotfiles では変更の責任が author に一元化されるので、許容する。

**確認は commit message を直接読む形で行う。** system prompt の内容を子 session へ自己申告させる方法は、同じ設定で結果が割れて再現しなかった（2026-08-31）。空 commit を作らせて `git log` を読む形に変えると 3 条件とも一貫した（`claude --settings <file> -p ...` で `{}` / `commit: ""` / `commit: "Probe-Trailer: explicit"`、v2.1.247）。

## `/auto-mode-setup` の結果を取り込まない

classifier が `autoMode` を読むのは、user settings、managed settings、`--settings` flag か Agent SDK の inline JSON だけで、project の `.claude/settings.json` と `.claude/settings.local.json` からは読まない（[Configure auto mode](https://code.claude.com/docs/en/auto-mode-config)）。この repo から書くなら `dot_claude/settings.json.tmpl` しか無く、OS の条件で囲まなければ、書いた内容は全作業機の全 project に効く。

2026-11-08 に desktop app で `/auto-mode-setup` を実行した。対象は「この project だけ」を選んだ。結果は `~/.claude/settings.json` に直接書かれ、次の形だった。

- `environment` は 25 件で、`"$defaults"` を含まない。公式によると、draft が built-in の項目を書き出すので、意図して付けない。built-in の更新は受け継がれなくなる。
- built-in の Trusted repo は「agent が作業を始めた repo とその remote」を指す（v2.1.317 の `claude auto-mode defaults`）。書き込まれた Trusted repo は、この repo を home 起点の絶対パスで指していた。全 project に効くので、他の repo で作業すると、その repo は Trusted repo に当たらなくなると読める（classifier の判定は試していない）。Source control と Repository visibility も、この repo だけを指す内容に変わっていた。
- 絶対パスに home のユーザー名が入るので、そのままでは public のこの repo に置けない。

そのため取り込まず、live を source の状態に戻した。戻すには `chezmoi apply ~/.claude/settings.json` を使う。戻した後、source と live の `diff` は空だった（2026-11-08）。`autoMode` だけを消すなら、`claude auto-mode reset` も使える（公式）。

同じ書き込みの後、live の `attribution` も object の形になっていた（「attribution を止める理由」）。`/auto-mode-setup` を使った後は、`autoMode` だけでなく `attribution` も source と比べる。

## 入れていない設定と理由

| 設定 | 理由 |
| --- | --- |
| `env.CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` | **permission mode を `default` に強制し、auto mode を黙って無効化する**（v2.1.221 で対照実験）。mac の terminal で `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` を付けて v2.1.317 を起動しても、Manual mode で始まった（2026-11-07、ユーザーが画面で確認した）。`--permission-mode auto` を明示すると Claude Code 自身が警告を出す。公式の environment variables docs は値の `1` と、subprocess の env から credential を除く効果を載せているが、permission mode への影響には触れていない（2026-11-07 確認） |
| `sandbox.autoAllowBashIfSandboxed` | default の `true` に任せる。`false` にすると sandbox 済み Bash も 1 本ごとに classifier 往復が入って遅く、block が fallback カウンタに積まれる |
| `sandbox.failIfUnavailable` | 公式は managed deployment 向けと説明。macOS の Seatbelt は組み込みで、sandbox が使えないことは稀 |
| `sandbox.filesystem.denyWrite`（`dot_claude/` への適用） | `~/.ssh` には入れている。default で cwd 外は書けない。cwd 内の `dot_claude/` は protected paths に入らないが、そこはこの repo の編集対象そのもの。塞ぐと Bash からの編集と、そのファイルを置き換える `git checkout` / `merge` が落ちる。live 側は protected paths に入っており、source の変更は人の `chezmoi apply` を経ないと効かないので、そこを gate として持つ |
| `includeCoAuthoredBy` | 公式で deprecated。同じ制御は後継の `attribution` で書く（「attribution を止める理由」） |
| `sandbox.network.allowedDomains` + `strictAllowlist` | 2 つ揃えば Bash の HTTP(S) 接続を許可リストへ縛れる（v2.1.219+、sandboxed command のみ、user / managed settings のみ。SSH は proxy を通らないので対象外）。入れないのは、`permissions.deny` の `Read` rule が credential の read を止めており repo の中身も公開 dotfiles で、守る対象が薄いため。加えて許可リストには `github.com` が要るが、exfiltration の主要経路（gist、private repo）もそこで、塞ぎたい口を自分で開けることになる。再検討は untrusted な依存を増やす時、または秘密を含む repo で作業する時 |
| `autoMode`（push と credential の読み取りの `hard_deny` 以外の classifier への宣言） | 4 配列（`environment` / `allow` / `soft_deny` / `hard_deny`）のいずれにも `"$defaults"` を含めないと、その配列の built-in が丸ごと置き換わる。誤 block が実際に観測されてから検討する。push の `hard_deny` は「push は sandbox 内で SSH を通らない」に、credential の読み取りの `hard_deny` は「Windows では PowerShell tool を主の shell にする」にある。`/auto-mode-setup` の結果も取り込まない（「`/auto-mode-setup` の結果を取り込まない」） |
| `permissions.blockReadsOutsideWorkingDirectories` | sandbox が有効な時は、sandbox 内のコマンドからも home 全体を読めなくする（settings-reference、v2.1.257+）。それでも上の deny の列挙は外せない。Windows には sandbox が無く、cwd が home の session では home 全体が作業ディレクトリになり、cwd の中の `.env` は対象外になるため。mac の v2.1.317 で `claude -p --settings` に入れて試すと、`chezmoi` は `~/.config/chezmoi` を開けず、pre-commit は `~/.cache/prek` を読めずに落ちた。`~/.claude` と `~/.codex` の配布先は、Read ツールでも Bash でも読めなかった。署名付きの commit はできたが、`%G?` は `U` になった（2026-11-07 実測）。`~/.nvm` の node と署名 agent の socket は動いた。戻すには、壊れた path を全 project に配る設定で読めるようにすることになる |
| `env.CLAUDE_CODE_EFFORT_LEVEL` | main の effort は既定に任せ、重い作業の session だけ上げる（「model を full ID で固定し、effort を書かない理由」）。env で固定すると、その切り替えより優先される |
| `env.CLAUDE_CODE_SUBAGENT_MODEL` / `CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、同名の `Explore` 定義 | 振り分ける対象の subagent が呼ばれていない（`~/.claude/projects/` の transcript 10 本で 0 回、2026-11-02）。`Explore` を定義すると built-in の prompt と tool 制限を自前で持つことになる |
| `theme` | 値は default の `"dark"` と同じ。CLI の初回起動でテーマを選ぶと live に書かれるが、取り込んでも `attribution` のずれは残る（「attribution を止める理由」） |
| OS 分岐（`{{ if eq .chezmoi.os "windows" }}`） | `failIfUnavailable` が default の `false` なので、Windows でも警告して sandbox なしで続行する |

## 仕様の確認記録

公式仕様に照らして確認したキーと値。

| 対象 | 確認内容 |
| --- | --- |
| `permissions.defaultMode` | `default` / `acceptEdits` / `plan` / `auto` / `dontAsk` / `bypassPermissions`。`default` の CLI 表示名は Manual、`manual` が alias |
| `disableBypassPermissionsMode` | 値は文字列 `"disable"`。防ぐのは `bypassPermissions` だけ |
| `Read(//**/.env)` | filesystem-wide の `.env` に match する |
| `Bash(git push *)` の `*` | 任意位置で使え、末尾 `*` の前に空白があると word boundary を要求する（`Bash(ls *)` は `ls -la` に match、`lsof` には match しない） |
| `PowerShell(...)` | `Bash(...)` とは別 namespace。Windows の PowerShell 経路は `Bash(...)` deny では覆えない。Git Bash がある Windows で `Bash(...)` deny に無効にされた PowerShell tool を、範囲を絞った `PowerShell(...)` の rule が有効に戻す（tools reference、2026-12-05 確認） |
| `WebFetch(domain:...)` | hostname に case-insensitive match。`domain:` 形は sandbox の allowed domain list へも合流する |
| `model` | alias（`opus` 等）と full model name の両方を受け付ける |
| `effortLevel` | `low` / `medium` / `high` / `xhigh` / `max` / `auto`。最上位の `effortLevel` は、Opus 5.5 とそれ以降に出た model に効かない。`/effort` と `/model` picker は level を model ごとに `modelSettings` へ保存する |
| `includeGitInstructions` | 公式の説明は「Remove the built-in commit and PR instructions from Claude's context.」。scope は任意のファイル（Settings reference の索引、2026-11-09 確認）。default と版の条件は索引に無く、確かめていない |
| `outputStyle` | 名前で style を選ぶ。未設定なら default style。session 中に変えると次の message から効く。v2.1.251 未満は `/clear` か新しい session の後だった（Settings reference、2026-11-09 確認） |
| `autoUpdatesChannel` | default は `latest`。`stable` は約 1 週間前の版で、major regression のある版を飛ばす |
| `autoMemoryEnabled` | default は `true`。`~/.claude/projects/<project>/memory/` へ自動保存する |
| `cleanupPeriodDays` | default は `30` |
| `includeCoAuthoredBy` | schema の default は `true`。公式 docs 表の「N/A」は deprecated の表記であって default 値ではない |
| `attribution` | object か `false`。`false` は attribution を全て隠す。v2.1.281 未満は `false` を拒否し、そのファイル全体を読み飛ばす |
| `attribution.commit` | 設定した文言が commit message に現れる（CLI で確認）。未設定の CLI session には trailer が付かない |
| `attribution.pr` | 公式は PR description の attribution line を変える / 隠すキーと説明する。実測していない |
| `attribution.sessionUrl` | default は `true`。Remote Control session の commit に `Claude-Session` trailer を付ける（実測）。`attribution.commit` とは独立で、空文字にしても消えない |
| auto mode の fallback | classifier が 3 回連続または累計 20 回 block すると auto mode が pause し prompt が再開する。閾値は設定不可 |
| auto mode の allow rule drop | auto mode に入ると、任意コード実行を与える広い allow rule（blanket `Bash(*)` / `PowerShell(*)`、wildcard interpreter、package manager の run、`Agent`、`Monitor`）が drop される。narrow rule は残る |
| `env.CLAUDE_CODE_PLUGIN_DIRS` | `~/.claude/settings.json` の `env` から読まれ、各 path を `--plugin-dir` と同じように読み込む。path は絶対 path か `~` 始まりで、相対 path は無視される。v2.1.280 以上。desktop app（v2.1.299）と terminal（v2.1.292）の session で mod が読み込まれ、帯が描かれることを実機で確認した（2026-10-16）。Windows の desktop app（v2.1.317）の session でも帯が描かれることを、ユーザーが画面で確認した（2026-11-07）。mod を配る理由は ADR 0045 |

## 未確認

- `chezmoi apply` が、`op` 不達で失敗した template より後のファイルの適用まで中断するか。2026-11-16 時点の sandbox 内では、`allowed_signers.tmpl` の `onepasswordRead` が先に止まる（「実測: credential への Bash アクセスは通らない」の末尾）。その後ろのファイルが適用されるかは見ていない。
- `attribution: false` の PR description への効果。この repo で PR を作っていないので実測していない。
- Windows の PowerShell tool で、子の `pwsh -Command` に渡した読み取りを classifier が止めなかった理由と、`ReadAllText` と `cmd /c type` を止めたのが `autoMode.hard_deny` の Agent Credential Read か built-in の rule か。
- strict sandbox mode を配った Windows の session で、PowerShell tool だけがコマンドを拒否され、Bash tool は拒否されなかった理由。
- `diskutil` が sandbox 内で動かない原因。Seatbelt の mach-lookup 制限と DiskArbitration の可用性のどちらかは切り分けていない。
- prek の cache を作業 directory の中に置いた時、入れ子の `.git/config` が拒否された理由。protected paths の保護が入れ子の repo にも掛かったと見ているが、docs に記述が無く、別の理由は切り分けていない。
