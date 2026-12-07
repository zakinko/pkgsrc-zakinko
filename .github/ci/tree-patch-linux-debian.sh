#!/bin/sh
# mk/platform/Linux.mk: Debian の multiarch の header の dir も並べる。送る
# 当て物と同じ物。
#
# Debian の枝は library の dir に /usr/lib/x86_64-linux-gnu などを並べるが、
# header の dir は /usr/include だけのまま。glibc の <getopt.h> は
# getopt_long を宣言せず bits/getopt_ext.h を読むだけで、Debian ではそれが
# /usr/include/x86_64-linux-gnu/bits/ に在る。devel/libgetopt の builtin.mk
# は COMPILER_INCLUDE_DIRS で探すのでそれを見つけられず、pkgsrc の libgetopt
# を入れ、その getopt.h が glibc の物の前に立って emacs の emacsclient.c が
#
#	error: implicit declaration of function 'getopt_long_only'
#
# で止まる (mozc-elisp が要る emacs30-nox11)。library の dir と同じ triplet
# の header の dir を _OPSYS_INCLUDE_DIRS に並べる。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
M=$TREE/mk/platform/Linux.mk
if grep -q '^_OPSYS_INCLUDE_DIRS?=	/usr/include /usr/include/x86_64-linux-gnu' "$M"; then
	echo "  Linux.mk: 既に multiarch の header の dir が在る。何もしない"
	exit 0
fi
patch --dry-run -f -F0 -p0 -d "$TREE" -i "$D/tree-patches/linux-mk-debian-include.diff" < /dev/null > /dev/null \
	|| { echo "!! Linux.mk: 空当てが通らない" >&2; exit 1; }
patch -f -p0 -d "$TREE" -i "$D/tree-patches/linux-mk-debian-include.diff" < /dev/null > /dev/null
rm -f "$M.orig"
echo "  Linux.mk: Debian の multiarch の header の dir を _OPSYS_INCLUDE_DIRS に並べた"
