#!/bin/sh
# MidnightBSD の job で木に当てる物 (zstd、python314、perl5) をまとめて当てる。TREE_PATCH は一つしか
# 渡せないので、ここから順に呼ぶ。
set -e
D=$(cd "$(dirname "$0")" && pwd)
sh "$D/tree-patch-zstd.sh" "$@"
sh "$D/tree-patch-python314.sh" "$@"
sh "$D/tree-patch-perl5.sh" "$@"
# 探り: perl の Configure が -lm を見つけない。libm の置き場と、
# Configure が探す /usr/lib と /usr/local/lib に何が在るかを出す。
echo "=== 探り: libm の置き場"
ls -l /lib/libm* /usr/lib/libm* /usr/local/lib/libm* 2>&1 || true
ls -l /usr/lib/libpthread* /usr/lib/librt* 2>&1 || true
uname -a
echo "=== 探りなのでここで止める"; exit 1
