# git-commit skill の設計

- Date: 2026-12-06
- 出典: [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) の `skills/caveman-commit/SKILL.md` / [Best practices for skill creators](https://agentskills.io/skill-creation/best-practices) / [Extend Claude with skills](https://code.claude.com/docs/en/skills)（2026-11-08 と 2026-11-10 確認。`${CLAUDE_SKILL_DIR}` を含む） / [Using scripts](https://agentskills.io/skill-creation/using-scripts)（2026-11-10 確認） / [Optimizing skill descriptions](https://agentskills.io/skill-creation/optimizing-descriptions) / この repo の commit 履歴の実測 / 使い捨て repo での prek の実測 / Claude Code の session の記録 / 使い捨て repo での skill の版の比較

`git-commit` skill が今の形になっている理由を残す。skill 本体を読んでも分からない前提と実測に絞る。

## 責務が message 生成に留まらない理由

参考にした `caveman-commit` は commit message の生成のみを担い、`git commit` も staging も行わない。この skill は状態の確認から commit の実行と報告までを担う。

message 生成だけに絞ると、止まる条件、staging の規定、staged diff の確認という安全側の規定が失われる。守備範囲が重なるのは message の書式だけなので、その範囲でだけ `caveman-commit` を参照している。

## title の規定

日付を付けていない数値は、2026-08-27 時点の commit 履歴の実測。

- scope を使わない。理由は title の可読性。scope が入ると title が長くなり `git log --oneline` で読み取りにくくなる。全 commit のうち scope 付きは 0 件。
- 英語で書く。全 commit が英語。応答言語が日本語（`settings.json` の `language`）なので、規定が無いと日本語 title を書きうる。「50 文字」の単位も、全角か半角かで実質の長さが倍近く変わって曖昧になる。
- type と `:` の後の空白を含めた title 全体で、50 文字を目安、72 文字を上限にする。2026-11-28 時点で、この repo の直近 300 件は、すべて 72 文字以内。50 文字は目安で、同じ 300 件のうち 164 件が超えている。
- 命令形、末尾ピリオド禁止、emoji 禁止は `caveman-commit` から採った。

文字数は description ではなく title 全体で数える。hook の上限と同じ対象にするため。description で数えると、description を 72 文字以内に収めても、type と `:` の後の空白の分だけ title が上限を超える。2026-11-28 に数えた超過 4 件は、どれもこの形だった。別の repo の commit 3 件（73〜74 文字）と、Claude Code の session の記録に残る試行 1 件（75 文字）で、description はどれも 67〜70 文字だった。

手順 7 で、title の文字数をコマンドで測らせる。title は上限の近くまで長くなることがある（この repo の直近 300 件のうち 9 件が 66 文字以上）。目で数えると数文字ずれて、上限を超える。title の長さを検査する hook の無い repo では、超えた title がそのまま commit に残る。上の別の repo の 3 件がこれに当たる。

- script は同梱しない。測るのは 1 行の長さだけで、コマンド 1 つで済む。Codex は識別子の検査と同じく Windows と macOS で実装が分かれるので、script にすると 2 本を保守することになる。超過した 4 件は長さだけの違反で、形の検査は要らなかった。
- Claude と、macOS の Codex は `awk '{ print length; exit }'` に heredoc で渡す。commit と同じ heredoc の形なので、title の backtick や `'` で quote が崩れない。title は英語で書くので、ASCII の範囲に収まる限り、locale によって byte で数えても文字数と変わらない。Git Bash の awk で、backtick と `'` を含む 68 文字の title が 68 になった（2026-11-28）。
- Codex の Windows は、PowerShell の here-string（`@'` と `'@`）で title を囲み、`.Length` を取る。PowerShell 7 で、同じ title が 68 になった（2026-11-28）。閉じる `'@` の前の改行は、長さに入らない。
- body の折り返しは測らない。body の 72 文字は目安で、超えてもよい（2026-11-28 のユーザー判断）。

形式の検査は repo の commit-msg hook が持つ。この repo では prek の `check-commit-msg` が、type、scope の有無、description の先頭の小文字、末尾のピリオド、72 文字の上限を見る（[lint-and-pre-commit-execution.md](./lint-and-pre-commit-execution.md) の「commit message の title を検査する hook」）。skill の規定は、最初から hook を通る message を書くためのもの。repo が別の形式を決めていればそちらに従うのは、形式の正本が repo の hook の側にあるため。

## body の規定

body には原則 `Why:` を 1〜2 文書く。notes は今の設計しか書かないので（`skills/scribe` の「notes は今の設計を書く」）、変えた直接の理由は commit に残す。複数案を比べた判断は ADR にも残るが、ADR を作らない変更の理由は commit にしか残らない。理由が一般論しか書けない時と、title だけで理由が明らかな変更では省く。一般論の `Why:` は、読む人の判断を何も変えない。

`What:` と `Impact:` は、書く条件を `references/message-format.md` に置いている。2026-08-27 時点で body を持つ commit 66 件の実測は `Why:` 56 / `What:` 56 / `Impact:` 55。ほぼ機械的に 3 点セットで書かれていた。任意の規定が惰性化していたので、ラベルごとに条件を付けている。

`Impact:` の中身は 3 種類に分かれる。

1. 変更がもたらす状態。未完成状態の警告、復元手段、security 境界の変化。`What` では書けない。
2. 変わらないものの明示。「deny rule は依然有効」「sandbox の境界は無傷」など。permissions と sandbox を頻繁に触るこの repo では、「この変更が何を弱めていないか」の記録に実用価値がある。`Why` でも `What` でも書けない。
3. 空振り。`Docs only; no behavior change.` のような内容の無い行。

2 の用途が固有なのでラベルを残し、3 を禁じている。

代替案の枠は持たない。全 commit の body を検索しても、代替案を記録した実例は無い。捨てた案の置き場は scribe の「置き場の選び方」で ADR か notes と定義済みなので、commit body に枠を作ると二重管理になる。採らなかった案の理由が要る場合は `Why:` に含める。

AI 帰属の禁止は skill に書かない。制御点は settings 側にある（下の「Co-authored-by trailer は skill の外で決まる」）。

## footer と issue 参照

git trailer 形式（`Refs: #123` など）を規定する。ただしこの repo では、trailer も `#123` 形式の issue 参照も全 commit で 0 件。個人 dotfiles で issue を運用していないため。規定は残す。skill は user-global で、issue を使う repo でも読まれるため。ただし例には架空の trailer を置かない。

git trailer の仕様はコロンあり・なしの両方を許すが、コロンありに統一する。`Closes #42` は GitHub の自動クローズ構文で、trailer 仕様に寄せる理由がない。

## 止まる条件が手順のステップでない理由

止まる条件は手順全体にかかる制約として、別の節に書いている。手順 2 で確かめるが、後半の 2 つ（分け方が決まらない、1 つのファイルの中に入れる変更と入れない変更が混ざっている）は、範囲を決める段階まで分からない。

混在差分そのものは止まる理由にしない。分割して複数 commit にすれば済む場面が多い。止まるのは、分け方が決まらない時と、1 ファイル内に範囲に入れる変更と入れない変更が混ざりファイル単位で分けられない時。後者は hunk 単位の staging に `git add -p` が要る。`git add -p` は、答えを stdin から流し込めば agent でも動く（2026-11-08 に確認）。それでも使わないのは、答えの順番が hunk の並びとずれた時に、別の hunk が黙って stage されるため。止めてユーザーに委ねる方が安全。

1 ファイルを割る手は `git add -p` だけではない。2026-11-07 の session では、agent が今の版を scratchpad に控え、途中の版を作って順に stage し、1 つの note を 3 つの commit に割った。この手も、1 つのファイルの中に入れない変更が残るので、止まる条件に当たる。worktree のファイルを書き換える手なので、書き戻しを誤ると未 commit の編集を失う。

## 変更の単位

skill は分ける条件と並べて、分けない条件を持つ。2026-11-07 の履歴に、細かすぎる分割が出ていた。変更から機械的に決まる追従を別 commit にした型で、TODO の項目を閉じる commit と、残りの番号を振り直す commit が同じ分に並ぶ組が 4 つある（16:48〜16:59）。閉じる commit だけでは番号が飛ぶ。振り直す commit は 4 本とも、note 内の参照も直している（例: `TODO.md の 9` → `8`）。

分ける軸は目的と type の 2 つ。type を入れているのは、1 commit に 2 つの type が入ると、title の type がどちらかで嘘になるため。

repo の `AGENTS.md` や `CLAUDE.md` が分け方を決めていればそれに従う。skill は user-global で、分け方の運用は repo ごとに違う。

## 単位を論理的な変更に置く理由

type を 1 つに保つために、変更とその理由を書いた doc を別 commit にする案は採らない。1 commit にすると `feat` と `docs` のどちらを名乗っても片方が嘘になる、というのがその案の理由で、この repo では 2026-11-14 まで root `AGENTS.md` の規定として運用していた。

- 主要な project の規定は、単位を論理的な変更に置く。Linux kernel は論理的な変更ごとに patch を分け、各 patch が単独で正当化でき、build と動作が保たれることを求める。Git は、test と doc を、それが扱う変更と一緒に入れる。Google の Small CLs は、関連する test を同じ CL に入れ、refactor は別の CL にする。
- type は主な目的のラベルで、添えた doc や test で嘘にはならない。Conventional Commits の FAQ は、複数の type に当たる commit をできるだけ分けるよう勧めるが、これは目的が複数ある場合の話で、変更に従属する doc を外へ出す根拠にはならない。
- 従属する doc を分けると、間の commit で記述と実態がずれ、`revert` や `cherry-pick` で片方だけが残る。surface の行を `git blame` で辿っても、理由の無い commit に行き着く。

実測の記録のように変更と関係なく成り立つ doc は、従属しないので別 commit にする。

出典: [Submitting patches](https://www.kernel.org/doc/html/latest/process/submitting-patches.html)、[SubmittingPatches](https://git-scm.com/docs/SubmittingPatches)、[Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)、[Small CLs](https://google.github.io/eng-practices/review/developer/small-cls.html)（2026-11-14 確認）。

## 秘密情報の確認方法

目視ではなく staged diff に対する検索で確かめる。diff が長いと目視は漏れる。検索パターンは固定しない。言語や文脈に依存するため。

## 識別子の検査を script で持つ理由

手順 6 は、作業機の識別子（home の絶対パス、ユーザー名、ホスト名）を、skill に同梱した `scripts/check-identifiers.sh` で検査する。`CLAUDE.md` の Privacy 節は全 project に効く契約だが、機械的な検査はこの repo の prek の hook にしか無かった（[lint-and-pre-commit-execution.md](./lint-and-pre-commit-execution.md) の「作業機の識別子を検査する local hook」）。他の repo では、agent が commit のたびにその場でパターンを書いていた。2026-11-10 の session では、9 回の commit の間に、少なくとも 2 通りのパターンを書いた。

- script の正本は repo の `scripts/check-identifiers.sh` で、skill 側の `dot_claude/skills/git-commit/scripts/check-identifiers.sh.tmpl` は chezmoi の `include` で中身を取り込むだけ。複製すると 2 本がずれる。展開した結果が正本とバイト単位で一致することを、`chezmoi cat` と `cmp` で確かめた（2026-11-11、chezmoi v2.74.0）。
- 呼び方は `sh "${CLAUDE_SKILL_DIR}/scripts/..."`。`${CLAUDE_SKILL_DIR}` は、作業ディレクトリに依らず skill の directory を指す（[Extend Claude with skills](https://code.claude.com/docs/en/skills)）。`sh` で呼ぶので、実行 bit は要らない。commit を止める条件は exit 1 ではなく exit 0 以外にしている。`${CLAUDE_SKILL_DIR}` が置き換わらないか、script が配布されていない時、`sh` は script を見つけられず exit 127 で終わる。exit 1 だけを見ると、その場合に検査なしで commit が進む。
- 秘密情報の検索は script にしていない。理由は上の「秘密情報の確認方法」のとおり。
- skill の手順は強制ではない。skill が読み込まれない commit では走らない。`--no-verify` を付けない限り走る prek の hook とは層が違う。この repo では hook と skill の両方が走り、同じ検査が 2 回になるが、害は無い。
- 検査が当たって自分で直せない時は止まる（「止まる条件」）。script はユーザー名を語単位で、大文字と小文字を区別せずに探すので、短いユーザー名では誤検出がありうる。

Windows でも同じ手順で動く。OS で分岐する設定は持たない。

- Windows の Claude Code は、PowerShell tool を主の shell にし、Bash tool（Git Bash）も残している（[claude-code-settings-design.md](./claude-code-settings-design.md) の「Windows では PowerShell tool を主の shell にする」）。Claude 側の skill は PowerShell 版を使わない。Git Bash から sh 版が動くため（次の項目）。PowerShell 版は Codex のために置いている。skill の手順のコマンドは、Bash tool で打たせる。PowerShell tool では手順 6 と 7 が動かないため。PowerShell tool の `PATH` には `sh` が無く、skill の書いたとおりの `sh "<path>/check-identifiers.sh"` は、コマンドが見つからないというエラーで終わる（`$?` は `False`、`$LASTEXITCODE` は空）。exit 0 にはならないので、検査を飛ばして commit に進むことはない。手順 7 の `<<'EOF'` の heredoc は、PowerShell では「リダイレクト演算子の後にファイル指定がありません」のエラーになる。tool の指定を frontmatter でなく本文に書くのは、skills docs の `shell` frontmatter が `` !`command` `` の注入にだけ効き、model が打つコマンドには触れていないため（[Extend Claude with skills](https://code.claude.com/docs/en/skills)、2026-12-05 確認、WebFetch の要約）。同じ使い捨ての repo で、stage した後に Bash tool から同じコマンドを打つと exit 0 になり、そのあと PowerShell tool の `git commit` で署名付きの commit ができた（2026-12-05、desktop app の配布フォルダ名では Claude Code 2.1.334、auto mode）。
- Windows の desktop app では、本文の `${CLAUDE_SKILL_DIR}` は `C:/Users/<user>/.claude/skills/git-commit` のような、ドライブ文字付きの `/` 区切りの path に置き換わった。本文の冒頭に付く base directory の行だけは `\` 区切りだった（2026-11-11、apply 後の新しい session で実測）。その session で、置き換わった path を `sh` で呼ぶと、exit は stage なしで 0、home を含むファイルで 1、存在しない script で 127 だった。`\` 区切りの絶対パスでも `sh` が script を実行できることは、別に確かめた（2026-11-11）。
- mac の desktop app では、本文の `${CLAUDE_SKILL_DIR}` は `/Users/<user>/.claude/skills/git-commit` の絶対パスに置き換わり、base directory の行と同じ形だった。skill の引数に書いた `${CLAUDE_SKILL_DIR}` も同じ path に置き換わった（2026-11-15、apply 後の session で実測）。置き換わった path を sandbox の中の `sh` で呼ぶと、使い捨ての repo で、exit は stage なしで 0、home を含むファイルで 1（種類は `home` と `user`）、存在しない script で 127 だった。
- script が見つからない時は、`sh` 自身のエラーが home の絶対パスを含む。報告に写す時はプレースホルダへ置き換える。
- Git Bash の `$HOME` は `/c/Users/<user>` の形なので、`$HOME` だけでは `C:\Users\<user>` と `C:/Users/<user>` の形に当たらない。そのため script は、`cygpath` がある時だけ、`cygpath -w` と `cygpath -m` で求めた 2 つの形も、大文字と小文字を区別せずに home として探す。後ろに英数字か `_` が続く時は当てず、`C:\Users\<user>x` のような別のアカウントの home を拾わない。PowerShell 版の home の照合も同じ境界にしている。mac には `cygpath` が無いので、mac の検査は変わらない。ユーザー名の検査に任せないのは、profile のフォルダ名が `USERNAME` と違う作業機では、home の path にユーザー名が入らないため。フォルダ名と `USERNAME` が同じこの作業機では、どちらの形もユーザー名の検査が止めた（2026-11-11 と 2026-12-05、使い捨ての repo で `C:\Users\<user>\x` の 1 行を stage。`cygpath` を使う前の script で exit 1、種類は `user`）。今の script は同じファイルを `home` と `user` の両方で止める。Git Bash では `USER` が空で、script は `USERNAME` を読む。
- `sh scripts/tests/check-identifiers.tests.sh` は、Windows の Git Bash（`uname -s` が `MINGW`、`MSYS`、`CYGWIN` で始まる時）では `"` を含む名前のファイルのケースを飛ばす。Windows のファイル名には `"` を使えず、Git Bash でこの名前を作ると、`git add` が pathspec の不一致で終わるため。飛ばさなかった時は、suite がそこで止まっていた。2026-12-05 に Windows の Git Bash で、`cygpath` の偽物で Windows の形を模した 6 ケースを含む 15 ケースが通った。mac では 16 ケースになる。同じ日に、境界の 3 ケースを足した PowerShell 版の 85 ケースも通った。

macOS の Claude Code desktop app の sandbox の中でも、配布済みの sh は動く（2026-11-11 に実測）。script の path は `${CLAUDE_SKILL_DIR}` を通さず、絶対パスで渡した。

- 配布済みの `~/.claude/skills/git-commit/scripts/check-identifiers.sh` を、sandbox の中の `sh` で読めた。`sh scripts/tests/check-identifiers.tests.sh` の 10 ケースは、正本でも、検査対象を配布済みの sh に差し替えた実行でも成功した。
- 使い捨ての repo で配布済みの sh を呼ぶと、exit は stage なしと識別子なしで 0、home・user・host のどれかを含むファイルで 1、存在しない script path で 127 だった。診断に実際の home・user・host は含まれなかった。

Codex の skill も同じ検査を持つが、script の path の解決と Windows の実装が違う（下の「Codex の OS ごとの識別子検査」）。Codex には `${CLAUDE_SKILL_DIR}` が無い。Windows の Codex はコマンドを `pwsh.exe` で包み、sandbox の種類によっては Git for Windows の `bash` を起動できなかった（[codex-harness-operation.md](./codex-harness-operation.md) の「自動署名を入れなかった理由」）。

## 確認の報告に何を見たかを書かせる理由

報告は「staged diff で何を見たか」と「hook の結果」を持つ。「確認した」だけでは、次に読む人が確認の範囲を再現できない。2 種類の確認は性質が違い、単語 1 つの enum に収まらない。

報告は、`lapidary` が直したものと、提案した組み込みの review も持つ。`lapidary` は提案を自分の報告の最後に置くが、手順 4 から呼ばれた時は、最後の報告がこの skill の「出力」の形になる。そこに項目が無いと、提案が落ちる。2026-11-10 の session では、agent の設定（`dot_codex/AGENTS.md`）に触れる commit で、`lapidary` の条件に当たる `/security-review` の提案が報告に出なかった。

## pre-commit hook の実態

この repo の pre-commit hook のうちファイルを書き換えるのは `fix end of files`、`mixed line ending`、`rumdl-check --fix`、`tombi-format`。`trim trailing whitespace` も書き換えるが、`.md` を exclude しており、skill や docs のような主要ファイルには発火しない。commit-msg の段では `check-commit-msg` だけが走る。

自動修正型が発火すると commit が失敗し、修正後の内容が unstaged で残る。差分を確認せずに再 stage すると、hook が何を変えたか分からないまま commit することになる。

skill の Gotchas には一般則だけを置き、上の hook 名は置かない。skill は全 project へ配布されるので、この repo の hook 名は他の project では関係が無い。どの hook がファイルを書き換えたかは、commit が失敗した時の prek の出力に hook 名と `files were modified by this hook` として出るので、名前を事前に知らなくても見分けられる（2026-10-16 に使い捨て repo で `end-of-file-fixer` を発火させて確認）。

## ファイル分担

各ファイルの中身は、それぞれを正本とする。ここには分け方の理由だけを置く。

公式の best practices は 2 つを勧めている。reference は「いつ読むか」を条件で示す。環境固有で常識に反する事実（Gotchas）は `SKILL.md` 側へ置く。後者を reference に置くと、読むべき状況が来たことを認識できない。失敗した時の対応も、Gotchas として `SKILL.md` に置いている。

報告項目も `SKILL.md` に置く。報告は毎回書くもので、reference は必要な時だけ読むもの、という progressive disclosure の区分に従う。これで reference は、`Why:` 以外のラベル、footer、`BREAKING CHANGE` の書式（`message-format.md`）だけになる。

ファイル名に `commit-` prefix を付けないのは、パスが `skills/git-commit/references/` で skill 名が既に文脈を決めているため。`scribe` の reference（`adr-format.md` など）も prefix なし。

Gotchas に入れるのは、この環境で実際に踏んだか踏みかけたもの。ここでいう環境は skill の配布先に共通する実行環境で、この repo だけの事実は入れない（「pre-commit hook の実態」）。列挙は `SKILL.md` を正本とし、ここでは繰り返さない。

`diff <(...)` が sandbox で失敗する件は skill に置いていない。git 固有ではなく sandbox 全般の制約で、commit の手順にも該当する操作が無いため。sandbox 全般の制約を置く surface が無いので、記録をここに残す。`diff <(...)` は sandbox で `/dev/fd/N: Operation not permitted` になる（2026-11-09 にも再現）。比較は一時ファイルへ出力してから行う。

## push skill を持たない理由

Git 操作の skill は `git-commit` だけで、push 用の skill は持たない。sandbox 内から SSH push が通らないため、手順書を用意しても実行できない。通らない仕組みと、試して効かなかった設定は [claude-code-settings-design.md](./claude-code-settings-design.md) の「push は sandbox 内で SSH を通らない」にある。

push は人が手元の terminal で実行し、agent は commit までを担う。この分担は `dot_claude/CLAUDE.md` の「Git」が持つ。skill は push を扱わないと description に書くだけにしている。常時読まれる側に置く理由は [claude-md-design.md](./claude-md-design.md) の「push を契約に書いている理由」にある。

ADR は書かない。3 条件のうち「覆すコストが高い」を満たさない。sandbox の方針が変われば push が通るようになり、その時は再検討する。

## description の重心と境界

依頼語に絞らず、ユーザーが commit という語を出さなくても、作業を Git の履歴に残す流れなら拾う。明示依頼では通ったが、「進めて」「直して」の流れで commit する場面では通っていなかった（2026-08-31 に実測）。一般則は [harness-design-principles.md](./harness-design-principles.md) の「skill description の書き方」にある。

「作業が一段落した時」のような、commit を伴わない区切りは発火の場面に書かない。そこで load されると、commit しない区切りで `lapidary` まで走る。

「push、rebase、amend は扱わない」も description に書いている。description は skill を読む前に見える唯一の面なので、境界はここにも要る。commit の作業には履歴の組み直しが混ざりやすい。2026-08-31 の session では `amend` と `reset` を繰り返し使い、その都度この skill の範囲外だと明示する必要があった。

## 実行条件を skill 本体にも置く理由

description は作業を Git の履歴に残す流れなら skill を通すと広く取り、自動で発火させる。発火した先で commit まで走らないよう、手順の前に「指示された段までしか進まない」を置いている。

`dot_claude/CLAUDE.md` の「Git」も「commit はユーザーに指示された時だけ作る」を持つ。二重に見えるが、効く位置が違う。契約は skill を呼ぶかどうかの判断に効き、skill の条件は load された後に効く。skill 本体が持たないと、load された時点で手順 7 の commit まで止まるものが無い。

発火の側で止める形（description を絞る、`disable-model-invocation: true` を置く）は採らない。commit する流れで staging の規定と秘密情報の検索ごと飛ぶ。一般則は [harness-design-principles.md](./harness-design-principles.md) の「発火面と実行条件を分ける」にある。

## lapidary を手順で呼ぶ理由

手順 4 で、commit する変更の全体を `lapidary` で見直す。`lapidary` は description で commit の前に発火する設計だが、それだけでは発火しない場面が多かった。`lapidary` の description を当時の形にした `a4a2674`（2026-11-07）の後の 4 session（2026-11-07〜08）で、commit を頼む発言を数えた。

- 「見直して commit」のように見直しの語を含む発言は 2 回で、2 回とも `lapidary` が発火した。
- 見直しの語を含まない発言は 6 回。直前に `lapidary` が発火したのは 1 回だった。1 回は、直前の発言で `lapidary` を通した後だった。残る 4 回は、commit する変更に `lapidary` を通さないまま commit した。
- この skill は、commit を実行した発言のすべてで、起動していたか load 済みだった。

確実に load されるこの skill の手順に置くと、`lapidary` の発火を description だけに頼らずに済む。上の 4 回は、どれも同じ session の前の段階で `lapidary` を通しており、その後に変更を足していた。公式の [Extend Claude with skills](https://code.claude.com/docs/en/skills) によると、skill の本文は一度 load されると会話に残り、後の turn で読み直されない。load 済みの skill は、変更が増えても通し直されにくいと見ている。そのため「通したか」を確かめるのでなく、commit を頼まれるたびに、その時 commit する変更の全体を通す形にしている。見直しの後に変更を足した時は、足した分を通し直す。

範囲が複数でも、範囲ごとには分けずに 1 回で通す。理由は 3 つある。

- 見直しは変更セット全体を見る行為で、commit の分け方とは層が違う（[lapidary-skill-design.md](./lapidary-skill-design.md) の「commit の前に通す理由」）。範囲ごとに別々に見ると、ある範囲の変更が別の範囲の記述を古くした箇所を見つける場が消える。
- 範囲ごとに回すと書いていた間に観測した 2 回は、どちらも 1 回だけ通していた。2026-11-09 の session は 5 つの範囲を、2026-11-10 の session は 2 つの範囲を、まとめて 1 回通した。
- 呼び直しても読み込まれるものが無い。公式の Extend Claude with skills によると、同じ内容の skill を呼び直した時は、本文ではなく読み込み済みを示す短い注記が足される。

`lapidary` の観点はここへ写さない。この skill が持つのは、変更の全体を渡して通す 1 段だけ。観点を取り込まない理由は [lapidary-skill-design.md](./lapidary-skill-design.md) の「`git-commit` に組み込まない理由」にある。

## Co-authored-by trailer は skill の外で決まる

skill は trailer を規定していない。付くかどうかは実行する harness の system prompt が決め、制御点は settings の `attribution` にある。この repo では `attribution` で止めている（理由と実測は [claude-code-settings-design.md](./claude-code-settings-design.md)）。

履歴に残る不揃いは skill の不備ではない。

## 作業範囲と実行権限を分ける理由

Codex の `workspace-write` は、書き込み可能な root 内でも `.git` を読取り専用として保護する。worktree の参照先も対象になる。コミットの作業指示だけでは、この境界を越える実行権限は得られない（[Protected paths in writable roots](https://learn.chatgpt.com/docs/agent-approvals-security#protected-paths-in-writable-roots)）。

同じ権限での再実行と、正式な承認を得た実行経路への切替を区別する必要がある。Auto-review は必要な申請を審査するもので、sandbox の権限を広げる設定ではない（[Auto-review](https://learn.chatgpt.com/docs/sandboxing/auto-review)）。Codex の skill は、`git add` と `git commit` をそのコマンドだけに限って申請することと、拒否されたら止まることを Gotchas に持つ。申請の一般的な規定は `dot_codex/AGENTS.md` の「権限」にある。

Claude 側の配布設定は、Windows 以外で `allowUnsandboxedCommands: false` を持つ（Windows に配らない理由は [claude-code-settings-design.md](./claude-code-settings-design.md) の「Windows には strict sandbox mode を配らない」）。公式仕様では sandbox 外への再試行を禁止する設定であり、Codex の承認経路を機械的に移植しない（[Claude Code sandboxing](https://code.claude.com/docs/en/sandboxing)）。Claude 側の skill は、署名の失敗で迂回せず止まることと、再実行を 1 回に限ることを Gotchas に持つ。Antigravity の標準 sandbox もワークスペースの `.git` への書き込み（`index.lock` の作成）や署名プログラム（`op-ssh-sign` など）・hook の起動を拒否するため（2026-12-06 実測）、Antigravity の skill は必要な `git add` と `git commit` をそれぞれ単体で `BypassSandbox: true` で申請し、承認の拒否や sandbox 外での失敗では止まることを Gotchas に持つ。作業指示と実行権限を分け、deny を迂回しない意図は共通にする。

## Codex の OS ごとの識別子検査

Codex と Antigravity は Windows で PowerShell 版、macOS で既存の sh 版を使う。正本は `scripts/check-identifiers.ps1` と `scripts/check-identifiers.sh`。配布用 template は chezmoi の `include` で取り込む。Claude Code と prek は sh 版を使う。検査対象の変更は両実装の回帰確認が必要になる。

Windows の Codex CLI 0.167.0-alpha.3.2、PowerShell 7.6.9、`workspace-write`、Windows sandbox の設定値 `mxc` で、Git 同梱の sh は起動時に `0xC0000142` になった（2026-11-11）。PowerShell 7 は起動できるため、既存の Claude・hook の実装を置き換えず Windows 版を持つ。

Windows の Antigravity 2.0 session（2026-12-05 実測）では、`run_command` が Windows PowerShell `5.1.26100.10068`（`powershell.exe`）で動き、標準 sandbox（AppContainer）内では Git 同梱の `sh.exe` が `0xC0000022` で失敗した。`%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe`（PowerShell `7.7.0` の AppExecutionAlias）も `The file cannot be accessed by the system` で起動できなかった。`powershell.exe`、`Add-Type`、Job Object は標準 sandbox 内で動いたため、正本の PowerShell 版は最低要件を 5.1 にし、Codex は `pwsh`、Antigravity は `powershell` で呼ぶ。

script の場所は読み込んだ SKILL.md を基準に解決し、検査対象 repo のカレントディレクトリは維持する。公式の user scope は `~/.agents/skills` だが、この repo の `~/.codex/skills` の配布先は移行しない。専用の directory 変数や shell の tilde 展開にも依存しない。

両 OS の差分取得は `--ignore-submodules=none` を明示する。Windows 版は連続した追加行の元の LF byte を復元してから decode する。UTF-16 の文字内部の LF byte を捨てないため。追加区間は削除・context・hunk の境界を越えて連結しない。終端改行なしの marker も復元へ反映する。候補は UTF-8・UTF-16 LE/BE・Latin1、UTF-16 の開始位置は 0 と 1。path は別途 UTF-8 で検査する。

Windows 版は追加行用の全体 diff と `--name-only -z` をそれぞれ 1 回取得する。全体 diff は `diff --git` で分割し、内容の所属先は `+++ b/...` から取る。Git の quoted path は byte に戻してから UTF-8 で decode する。ファイルごとの pathspec を使わないため、subdirectory から起動しても root からの path を取り違えない。header のない hunk、行数の不一致、変更名があるのに空の patch は検査不能として終了する。追加行のないファイルの path も name-only の結果で検査する。

両実装の照合条件は同一ではない。home は PowerShell 版では大文字小文字を区別せず、後ろに英数字か `_` が続く時は当てない。sh 版では `$HOME` の形を大文字小文字を区別して前方一致で探し、`cygpath` で求めた Windows の形だけを PowerShell 版と同じ条件で探す。user と host の語境界は、PowerShell 版では `\p{L}`・`\p{N}`・`_` に隣接しないこと、sh 版では `grep -w` の定義に従う。sh 版の定義は実行環境の locale にも依存する。PowerShell 版は上記の UTF-16 decode を行うが、sh 版は明示的な UTF-16 decode を行わない。

この違いは揃えていない。home の大文字小文字と UTF-16 の decode は、PowerShell 版が sh 版より多く止める向きの違い。語境界は locale によって向きが変わる。たとえば C locale の `grep -w` は ASCII 以外の文字を語の外と見るので、隣に ASCII 以外の文字が付いたユーザー名は、sh 版だけが止める。揃えるには、sh 版に UTF-16 の decode と Unicode の語境界を足すか、PowerShell 版の検出を減らすことになる。前者は POSIX の `sh` と `awk` だけでは書きにくく、後者は Windows で見つけていたものを見逃すようになる。次のどれかが起きたら揃えるかを決め直す。

- どちらかの script の照合の処理を直す時。
- 同じ staged diff が、OS によって通ったり止まったりした commit が実際に起きた時。
- sh 版だけが見逃した識別子が、commit に残った時。

Windows 版は Job Object に所属させた worker へ UTF-8 の JSON で開始指示を送り、その後に Git を起動する。Job の handle は controller だけが保持する。起動と両 stream の byte 回収を合わせて 30 秒、Job の停止確認と stream の後始末は最大 5 秒。親が先に終了しても子孫を Job ごと終了できる。初期化・所属に失敗した場合は Git を起動しない。新しい package は使わず、同梱の C# helper を Add-Type で読み込む。Windows PowerShell 5.1 には `ProcessStartInfo.ArgumentList` が無いため、引数は `CommandLineToArgvW` の逆変換で組み立てて `ProcessStartInfo.Arguments` に渡す。Latin1 は両ランタイムにあるコードページ `28591`（`GetEncoding(28591)`）を使う。

worker は PowerShell 7 では `System.Text.Json.JsonDocument` の `GetString()`、Windows PowerShell 5.1 では `JsonReaderWriterFactory.CreateJsonReader` と `XmlDocument` で JSON の型と文字列を読み出す。どちらも ISO-8601 や `\/Date(...)\/` の形の引数を日付へ変換しない。`ConvertFrom-Json` は 5.1 で `\/Date(...)\/`、7.0〜7.4 で ISO-8601 を変換するため使わない。

両 OS の診断は path の識別子を伏せる。sh 版は既存の awk で環境変数の値を固定文字列として照合し、quoted path や制御文字を含む path は <path> に倒す。正本の修正は Codex・Claude Code・prek に効く。

PowerShell 版は制御文字か `"` を含む path を `<path>` と表示する。Git の生の stderr と例外の詳細も表示しない。

2026-11-11 に PowerShell の全 82 ケースが成功した。subdirectory からの起動、日付形式の path と引数、ESC を含む path の診断、全体 patch の不正な header・hunk・path の拒否を含む。指定の 3 回帰ケースは修正前の実装でそれぞれ失敗し、修正後に成功した。

Windows 版は path の識別子も伏せ、Git の生のエラーを出さない。検査不能も非ゼロ終了にする。実行ポリシーや sandbox を変更して通さない。回帰検査は `powershell -NoProfile -NonInteractive -File scripts/tests/check-identifiers.tests.ps1` と `pwsh -NoProfile -NonInteractive -File scripts/tests/check-identifiers.tests.ps1`。一時 repo を削除し、commit は作らない。2026-11-11 に Windows の 54 ケースが成功した。文字内部に LF byte を含む UTF-16、BOM、終端改行、親終了後の子孫による pipe 保持・子孫の終了、worker の開始前 EOF を含む。別の確認で Job 外の対照プロセスの存続と、生成した一式だけでの起動を確認した。2026-12-05 に引数エスケープの往復を含む 85 ケースが、標準 sandbox 内の Windows PowerShell `5.1.26100.10068` と sandbox 外の PowerShell `7.7.0` の双方で成功した。

2026-11-11 に macOS の Codex `workspace-write` sandbox 内で、`sh scripts/tests/check-identifiers.tests.sh` の 10 ケースが成功した。同じ suite の検査対象だけを配布済み `~/.codex/skills/git-commit/scripts/check-identifiers.sh` に差し替えた実行も成功した。診断の識別子漏えい防止と、`diff.ignoreSubmodules=all` 下の staged gitlink の path 検査を含む。別の一時 repo では、配布済み sh が stage なし・識別子なしで exit 0、実行環境の home を追加した場合に exit 1 を返した。診断に実際の home・user・host が含まれないことも確認した。存在しない script path は exit 127 になった。

chezmoi v2.74.1 の `chezmoi managed --include=files --path-style=absolute` で、Codex の git-commit skill と Claude 側 sh の配布対象を調べた。9 ファイルすべてが実在し、`chezmoi cat` の生成結果と byte 単位で一致した。Codex skill 内に未管理ファイルはなかった。両者の sh は正本とも一致した。

出典: [Build skills](https://learn.chatgpt.com/docs/build-skills)、[Agent Skills Specification](https://agentskills.io/specification)、[Using scripts](https://agentskills.io/skill-creation/using-scripts)、[PowerShell CLI](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_pwsh?view=powershell-7.6)、[git diff](https://git-scm.com/docs/git-diff)（2026-11-11 確認）。Windows の前版は apply 後の実行と、会話履歴を渡さない子 agent での skill 発見・本文の読み取りを確認済み。helper 一式も apply 後に正本との一致と配布先からの 54 ケース成功を確認済み。

Job の根拠: [Windows Job Objects](https://learn.microsoft.com/en-us/windows/win32/procthread/job-objects)（2026-11-11 確認）。

2026-11-11 に Windows、PowerShell 7.6.9、Git 2.56.0.windows.4 で、通常のテキスト 30 ファイルを stage した同じ使い捨て repo の検査を測定した。各実装でウォームアップ 1 回の後、別プロセスで 3 回実行した。ファイルごとの diff 取得では 16.203・16.099・16.378 秒（中央値 16.203 秒）、全体 diff 取得では 1.810・1.833・1.831 秒（中央値 1.831 秒）だった。全実行が exit 0。中央値で約 8.8 倍の速度になった。

2026-11-11 の Windows での sh suite は、sandbox 内では sh の起動が `0xC0000142` で失敗した。

Windows では、sh suite の 10 ケースのうち、`"` を含む名前の fixture の 1 ケースを実行できない。NTFS はファイル名に `"` を持てない。Git Bash は `"` を U+F022 に置き換えた名前でファイルを作るので、`git add` が pathspec 不一致で終わる。作業ファイルを作らずに `git update-index --add --cacheinfo` で index へ直接入れる方法も、Git for Windows の既定の `core.protectNTFS` が `Invalid path` で拒否した。このケースを除いた 9 ケースは成功した（2026-11-16、Git for Windows 2.56.0.windows.4、Claude Code の Bash）。`core.protectNTFS` を外して通すことはせず、suite も変えない（2026-11-16 のユーザー判断）。Windows の Claude Code の git-commit は、この sh 版で検査する（Windows の Codex は PowerShell 版）。`"` を含む path は Windows では作業ツリーにも index にも入らないので、このケースが実行できなくても、Windows で stage されうる path の検査は欠けない。

JSON の根拠: [ConvertFrom-Json](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/convertfrom-json?view=powershell-7.6)、[JsonElement.GetString](https://learn.microsoft.com/en-us/dotnet/api/system.text.json.jsonelement.getstring)（2026-11-11 確認）。

## 未確認

- description の trigger eval は未実施。公式の手順は 20 query × 3 run × 5 iteration の自動ループを想定しており、実行コストが大きい。現状は公式の記述指針（命令形、user intent への焦点、near-miss の明示、1024 文字以内）に照らした手動点検のみ。
- 「進めて」の流れで commit に向かう場面で skill が通るかは未測定。
- 手順 4 が毎回効くかは未測定。2026-11-09 と 2026-11-10 の session では、commit の依頼で手順 4 から `lapidary` が起動した。この skill が load 済みのまま次の commit を頼まれた時に、手順 4 が読み直されるかは確かめていない。
- 「出力」に足した `lapidary` の項目で、提案が報告に出るようになるか。落ちた観測は 2026-11-10 の 1 回だけ。
- Codex で、同じ内容の skill を呼び直した時に本文が読み直されるか。Codex の skill にも同じ手順を入れているが、呼び直しの挙動と 2 回の観測は Claude Code のもの。
- 2026-11-07 の 16:48〜16:59 にある close と renumber の組が、どの session でどう分けられたかは未確認。Claude Code と Codex の session の記録には、log を表示した出力しか残っていない。
