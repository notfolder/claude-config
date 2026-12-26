#!/bin/sh
# Claude Code のステータスライン: コンテキストの残り率と、5 時間・1 週間の利用制限の使用率を表示する。
# コンテキストは残り 30% 以下で黄色、15% 以下で赤。利用制限は使用 70% 以上で黄色、85% 以上で赤。
# 自動圧縮が有効なら、残り 0% は自動圧縮が始まる目安。
# 応答がまだ無いときなど、値が無い間は「--」と出す。
#
# Mac・Linux・Windows（Git Bash）で動く。jq は使わない（Windows には入っていないことが多い）。
# JSON からは awk で必要な数字だけを取り出す。
#
# 登録: ~/.claude/settings.json の statusLine（マシンごとに書く。settings.json は同期しない）
#   "statusLine": { "type": "command", "command": "sh \"$HOME/.claude/context-statusline.sh\"" }
#
# Orca もステータスラインから利用制限の情報を受け取る。登録できるコマンドは 1 つだけなので、
# Orca のペインで動いているときは、受け取った JSON を Orca のスクリプトにもそのまま渡す。

input=$(cat)

# 色を付けて出す。$1: 文言  $2: 値（空なら --）  $3: 余裕（%）。余裕が少ないほど目立つ色にする。
show() {
  if [ -z "$2" ]; then
    printf '%s --' "$1"
  elif [ "$3" -le 15 ]; then
    printf '\033[31m%s %s%%\033[0m' "$1" "$2"
  elif [ "$3" -le 30 ]; then
    printf '\033[33m%s %s%%\033[0m' "$1" "$2"
  else
    printf '%s %s%%' "$1" "$2"
  fi
}

# 3 つの値を「残り 5時間 1週間」の順に出す。無い値は「-」。
# コンテキストの残りは切り捨て、使用率は切り上げ（余裕を多く見せない向き）。
values=$(printf '%s\n' "$input" | LC_ALL=C awk '
  # obj の中の key の数字を返す。flat が 1 なら、obj の最初の「}」までだけを見る。
  function num(obj, key, flat,    s) {
    if (!match(text, "\"" obj "\"[ \t]*:[ \t]*[{]")) return "-"
    s = substr(text, RSTART + RLENGTH)
    if (flat) sub(/[}].*/, "", s)
    if (!match(s, "\"" key "\"[ \t]*:[ \t]*")) return "-"
    s = substr(s, RSTART + RLENGTH)
    if (!match(s, /^[0-9][0-9.]*([eE][-+]?[0-9]+)?/)) return "-"
    return substr(s, 1, RLENGTH) + 0
  }
  function up(x) { return x == "-" ? x : int(x + 0.999999) }
  { sub(/\r$/, ""); text = text $0 " " }
  END {
    left = num("context_window", "remaining_percentage", 0)
    if (left != "-") left = int(left)
    print left, up(num("five_hour", "used_percentage", 1)), up(num("seven_day", "used_percentage", 1))
  }' 2>/dev/null)
read -r left five week <<EOF
${values:-- - -}
EOF
[ "$left" != - ] || left=
[ "$five" != - ] || five=
[ "$week" != - ] || week=

show 'コンテキスト残り' "$left" "${left:-0}"
printf ' | '
show '5時間 使用' "$five" "$((100 - ${five:-0}))"
printf ' | '
show '1週間 使用' "$week" "$((100 - ${week:-0}))"
printf '\n'

if [ -n "${ORCA_PANE_KEY-}${ORCA_AGENT_PANE-}" ]; then
  orca="$HOME/.orca/agent-hooks/claude-statusline"
  case "${OSTYPE-}$(uname -s 2>/dev/null)" in
    *msys*|*cygwin*|*MINGW*|*MSYS*|*CYGWIN*)
      [ ! -f "$orca.cmd" ] || printf '%s' "$input" | "$orca.cmd" >/dev/null 2>&1 ;;
    *)
      [ ! -x "$orca.sh" ] || printf '%s' "$input" | /bin/sh "$orca.sh" >/dev/null 2>&1 ;;
  esac
fi
exit 0
