#!/bin/bash
# SessionStart hook: 前回セッションの1行概要と未完バックログを表示する。
#
# cwd で切り替える:
#   - cwd == $HOME   → ~/docs/*-brief.md と ~/docs/BACKLOG.md（ホームの引き継ぎ）
#   - それ以外       → $cwd/.history/ を使う（個別プロジェクトの引き継ぎ。skills/session-handover/SKILL.md 参照）。
#                      無ければ作る（ユーザー指示 2026-09-06）。作れない場所なら何もしない
#
# jq は使わない。Windows（Git Bash）には入っていないことが多い。
. "$HOME/.claude/hooks/lib-python.sh"
input=$(cat)
[ -n "$PY" ] || exit 0
cwd=$(printf '%s' "$input" | "$PY" -c 'import json, sys; print(json.load(sys.stdin).get("cwd") or "")' 2>/dev/null | tr -d '\r')
# Windows では cwd が C:/... や C:\... で来るので、$HOME（/c/Users/...）と同じ形にそろえる
if [ -n "$cwd" ] && command -v cygpath > /dev/null 2>&1; then
  cwd=$(cygpath -u "$cwd")
fi
if [ "$cwd" = "$HOME" ]; then
  exec "$PY" "$HOME/.claude/hooks/session-brief.py"
elif [ -n "$cwd" ] && [ -d "$cwd" ]; then
  created=""
  if [ ! -d "$cwd/.history" ]; then
    mkdir "$cwd/.history" 2>/dev/null && created="--created"
  fi
  if [ -d "$cwd/.history" ]; then
    exec "$PY" "$HOME/.claude/hooks/session-brief.py" --history "$cwd/.history" $created
  fi
fi
exit 0
