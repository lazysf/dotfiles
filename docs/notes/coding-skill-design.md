# coding skill の設計

- Date: 2026-12-10
- 出典: [Best practices](https://agentskills.io/skill-creation/best-practices) / [Specification](https://agentskills.io/specification) / [Extend Claude with skills](https://code.claude.com/docs/en/skills) の frontmatter の `paths`（2026-11-10 確認） / [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) v4.9.0 / `dot_claude/skills/coding/` / Windows の作業機の session の記録の集計と、probe skill での `paths` の実測（2026-11-10、Claude Code 2.1.321） / コード生成時の過剰コメントに関するユーザー報告（2026-12-10） / この環境での実測

`coding` skill が今の形になっている理由を残す。skill 本体を読んでも分からない前提と判断に絞る。各項目の直接の理由は、skill の本文がその項目の中に書いている。ここでは繰り返さない。

## 残す基準

skill には、Claude が既定ではしないことだけを置く。Best practices の "Would the agent get this wrong without this instruction?" に答えて、No になる内容は置かない。品質の優先順位や基本原則のように Claude が既定で持つか、`CLAUDE.md` が常時 load で持つ内容は、ここで繰り返さない。

## `paths` を付けない理由

発火は description だけに任せ、Claude Code の frontmatter の `paths` は付けない。`dot_codex/` と `dot_gemini/` の coding と同じ形になる。

`paths` は、一致するファイルを触った時に skill を一覧へ出す。読み込みは起こさず、読み込むかは model が description で決める。一致するファイルを触る前は、skill は一覧に無く、名前で呼んでも `Unknown skill` になる。Bash でファイルを読んでも一覧は届かない（2026-11-10、Claude Code 2.1.321 の probe skill で実測）。

付けても発火は増えなかった。数えたのは、コードファイルを Edit か Write で編集した session のうち、この skill が発火した数。コードファイルは拡張子で判定した。

| 期間 | 作業機 | `paths` | コードを編集した session | 発火 |
| --- | --- | --- | --- | --- |
| 2026-11-01〜11-10 | Windows | 無し | 6 本 | 2 本 |
| 2026-11-10〜12-05 | mac | 有り | 9 本 | 3 本 |

mac の 9 本は、再開した session の記録を別に数えている。発火した 3 本は、すべて別の 1 つの repo の session。この dotfiles の 6 本では、0 本だった。

付けている間は、代償があった。一致するファイルを触るまで skill が model から見えないので、コードを一から書く時は、最初のファイルを skill なしで書いた。列挙に無い拡張子のコードでは、description でも発火しなかった。発火が増えないなら、この代償だけが残る（2026-12-05 のユーザー判断）。

## コメントの量と逃がし先を決めている理由

契約、理由、罠に絞り、書かないものと行数の上限、長い背景の逃がし先を定めている。規定の詳細は `dot_claude/skills/coding/SKILL.md` を正本とし、ここでは繰り返さない。

「『なぜ』を書き、『何を』は書かない」の原則だけでは、コードを書く時に次の 3 つの過剰なコメントが出た（2026-12-10 のユーザー報告）。

- 呼び出し元のファイル名の一覧や、モジュール冒頭での関数・処理手順の列挙。
- すでに `docs/notes/` にある背景、実測値、検討の経緯を 3〜8 行の散文コメントとして写す重複。
- 名前、型、戻り値のリテラルを見れば分かる内部ヘルパーの説明やプロパティの列挙。

公開関数の契約でも名前と型の言い換えを省かせているのは、「引数と戻り値を書く」とだけ定めると、型付きの言語で型情報を自然言語で繰り返すコメントが増えるため。内部モジュールの冒頭やヘルパーを「分かるなら書かず、書く時も 1〜2 行に留める」と上限で書いているのも、行数だけを指定するとファイル名で責務が明らかなモジュールにも冒頭コメントを毎回足す向きに働くため。

3 行以上の新しい背景や比較の逃がし先を `docs/notes/` 固定にせず `scribe` スキルへ繋いでいるのは、この skill が全 project へ配られるため。配布先の repo ごとに設計 doc の置き場や作る条件が異なる。変えた経緯だけなら設計 doc ではなく commit の `Why:` が持つ（[git-commit-skill-design.md](./git-commit-skill-design.md) の「body の規定」）。

## コメント marker を `tradeoff:` にしている理由

marker の書式は `SKILL.md` を正本とする。上限と作り直す条件の両方を書かせているのは、条件が無い marker が、後から読んだ人には放置と区別が付かないため。`rg -i 'tradeoff:'` は marker を集められるが、条件が書かれているかは判定できない。検査は作らず、marker が溜まってから判断する。

security に関わる上限を marker の対象から外した。`CLAUDE.md` の「確認してから進めること」が要求する人への確認を、コメント 1 行が代替する形になるため。`# tradeoff: token 比較は == のまま。timing attack が問題になったら constant-time へ` は、書式としては規約に完全に適合してしまう。marker の作り直す条件は「〜が問題になったら」という事後のトリガで、security ではその時点が侵害後を意味する。

語を `tradeoff:` にしたのは、意図的な簡略化の理由がトレードオフだから。ponytail の `ponytail:` をそのまま使うと、全 project へ配る成果物に外部プロダクト名が残る。ponytail を参照しなくなった後も語だけが残る。

この repo では marker が 0 件（2026-11-09、Markdown を除く tracked file を `rg` で検索）。この repo のコードは Neovim の Lua 設定が大半（tracked file の拡張子で Lua 28 / sh 6 / ts 4）なので、規約が効くのは主に配布先の project になる。
