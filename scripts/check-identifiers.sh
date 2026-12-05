#!/bin/sh
# prek の pre-commit hook。git-commit skill も同じファイルを使う
# （dot_claude/skills/git-commit/scripts/ の template が include する）。
# staged のファイルの path と追加行に、この作業機の識別子
# （home の絶対パス、ユーザー名、ホスト名）が無いかを調べる。
# 値は実行時に読む。値をこのファイルに書くと、このファイル自体が値を配る。

set -u

fail() {
  echo "check-identifiers: ${1:-staged の差分を取れず}、検査できなかった。" >&2
  exit 1
}

# 削除した path は除く。値を含む path を消す commit を止めないため。
# --no-ext-diff、--no-textconv、--text は、repo の設定や attribute で diff の中身が変わらないようにするため。
# --no-renames は、改名したファイルの中身も追加行として見るため。
staged() {
  git -c core.quotePath=false diff --cached --no-relative --no-renames --diff-filter=d --ignore-submodules=none "$@"
}
patch=$(staged -U0 --no-color --no-ext-diff --no-textconv --text) || fail
names=$(staged --name-only) || fail

# 追加行を「path<TAB>内容」の形にし、追加行の無いファイルのために path だけの行も足す。
# path は header から取るので、git が path をクォートしても中身は検査する。
lines=$(
  printf '%s\n' "$patch" | awk '
    /^diff --git / { hunk = 0; path = ""; next }
    !hunk && /^\+\+\+ / { path = substr($0, 5); sub(/^b\//, "", path); sub(/^"b\//, "\"", path); next }
    /^@@/ { hunk = 1; next }
    hunk && /^\+/ { print path "\t" substr($0, 2) }
  '
  printf '%s\n' "$names"
)

home=${HOME:-}
home=${home%/}
# Windows の Git Bash では HOME が /c/Users/... の形になり、diff の中の C:\Users\... や C:/Users/... に当たらない。
# cygpath がある時だけ、その 2 つの形も home として見る（windows_home_hits）。Windows の path は大文字小文字を区別しないので、照合も区別しない。
home_windows=
home_mixed=
if [ -n "$home" ] && command -v cygpath >/dev/null 2>&1; then
  home_windows=$(cygpath -w -- "$home") || fail "home の Windows の形を求められず"
  home_mixed=$(cygpath -m -- "$home") || fail "home の Windows の形を求められず"
fi
user=${USER:-${USERNAME:-}}
host=$(hostname 2>/dev/null) || host=
host=${host%%.*}

# $1 = 種類、$2 = 値、残りは grep の option。当たった path を 1 行ずつ出す。
hits() {
  kind=$1
  value=$2
  shift 2
  [ -n "$value" ] || return 0
  # grep の exit 1 は当たり無し。2 以上は検査できなかったので、失敗を返す。
  found=$(printf '%s\n' "$lines" | grep "$@" -- "$value")
  [ $? -le 1 ] || return 1
  [ -n "$found" ] || return 0
  printf '%s\n' "$found" | redact_paths "$kind"
}

# Windows の形の home は、後ろに英数字か _ が続く時は当てない。
# 前方一致だけだと、C:\Users\<user>x のような別のアカウントの home も当たるため。PowerShell 版と同じ境界にしている。
windows_home_hits() {
  [ -n "$home_windows" ] || return 0
  found=$(
    printf '%s\n' "$lines" | CHECK_IDENTIFIER_HOME_WINDOWS="$home_windows" CHECK_IDENTIFIER_HOME_MIXED="$home_mixed" awk '
      function bounded(text, value,   at, after) {
        while ((at = index(text, value)) > 0) {
          after = substr(text, at + length(value), 1)
          if (after !~ /[a-z0-9_]/) return 1
          text = substr(text, at + 1)
        }
        return 0
      }
      BEGIN {
        windows = tolower(ENVIRON["CHECK_IDENTIFIER_HOME_WINDOWS"])
        mixed = tolower(ENVIRON["CHECK_IDENTIFIER_HOME_MIXED"])
      }
      { line = tolower($0); if (bounded(line, windows) || bounded(line, mixed)) print }
    '
  ) || return 1
  [ -n "$found" ] || return 0
  printf '%s\n' "$found" | redact_paths home
}

# $1 = 種類。標準入力の当たった行から path を取り、値を伏せて 1 行ずつ出す。
redact_paths() {
  cut -f1 | sort -u |
    CHECK_IDENTIFIER_HOME="$home" CHECK_IDENTIFIER_HOME_WINDOWS="$home_windows" CHECK_IDENTIFIER_HOME_MIXED="$home_mixed" \
      CHECK_IDENTIFIER_USER="$user" CHECK_IDENTIFIER_HOST="$host" awk -v kind="$1" '
      BEGIN {
        # home の各形を user より先に置く。home の中の user の部分を、先に home として伏せるため。
        values[1] = ENVIRON["CHECK_IDENTIFIER_HOME"]; replacements[1] = "~"
        values[2] = ENVIRON["CHECK_IDENTIFIER_HOME_WINDOWS"]; replacements[2] = "~"
        values[3] = ENVIRON["CHECK_IDENTIFIER_HOME_MIXED"]; replacements[3] = "~"
        values[4] = ENVIRON["CHECK_IDENTIFIER_USER"]; replacements[4] = "<user>"
        values[5] = ENVIRON["CHECK_IDENTIFIER_HOST"]; replacements[5] = "<host>"
      }
      {
        path = $0; safe = ""
        # Git の quoted path は escape を解釈し直さず、値を出さない側へ倒す。
        if (path ~ /^"/ || path ~ /[[:cntrl:]]/) { print "  " kind ": <path>"; next }
        while (length(path)) {
          matched = 0
          for (i = 1; i <= 5; i++) {
            size = length(values[i])
            if (!size) continue
            candidate = substr(path, 1, size)
            if ((i == 1 && candidate == values[i]) || (i > 1 && tolower(candidate) == tolower(values[i]))) {
              safe = safe replacements[i]; path = substr(path, size + 1); matched = 1; break
            }
          }
          if (!matched) { safe = safe substr(path, 1, 1); path = substr(path, 2) }
        }
        print "  " kind ": " safe
      }
    '
}
report=$(
  hits home "$home" -F || exit 1
  windows_home_hits || exit 1
  hits user "$user" -i -w -F || exit 1
  hits host "$host" -i -w -F || exit 1
) || fail "識別子を探せず"
# home の形が 2 つ以上当たった path を、1 行にまとめる。順は保つ。
report=$(printf '%s\n' "$report" | awk '!seen[$0]++') || fail "報告をまとめられず"

[ -n "$report" ] || exit 0

# 当たった行の内容は出さない。出すと log や transcript に値が残る。
{
  echo "check-identifiers: staged の path か追加行に、この作業機の識別子がある（home: home の絶対パス、user: ユーザー名、host: ホスト名）。"
  printf '%s\n' "$report"
  echo "値を ~/ や <user> のようなプレースホルダへ置き換え、stage し直してから commit する。"
} >&2
exit 1
