#!/bin/sh
# devel/libffi: mmap が W|X を ENOTSUP で断る OS でも、RW と RX の二つの
# mapping に切り替える。送る当て物と同じ物。
#
# libffi は closure の領域をまず PROT_WRITE|PROT_EXEC で取り、EPERM か
# EACCES で断られたときだけ二重の mapping に移る。OpenBSD の mmap(2) は
# W|X を ENOTSUP で断るので、移らずに失敗を返す。python314 の build の
# 最後で
#
#	[ERROR] Importing extension '_ctypes' failed!
#	MemoryError
#
# と止まり、python を要る物 (gyp、mozc) が一つも建たない。OpenBSD の ports
# は同じ所を #if 0 で外している。ここでは ENOTSUP を EPERM と同じに扱う。
#
# 木の patch-src_closures.c に hunk を一つ足した物で置き換え、作られる
# package が変わるので PKGREVISION を上げる (cache の古い libffi を使い
# 回さないためでもある)。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/libffi
P=patch-src_closures.c
if grep -q ENOTSUP "$L/patches/$P"; then
	echo "  libffi: $P は既に ENOTSUP を扱う。何もしない"
	exit 0
fi
grep -q '^PKGREVISION=' "$L/Makefile" && { echo "!! libffi: PKGREVISION が既に在る。数え直す" >&2; exit 1; }
cp "$D/tree-patches/libffi-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
sed "s/^SHA1 ($P) = .*/SHA1 ($P) = $h/" "$L/distinfo" > "$L/distinfo.new"
mv "$L/distinfo.new" "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! libffi: distinfo が直らない" >&2; exit 1; }
awk '{ print } /^DISTNAME=/ { print "PKGREVISION=\t1" }' "$L/Makefile" > "$L/Makefile.new"
mv "$L/Makefile.new" "$L/Makefile"
grep -q '^PKGREVISION=	1$' "$L/Makefile" || { echo "!! libffi: PKGREVISION が入らない" >&2; exit 1; }
echo "  libffi: ENOTSUP でも二重の mapping に移る当て物を足した (PKGREVISION=1)"
