#!/bin/sh
# Claude Code のステータスライン: コンテキストの残り率を表示する。
# 残り 30% 以下は黄色、15% 以下は赤。自動圧縮が有効なら、残り 0% は自動圧縮が始まる目安。
# 応答がまだ無いときなど、値が無い間は「--」と出す。jq を使う。
#
# 登録: ~/.claude/settings.json の statusLine（マシンごとに書く。settings.json は同期しない）
#   "statusLine": { "type": "command", "command": "sh \"$HOME/.claude/context-statusline.sh\"" }
#
# Orca もステータスラインから利用制限の情報を受け取る。登録できるコマンドは 1 つだけなので、
# Orca のペインで動いているときは、受け取った JSON を Orca のスクリプトにもそのまま渡す。

input=$(cat)

left=$(printf '%s' "$input" |
  jq -r '.context_window.remaining_percentage | numbers | floor' 2>/dev/null)

if [ -z "$left" ]; then
  printf 'コンテキスト残り --\n'
elif [ "$left" -le 15 ]; then
  printf '\033[31mコンテキスト残り %s%%\033[0m\n' "$left"
elif [ "$left" -le 30 ]; then
  printf '\033[33mコンテキスト残り %s%%\033[0m\n' "$left"
else
  printf 'コンテキスト残り %s%%\n' "$left"
fi

orca="$HOME/.orca/agent-hooks/claude-statusline.sh"
if [ -n "${ORCA_PANE_KEY-}${ORCA_AGENT_PANE-}" ] && [ -x "$orca" ]; then
  printf '%s' "$input" | /bin/sh "$orca" >/dev/null 2>&1
fi
exit 0
