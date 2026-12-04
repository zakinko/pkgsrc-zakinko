#!/bin/sh
# lang/perl5: MidnightBSD で組めて動くようにする。送る当て物と同じ物。
#
# perl の Configure は uname から osname を引く表に midnightbsd を持たず、
# hints/midnightbsd.sh が在るのに "Operating system name? [sysv]" と答えて
# hints を読まず、nm で libc を読めずに "./Configure: bld: not found" で
# 諦める。共有 libperl の rpath を足す OS の並びにも midnightbsd が無く、
# 入れた perl が "Shared object "libperl.so" not found" で起動しない。
# 木の patch-Configure に、この二か所へ midnightbsd を足す hunk を加えた物
# で置き換える。
#
# 木の Makefile は LIBSWANTED と SYSLIBPATH を OS ごとに持ち、MidnightBSD の
# 行が無いので libs が "-lpthread -lrt" だけになって miniperl の link が
# "undefined symbol: ceil" で止まる (libm は /usr/lib/libm.so に在る)。
# FreeBSD の行に並べて足す。
#
# 他の OS で作られる物は変わらないので PKGREVISION は動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/lang/perl5
M=$L/Makefile
P=patch-Configure
if grep -q midnightbsd "$L/patches/$P"; then
	echo "  perl5: 既に MidnightBSD を扱う。何もしない"
	exit 0
fi
cp "$D/tree-patches/perl5-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
sed "s/^SHA1 ($P) = .*/SHA1 ($P) = $h/" "$L/distinfo" > "$L/distinfo.new"
mv "$L/distinfo.new" "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! perl5: distinfo が直らない" >&2; exit 1; }
for v in LIBSWANTED SYSLIBPATH; do
	grep -q "^$v.FreeBSD=" "$M" || { echo "!! perl5: $v.FreeBSD の行が無い。置き場を見直す" >&2; exit 1; }
	awk -v v="$v" '{ print } $0 ~ "^" v "\\.FreeBSD=" { sub("^" v "\\.FreeBSD=", v ".MidnightBSD="); print }' "$M" > "$M.new"
	mv "$M.new" "$M"
	grep -q "^$v.MidnightBSD=" "$M" || { echo "!! perl5: $v.MidnightBSD が入らない" >&2; exit 1; }
done
echo "  perl5: Configure に midnightbsd (osname と rpath)、Makefile に LIBSWANTED・SYSLIBPATH を足した"
