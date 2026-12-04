#!/bin/sh
# devel/gyp: Darwin では ninja の生成器でも Apple の libtool を使う。送る
# 当て物と同じ物。
#
# 木の patch-pylib_gyp_generator_make.py は make の生成器に
# /usr/bin/libtool を名指しさせているが、ninja の生成器は "libtool" を
# PATH から引く。pkgsrc の libtool が先に在ると、静的 library の段が
#
#	libtool:   error: unrecognised option: '-static'
#
# で止まる (mozc の libabsl_crc.a)。make と同じく /usr/bin/libtool を
# 名指しする当て物を足す。生成される物が変わるので PKGREVISION を上げる。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/gyp
P=patch-pylib_gyp_generator_ninja.py
if [ -f "$L/patches/$P" ]; then
	echo "  gyp: $P は既に在る。何もしない"
	exit 0
fi
grep -q '^PKGREVISION=	1$' "$L/Makefile" || { echo "!! gyp: PKGREVISION が 1 でない。数え直す" >&2; exit 1; }
cp "$D/tree-patches/gyp-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
printf 'SHA1 (%s) = %s\n' "$P" "$h" >> "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! gyp: distinfo に $P が入らない" >&2; exit 1; }
sed 's/^PKGREVISION=	1$/PKGREVISION=	2/' "$L/Makefile" > "$L/Makefile.new"
mv "$L/Makefile.new" "$L/Makefile"
grep -q '^PKGREVISION=	2$' "$L/Makefile" || { echo "!! gyp: PKGREVISION が上がらない" >&2; exit 1; }
echo "  gyp: ninja の生成器でも /usr/bin/libtool を名指しする当て物を足した (PKGREVISION=2)"
