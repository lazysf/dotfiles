#!/bin/sh
# prek の pre-commit hook。渡された JSON の chezmoi template を今の作業機で展開し、JSON として読めるかを調べる。
# `.tmpl` の file には check-json が掛からないため。展開するのは今の OS の分岐だけ。

set -u

# node が無い時に、JSON の誤りと取り違えないよう先に止める。
if ! command -v node >/dev/null 2>&1; then
  echo "check-settings-template: node が見つからず、展開結果を検査できなかった。" >&2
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
  # node は repo の lint（npm）が前提にしているので、新しい依存にならない。
  if ! printf '%s\n' "$rendered" | node -e '
    let s = "";
    process.stdin.on("data", (d) => { s += d; });
    process.stdin.on("end", () => {
      try { JSON.parse(s); } catch (e) { console.error(e.message); process.exit(1); }
    });
  '; then
    echo "check-settings-template: $file の展開結果が JSON として読めない。" >&2
    status=1
  fi
done

exit "$status"
