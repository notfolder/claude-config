#!/bin/sh
# Claude Code のステータスライン: コンテキストの残り率と、5 時間・1 週間の利用制限の使用率を表示する。
# コンテキストは残り 30% 以下で黄色、15% 以下で赤。利用制限は使用 70% 以上で黄色、85% 以上で赤。
# 自動圧縮が有効なら、残り 0% は自動圧縮が始まる目安。
# 応答がまだ無いときなど、値が無い間は「--」と出す。jq を使う。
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

# $1: jq のパス  $2: 丸め方。値が無ければ空。
value() {
  printf '%s' "$input" | jq -r "$1 | numbers | $2" 2>/dev/null
}

left=$(value .context_window.remaining_percentage floor)
five=$(value .rate_limits.five_hour.used_percentage ceil)
week=$(value .rate_limits.seven_day.used_percentage ceil)

show 'コンテキスト残り' "$left" "${left:-0}"
printf ' | '
show '5時間 使用' "$five" "$((100 - ${five:-0}))"
printf ' | '
show '1週間 使用' "$week" "$((100 - ${week:-0}))"
printf '\n'

orca="$HOME/.orca/agent-hooks/claude-statusline.sh"
if [ -n "${ORCA_PANE_KEY-}${ORCA_AGENT_PANE-}" ] && [ -x "$orca" ]; then
  printf '%s' "$input" | /bin/sh "$orca" >/dev/null 2>&1
fi
exit 0
