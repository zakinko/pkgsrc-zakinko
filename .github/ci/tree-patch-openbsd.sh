#!/bin/sh
# OpenBSD の packages の job で木に当てる物をまとめて当てる。TREE_PATCH は
# 一つしか渡せないので、ここから順に呼ぶ。
#
#   ncurses   configure の ldconfig -v が ld.so.hints を /usr/lib だけにする
#             (tree-patch-openbsd-all.sh の中の物と同じ)
#   pkgconf   unveil の順序。無いと libxml2 の configure で pkg-config が
#             SIGSEGV する
#   libffi    mmap の ENOTSUP。無いと python314 が _ctypes の MemoryError で
#             止まる
#
# tree-patch-openbsd-all.sh は go と openssl の当て物も当てるが、openssl の
# 物は今の木に当たらず止まる。mozc の依存には go も openssl の当て物も
# 要らないので、要る物だけを呼ぶ。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
if grep -q 'cf_cv_ld_searchpath' "$TREE/devel/ncurses/Makefile"; then
	echo "  ncurses: 上流に追いついている。何もしない"
else
	patch -f -p0 -d "$TREE" -i "$D/tree-ncurses-openbsd.diff" < /dev/null > /dev/null
	echo "  ncurses: CONFIGURE_ENV.OpenBSD に cf_cv_ld_searchpath=/usr/lib を足した"
fi
sh "$D/tree-patch-pkgconf.sh" "$TREE"
sh "$D/tree-patch-libffi.sh" "$TREE"
