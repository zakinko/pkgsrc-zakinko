#!/bin/sh
# AlmaLinux 9 で、pkgs.txt の package の六つの判定と wrapper の flag を、当て物の
PATH=/usr/pkg/bin:/usr/pkg/sbin:$PATH; export PATH
# 前と後、既定と強めの設定の二通りで引き、$1 に置く。
L=$1; D=$(cd $(dirname $0) && pwd); mkdir -p $L
dnf install -y -q gcc gcc-c++ make file perl patch tar gzip xz diffutils findutils which >/dev/null
curl -sL https://codeload.github.com/NetBSD/pkgsrc/tar.gz/refs/heads/trunk | tar xzf - -C /usr && mv /usr/pkgsrc-trunk /usr/pkgsrc
echo "tree: $(head -1 /usr/pkgsrc/mk/bsd.prefs.mk)"
cd /usr/pkgsrc/bootstrap && ./bootstrap --prefix /usr/pkg --make-jobs 4 > $L/bs.log 2>&1 || { tail -30 $L/bs.log; exit 1; }
V="_PKGSRC_MKPIE _PKGSRC_MKREPRO _PKGSRC_USE_FORTIFY _PKGSRC_USE_RELRO _PKGSRC_USE_SSP _PKGSRC_USE_STACK_CHECK CWRAPPERS_PREPEND.cc"
run() {
	for mode in default strong; do
		out=$L/$1.$mode.txt; : > $out
		X=; [ $mode = strong ] && X="PKGSRC_USE_RELRO=full PKGSRC_USE_STACK_CHECK=stack-clash PKGSRC_MKPIE=yes PKGSRC_MKREPRO=yes PKGSRC_USE_SSP=strong"
		while read p; do
			r=$(cd /usr/pkgsrc/$p 2>/dev/null && env $X bmake show-vars VARNAMES="$V" 2>&1 </dev/null | tr '\n' '|')
			printf '%s\t%s\n' "$p" "$r" >> $out
		done < $D/pkgs.txt
	done
}
run before
cd /usr/pkgsrc && for d in prefs-lazy-hardening gcc12 gccN-fortify-order; do
	patch -f -F0 -p0 -i $D/$d.diff > /dev/null || { echo "!! $d が当たらない"; exit 1; }
done
run after
for m in default strong; do echo "== $m: $(diff $L/before.$m.txt $L/after.$m.txt | grep -c '^>') packages differ"; diff $L/before.$m.txt $L/after.$m.txt | grep '^>' | cut -f1 | tr '\n' ' '; echo; done
