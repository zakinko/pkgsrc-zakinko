#!/bin/sh
# lang/perl5: MidnightBSD で Configure に osname を渡す。送る当て物と同じ物。
#
# perl の Configure は uname から osname を引く表に midnightbsd を持たず、
# hints/midnightbsd.sh が在るのに "Operating system name? [sysv]" と答えて
# hints を読まない。そのまま libc の symbol を nm で取りに行き
#
#	/usr/bin/nm didn't seem to work right. Trying /usr/bin/ar instead...
#	./Configure: bld: not found
#	That didn't work either.  Giving up.
#
# で止まる。木が SunOS に CONFIGURE_ARGS.SunOS を持っているのに並べて、
# MidnightBSD に -Dosname=midnightbsd を渡す。
#
# osname が通っても、木は LIBSWANTED と SYSLIBPATH を OS ごとに持ち、
# MidnightBSD の行が無いので libs が "-lpthread -lrt" だけになって
#
#	ld: error: undefined symbol: ceil
#
# と miniperl の link で止まる (libm は /usr/lib/libm.so に在る)。FreeBSD
# の行に並べて足す。他の OS で作られる物は変わらないので PKGREVISION は
# 動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
M=$TREE/lang/perl5/Makefile
if grep -q 'CONFIGURE_ARGS.MidnightBSD' "$M"; then
	echo "  perl5: 既に MidnightBSD の osname が在る。何もしない"
	exit 0
fi
grep -q '^CONFIGURE_ARGS.SunOS+=' "$M" || { echo "!! perl5: CONFIGURE_ARGS.SunOS の行が無い。置き場を見直す" >&2; exit 1; }
awk '{ print } /^CONFIGURE_ARGS.SunOS\+=/ { print "CONFIGURE_ARGS.MidnightBSD+=\t-Dosname=midnightbsd" }' "$M" > "$M.new"
mv "$M.new" "$M"
grep -q '^CONFIGURE_ARGS.MidnightBSD+=	-Dosname=midnightbsd$' "$M" || { echo "!! perl5: 行が入らない" >&2; exit 1; }
for v in LIBSWANTED SYSLIBPATH; do
	grep -q "^$v.FreeBSD=" "$M" || { echo "!! perl5: $v.FreeBSD の行が無い。置き場を見直す" >&2; exit 1; }
	awk -v v="$v" '{ print } $0 ~ "^" v "\\.FreeBSD=" { sub("^" v "\\.FreeBSD=", v ".MidnightBSD="); print }' "$M" > "$M.new"
	mv "$M.new" "$M"
	grep -q "^$v.MidnightBSD=" "$M" || { echo "!! perl5: $v.MidnightBSD が入らない" >&2; exit 1; }
done
echo "  perl5: MidnightBSD に osname と LIBSWANTED・SYSLIBPATH を足した"
