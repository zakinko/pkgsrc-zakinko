#!/bin/sh
# MidnightBSD の job で木に当てる物 (zstd、python314、perl5、openssl、libuv、cmake、emacs30) をまとめて当てる。TREE_PATCH は一つしか
# 渡せないので、ここから順に呼ぶ。
set -e
D=$(cd "$(dirname "$0")" && pwd)
sh "$D/tree-patch-zstd.sh" "$@"
sh "$D/tree-patch-python314.sh" "$@"
sh "$D/tree-patch-perl5.sh" "$@"
sh "$D/tree-patch-openssl-midnightbsd.sh" "$@"
sh "$D/tree-patch-libuv-midnightbsd.sh" "$@"
sh "$D/tree-patch-cmake-midnightbsd.sh" "$@"
sh "$D/tree-patch-emacs30-midnightbsd.sh" "$@"
