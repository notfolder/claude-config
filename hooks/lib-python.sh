# フックから source する。動く Python 3 を探して PY に入れる（見つからなければ PY は空）。
#
# /usr/bin/python3 と決め打ちしない。Windows（Git Bash）にはそのパスが無い。
# Windows の python3 / python は、Python が入っていないと Microsoft Store へ誘導する
# スタブで、実行すると何もせず終了コード 49 で終わる。command -v で見つかるだけでは
# 使えないので、実際に動かして Python 3 かを確かめる。
#
# PYTHONUTF8=1 は、Windows で標準入出力が cp932 になり日本語が化けるのを防ぐ。
# Windows の Python は print で行末に \r を付けるので、出力を bash の変数で受けるときは
# `tr -d '\r'` を通す。
export PYTHONUTF8=1
PY=""
for _c in python3 python py; do
  if command -v "$_c" > /dev/null 2>&1 \
      && "$_c" -c 'import sys; sys.exit(sys.version_info < (3,))' > /dev/null 2>&1; then
    PY="$_c"
    break
  fi
done
unset _c
