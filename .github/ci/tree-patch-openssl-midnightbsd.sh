#!/bin/sh
# security/openssl: MidnightBSD の target を名指しする。送る当て物と同じ物。
#
# openssl の config は uname から target を決める表 (util/perl/OpenSSL/
# config.pm) に MidnightBSD を持たず、
#
#	Configuring OpenSSL version 3.6.5 for target MidnightBSD
#	*** Error code 1
#
# で止まる。木は config が当てられない所に OPENSSL_HOST.<OS>-<arch> で
# target を名指しする形を持っている (SunOS、Darwin-aarch64)。MidnightBSD は
# FreeBSD の子孫なので、config.pm が FreeBSD に選ぶ BSD-x86_64 と
# BSD-x86-elf を並べる。他の OS で作られる物は変わらないので PKGREVISION
# は動かさない。
set -e
TREE=${1:?usage: $0 <pkgsrc tree>}
M=$TREE/security/openssl/Makefile
if grep -q 'OPENSSL_HOST.MidnightBSD' "$M"; then
	echo "  openssl: 既に MidnightBSD の target が在る。何もしない"
	exit 0
fi
grep -q '^OPENSSL_HOST.Darwin-aarch64=' "$M" || { echo "!! openssl: OPENSSL_HOST.Darwin-aarch64 の行が無い。置き場を見直す" >&2; exit 1; }
awk '{ print } /^OPENSSL_HOST.Darwin-aarch64=/ { print "OPENSSL_HOST.MidnightBSD-x86_64=\tBSD-x86_64"; print "OPENSSL_HOST.MidnightBSD-i386=\tBSD-x86-elf" }' "$M" > "$M.new"
mv "$M.new" "$M"
grep -q '^OPENSSL_HOST.MidnightBSD-x86_64=	BSD-x86_64$' "$M" || { echo "!! openssl: 行が入らない" >&2; exit 1; }
echo "  openssl: MidnightBSD に BSD-x86_64 と BSD-x86-elf を名指しする行を足した"
