#!/bin/sh
# devel/cmake: MidnightBSD の platform file を足す。送る当て物と同じ物。
#
# cmake は Modules/Platform/<OS>.cmake で OS ごとの library の名前の付け方
# などを読み、無いと
#
#	System is unknown to cmake, create:
#	Platform/MidnightBSD to use this system
#
# と言って library を一つも見つけず、bootstrap が "LibRHash is not found"
# で止まる。上流は DragonFly を DragonFly.cmake と DragonFly-Initialize.cmake
# で FreeBSD の物に寄せている。MidnightBSD も同じ形で二つ足し、PLIST に並べ
# る。package の中身が増えるので PKGREVISION を上げる。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/devel/cmake
if [ -f "$L/patches/patch-Modules_Platform_MidnightBSD.cmake" ]; then
	echo "  cmake: MidnightBSD の platform file は既に在る。何もしない"
	exit 0
fi
grep -q '^PKGREVISION=' "$L/Makefile" && { echo "!! cmake: PKGREVISION が既に在る。数え直す" >&2; exit 1; }
. "$D/patch-sha1.sh"
for n in MidnightBSD MidnightBSD-Initialize; do
	P=patch-Modules_Platform_$n.cmake
	cp "$D/tree-patches/cmake-$P" "$L/patches/$P"
	printf 'SHA1 (%s) = %s\n' "$P" "$(patch_sha1 "$L/patches/$P")" >> "$L/distinfo"
done
awk '/^share\/cmake-\$\{CMAKE_API\}\/Modules\/Platform\/MirBSD-GNU-ASM.cmake$/ && !done {
	print "share/cmake-${CMAKE_API}/Modules/Platform/MidnightBSD-Initialize.cmake"
	print "share/cmake-${CMAKE_API}/Modules/Platform/MidnightBSD.cmake"
	done = 1 }
	{ print }' "$L/PLIST" > "$L/PLIST.new"
mv "$L/PLIST.new" "$L/PLIST"
grep -q 'Modules/Platform/MidnightBSD.cmake$' "$L/PLIST" || { echo "!! cmake: PLIST に入らない" >&2; exit 1; }
awk '/^\.include "Makefile.common"$/ && !done { print "PKGREVISION=\t1"; done = 1 } { print }' "$L/Makefile" > "$L/Makefile.new"
mv "$L/Makefile.new" "$L/Makefile"
grep -q '^PKGREVISION=	1$' "$L/Makefile" || { echo "!! cmake: PKGREVISION が入らない" >&2; exit 1; }
echo "  cmake: MidnightBSD の platform file 二つを足した (PKGREVISION=1)"
