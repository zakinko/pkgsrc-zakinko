#!/bin/sh
# lang/python314: MidnightBSD でも共有 library と共有 module を FreeBSD と
# 同じに作る。送る当て物と同じ物。
#
# configure は共有の作り方を OS の名前で分け、FreeBSD・NetBSD・OpenBSD・
# DragonFly は並べているが MidnightBSD は無い。MidnightBSD では -fPIC も
# -shared も付かず、module を素の ld で link して
#
#	ld -L/usr/lib ... Modules/arraymodule.o -o Modules/array.so
#	ld: error: undefined symbol: PyModuleDef_Init
#
# と止まる。木の patch-configure の FreeBSD の枝四つに MidnightBSD* を
# 並べた物で置き換える。他の OS で作られる物は変わらないので PKGREVISION
# は動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/lang/python314
P=patch-configure
if grep -q MidnightBSD "$L/patches/$P"; then
	echo "  python314: $P は既に MidnightBSD を扱う。何もしない"
	exit 0
fi
cp "$D/tree-patches/python314-$P" "$L/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$L/patches/$P")
sed "s/^SHA1 ($P) = .*/SHA1 ($P) = $h/" "$L/distinfo" > "$L/distinfo.new"
mv "$L/distinfo.new" "$L/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$L/distinfo" || { echo "!! python314: distinfo が直らない" >&2; exit 1; }
echo "  python314: MidnightBSD を configure の FreeBSD の枝に並べた"
