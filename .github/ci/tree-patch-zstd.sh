#!/bin/sh
# archivers/zstd の programs/Makefile でも install を全部の OS で使えるようにする。
# 送る当て物と同じ物。
#
# zstd は install の規則を INSTALL_OS_LIST に名のある OS (Linux、Darwin、
# 主な BSD、SunOS など) に限る。木は lib/Makefile と Makefile の囲いを外す
# 当て物を持っているが、programs/Makefile のものは外していない。名の無い
# OS (MidnightBSD など) では lib は入り、zstd 本体の install で
#
#	gmake[1]: *** No rule to make target 'install'.  Stop.
#
# と止まる。lib と同じく囲いの ifneq と endif を落とす。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
Z=$TREE/archivers/zstd
P=patch-programs_Makefile
if [ -f "$Z/patches/$P" ]; then
	echo "  zstd: $P は既に在る。何もしない"
	exit 0
fi
cp "$D/tree-patches/zstd-$P" "$Z/patches/$P"
. "$D/patch-sha1.sh"
h=$(patch_sha1 "$Z/patches/$P")
printf 'SHA1 (%s) = %s\n' "$P" "$h" >> "$Z/distinfo"
grep -q "^SHA1 ($P) = $h\$" "$Z/distinfo" || { echo "!! zstd: distinfo に $P が入らない" >&2; exit 1; }
echo "  zstd: programs/Makefile の install の囲いを外す当て物を足した"
