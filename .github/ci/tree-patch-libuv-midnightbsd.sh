#!/bin/sh
# devel/libuv: MidnightBSD を FreeBSD として組む。送る当て物と同じ物。
#
# libuv の configure.ac は OS ごとに組み込む source を AM_CONDITIONAL で
# 決め、FREEBSD は freebsd* だけを見る。MidnightBSD では freebsd.c、
# posix-hrtime.c などが入らないまま libuv.so が出来て、cmake の bootstrap が
#
#	ld-elf.so.1: /usr/pkg/lib/libuv.so.1: Undefined symbol "uv__hrtime"
#
# で止まる。FREEBSD の条件に midnightbsd* を並べる当て物を足す。pkgsrc の
# libuv は pre-configure で autogen.sh を走らせるので configure.ac で足りる。
# 他の OS で作られる物は変わらないので PKGREVISION は動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/libuv
P=patch-configure.ac
if [ -f "$L/patches/$P" ]; then
	echo "  libuv: $P は既に在る。何もしない"
	exit 0
fi
cp "$D/tree-patches/libuv-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
printf 'SHA1 (%s) = %s\n' "$P" "$h" >> "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! libuv: distinfo に $P が入らない" >&2; exit 1; }
echo "  libuv: configure.ac の FREEBSD の条件に midnightbsd* を並べる当て物を足した"
