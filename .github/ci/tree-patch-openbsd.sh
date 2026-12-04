#!/bin/sh
# OpenBSD の packages の job で木に当てる物をまとめて当てる。TREE_PATCH は
# 一つしか渡せないので、ここから順に呼ぶ。
#
#   tree-patch-openbsd-all.sh  go-bin、openssl、ncurses (ld.so.hints)
#   tree-patch-pkgconf.sh      pkgconf の unveil の順序。無いと libxml2 の
#                              configure で pkg-config が SIGSEGV する
#   tree-patch-libffi.sh       mmap の ENOTSUP。無いと python314 が _ctypes
#                              の MemoryError で止まる
set -e
D=$(cd "$(dirname "$0")" && pwd)
sh "$D/tree-patch-openbsd-all.sh" "$@"
sh "$D/tree-patch-pkgconf.sh" "$@"
sh "$D/tree-patch-libffi.sh" "$@"
