#!/bin/sh
# devel/cmake: DragonFly でも _XOPEN_SOURCE を定める。送る当て物と同じ物。
#
# cmake 4.5 の Source/cmInstrumentationInterrupt.cxx は _POSIX_C_SOURCE を
# 定め、FreeBSD・NetBSD・QNX にだけ _XOPEN_SOURCE 700 を足す。DragonFly の
# sys/signal.h は SA_RESETHAND を __XSI_VISIBLE のときだけ定めるので
#
#	error: 'SA_RESETHAND' was not declared in this scope
#
# で止まる。DragonFly を同じ並びに足す。他の OS で作られる物は変わらない
# ので PKGREVISION は動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/cmake
P=patch-Source_cmInstrumentationInterrupt.cxx
if [ -f "$L/patches/$P" ]; then
	echo "  cmake: $P は既に在る。何もしない"
	exit 0
fi
cp "$D/tree-patches/cmake-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
printf 'SHA1 (%s) = %s\n' "$P" "$h" >> "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! cmake: distinfo に $P が入らない" >&2; exit 1; }
echo "  cmake: DragonFly にも _XOPEN_SOURCE を定める当て物を足した"
