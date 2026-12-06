#!/bin/sh
# editors/emacs30: configure が MidnightBSD を知らず
#
#	Emacs does not support 'x86_64--midnightbsd' systems.
#
# で止まる。opsys の表で FreeBSD と同じ扱いにする。送る当て物と同じ物。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
D=$(cd "$(dirname "$0")" && pwd)
L=$TREE/editors/emacs30
P=patch-configure
if [ -f "$L/patches/$P" ]; then
	echo "!! emacs30: $P が既に在る。合わせ直す" >&2; exit 1
fi
. "$D/patch-sha1.sh"
cp "$D/tree-patches/emacs30-$P" "$L/patches/$P"
printf 'SHA1 (%s) = %s\n' "$P" "$(patch_sha1 "$L/patches/$P")" >> "$L/distinfo"
echo "  emacs30: configure で midnightbsd を freebsd と同じ扱いにした"
