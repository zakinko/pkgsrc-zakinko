#!/bin/sh
# DragonFly の packages の job で木に当てる物をまとめて当てる。TREE_PATCH は
# 一つしか渡せないので、ここから順に呼ぶ。
#
#   libuv   posix_spawn の SETSIGDEF が signal 128 で EINVAL。cmake の
#           bootstrap が止まる
#   cmake   SA_RESETHAND が XSI のときだけ見える
set -e
D=$(cd "$(dirname "$0")" && pwd)
sh "$D/tree-patch-libuv.sh" "$@"
sh "$D/tree-patch-cmake.sh" "$@"
