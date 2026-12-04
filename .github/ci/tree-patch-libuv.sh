#!/bin/sh
# devel/libuv: DragonFly でも posix_spawn をやめて fork を使う。送る当て物と
# 同じ物。
#
# DragonFly の libc の posix_spawn は FreeBSD の物を写していて、
# POSIX_SPAWN_SETSIGDEF のとき signal を 1 から _SIG_MAXSIG まで (128 を
# 含む) 既定に戻す。FreeBSD の _SIG_VALID は <= _SIG_MAXSIG だが、DragonFly
# の kernel は < _SIG_MAXSIG で、128 の sigaction が EINVAL になる。libuv は
# sigfillset した集合を渡すので spawn が全部落ち、cmake の bootstrap が
#
#	invalid argument
#	Generator: build tool execution failed
#
# で止まる (pkgsrc の cmake は --bootstrap-system-libuv で木の libuv を使う)。
# 木の当て物には NetBSD で fork を使わせる枝が同じ場所に在り、そこに並べる。
# 作られる package が変わるので PKGREVISION を一つ上げる。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/libuv
P=patch-src_unix_process.c
if grep -q __DragonFly__ "$L/patches/$P"; then
	echo "  libuv: $P は既に DragonFly を扱う。何もしない"
	exit 0
fi
grep -q '^PKGREVISION=	1$' "$L/Makefile" || { echo "!! libuv: PKGREVISION が 1 でない。数え直す" >&2; exit 1; }
cp "$D/tree-patches/libuv-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
sed "s/^SHA1 ($P) = .*/SHA1 ($P) = $h/" "$L/distinfo" > "$L/distinfo.new"
mv "$L/distinfo.new" "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! libuv: distinfo が直らない" >&2; exit 1; }
sed 's/^PKGREVISION=	1$/PKGREVISION=	2/' "$L/Makefile" > "$L/Makefile.new"
mv "$L/Makefile.new" "$L/Makefile"
grep -q '^PKGREVISION=	2$' "$L/Makefile" || { echo "!! libuv: PKGREVISION が上がらない" >&2; exit 1; }
echo "  libuv: DragonFly でも fork を使う当て物を足した (PKGREVISION=2)"
