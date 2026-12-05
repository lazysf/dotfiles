#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
root=$(mktemp -d "${TMPDIR:-/tmp}/identifier-sh-tests.XXXXXXXX")
cleanup() {
  case "$root" in "${TMPDIR:-/tmp}"/identifier-sh-tests.*) rm -rf -- "$root" ;; *) exit 1 ;; esac
}
trap cleanup EXIT HUP INT TERM
mkdir "$root/bin"
printf '#!/bin/sh\nprintf "%%s\\n" synthetic-host\n' > "$root/bin/hostname"
chmod +x "$root/bin/hostname"
PATH="$root/bin:$PATH"
HOME=/synthetic/home
USER=synthetic-user
export PATH HOME USER
# Windows の Git Bash では、前半のケースも実物の cygpath を通る。その変換結果も漏れの検査に入れる。
real_windows_home=
real_mixed_home=
if command -v cygpath >/dev/null 2>&1; then
  real_windows_home=$(cygpath -w -- "$HOME")
  real_mixed_home=$(cygpath -m -- "$HOME")
fi
cd "$root"
git init -q
probe() {
  expected=$1
  actual=0
  sh "$script_dir/check-identifiers.sh" > "$root/out" 2> "$root/err" || actual=$?
  [ "$actual" -eq "$expected" ] || { echo 'unexpected checker exit' >&2; exit 1; }
  for value in "$HOME" "$USER" synthetic-host 'C:\synthetic\home' 'C:/synthetic/home' "$real_windows_home" "$real_mixed_home"; do
    [ -n "$value" ] || continue
    if grep -i -F -- "$value" "$root/out" "$root/err" >/dev/null; then echo 'identifier leaked' >&2; exit 1; fi
  done
}
probe 0
printf '%s\n' ordinary > probe.txt
git add -- probe.txt
probe 0
for value in "$HOME" "$USER" synthetic-host; do
  printf '%s\n' "$value" > probe.txt
  git add -- probe.txt
  probe 1
done
printf '%s\n' ordinary > probe.txt
git add -- probe.txt
cases=16
quote_path='synthetic-user"quote.txt'
# Windows のファイル名には " を使えない。Git Bash でこの名前を作ると、git add が pathspec の不一致で終わる。
case $(uname -s) in
  MINGW* | MSYS* | CYGWIN*) quote_path= cases=$((cases - 1)) ;;
esac
for path in synthetic-user.txt SYNTHETIC-HOST.txt ${quote_path:+"$quote_path"}; do
  : > "$path"
  git add -- "$path"
  probe 1
  git rm --cached -q -- "$path"
done
GIT_CONFIG_COUNT=1
GIT_CONFIG_KEY_0=diff.ignoreSubmodules
GIT_CONFIG_VALUE_0=all
export GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0
git update-index --add --cacheinfo 160000,0123456789012345678901234567890123456789,synthetic-user
probe 1
git rm --cached -q -- synthetic-user
git update-index --add --cacheinfo 160000,0123456789012345678901234567890123456789,ordinary-submodule
probe 0
git rm --cached -q -- ordinary-submodule
# ここまでは、mac では cygpath の無い経路を、Windows の Git Bash では実物の cygpath の経路を通る。
# ここからは偽の cygpath を置き、Windows の形の home を決まった値にする。
# 実物の cygpath は /synthetic/home を Git の install 先の下へ変換するので、値が作業機で変わる。
cat > "$root/bin/cygpath" <<'EOF'
#!/bin/sh
case $1 in
  -w) printf '%s\n' 'C:\synthetic\home' ;;
  -m) printf '%s\n' 'C:/synthetic/home' ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$root/bin/cygpath"
probe 0
for value in 'C:\synthetic\home\x' 'c:/SYNTHETIC/home/x' 'C:\synthetic\home x'; do
  printf '%s\n' "$value" > probe.txt
  git add -- probe.txt
  probe 1
  grep -F -- 'home: probe.txt' "$root/err" >/dev/null || { echo 'windows home not reported as home' >&2; exit 1; }
done
# 同じ path に home の形が 2 つ当たっても、報告は 1 行にまとめる。
printf '%s\n' 'C:\synthetic\home' 'C:/synthetic/home' > probe.txt
git add -- probe.txt
probe 1
[ "$(grep -c -F -- 'home: probe.txt' "$root/err")" -eq 1 ] || { echo 'home reported twice' >&2; exit 1; }
# 名前が同じ文字で始まる別のアカウントの home は当てない。
printf '%s\n' 'C:\synthetic\homex\y' > probe.txt
git add -- probe.txt
probe 0
echo "PASS: $cases shell cases"
