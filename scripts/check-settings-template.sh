#!/bin/sh
# prek の pre-commit hook。渡された JSON の chezmoi template を今の作業機で展開し、JSON として読めるかを調べる。
# `.tmpl` の file には check-json が掛からないため。展開するのは今の OS の分岐だけ。

set -u

# jq が無い時に、JSON の誤りと取り違えないよう先に止める。
if ! command -v jq >/dev/null 2>&1; then
  echo "check-settings-template: jq が見つからず、展開結果を検査できなかった。" >&2
  exit 1
fi

status=0
for file in "$@"; do
  # template は入力のリダイレクトで渡す。`-` で始まる名前を option と読ませないため。
  if ! rendered=$(chezmoi execute-template < "$file"); then
    echo "check-settings-template: $file を展開できなかった。" >&2
    status=1
    continue
  fi
  # 空出力、複数 JSON の連結、非オブジェクト値を素通りさせないため slurp で単一オブジェクトを検証する。
  if ! printf '%s\n' "$rendered" | jq -s -e 'length == 1 and (.[0] | type == "object")' >/dev/null; then
    echo "check-settings-template: $file の展開結果が単一の JSON オブジェクトとして読めない。" >&2
    status=1
  fi
done

exit "$status"
