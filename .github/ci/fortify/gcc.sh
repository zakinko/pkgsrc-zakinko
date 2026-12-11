#!/bin/sh
# AlmaLinux 9 で lang/$1 を当て物の後で建てる。$2=install なら入れて、出来た gcc で
PATH=/usr/pkg/bin:/usr/pkg/sbin:$PATH; export PATH
# C と C++20 を compile して動かす。$2=build なら build まで。log は $3 に残す。
# $4=pkg なら mk/ に触らず、package 側の当て物 (pkgside.diff) だけを当てる。
# $4=both なら bsd.prefs.mk の当て物と pkgside.diff を当てる。$2=vars なら値を引いて終わる。
G=$1 WHAT=$2 L=$3 SET=${4:-mk} D=$(cd $(dirname $0) && pwd)
mkdir -p $L
dnf install -y -q gcc gcc-c++ make file perl patch tar gzip xz diffutils findutils which >/dev/null
curl -sL https://codeload.github.com/NetBSD/pkgsrc/tar.gz/refs/heads/trunk | tar xzf - -C /usr && mv /usr/pkgsrc-trunk /usr/pkgsrc
echo "tree: $(head -1 /usr/pkgsrc/mk/bsd.prefs.mk)"
cd /usr/pkgsrc/bootstrap && ./bootstrap --prefix /usr/pkg --make-jobs 4 > $L/bs.log 2>&1 || { tail -30 $L/bs.log; exit 1; }
echo 'MAKE_JOBS=4' >> /usr/pkg/etc/mk.conf
DIFFS="prefs-lazy-hardening gcc12 gccN-fortify-order"; [ "$SET" = pkg ] && DIFFS=pkgside
[ "$SET" = both ] && DIFFS="prefs-lazy-hardening pkgside"
cd /usr/pkgsrc && for d in $DIFFS; do
	patch -f -F0 -p0 -i $D/$d.diff > /dev/null || { echo "!! $d が当たらない"; exit 1; }
done
cd /usr/pkgsrc/lang/$G
echo "$G: FORTIFY=$(bmake show-var VARNAME=_PKGSRC_USE_FORTIFY) cc=[$(bmake show-var VARNAME=CWRAPPERS_PREPEND.cc)] PKGNAME=$(bmake show-var VARNAME=PKGNAME)"
[ "$WHAT" = vars ] && exit 0
T=build; [ "$WHAT" = install ] && T=install
start=$(date +%s)
timeout 19500 bmake $T > $L/b.log 2>&1; rc=$?
echo "BMAKE-$T-RC=$rc $(( ($(date +%s)-start)/60 ))min"
grep -n "LONG_MIN' undeclared" $L/b.log | head -3
if [ $rc != 0 ]; then
	grep -n 'error:\|\*\*\* Error\|not found' $L/b.log | head -20
	W=$(bmake show-var VARNAME=WRKDIR)
	find $W -name config.log -path '*libgomp*' | while read c; do echo "== $c"; grep -n -B2 -A8 'error\|GLIBCXX' $c | tail -40; cp $c $L/; done
	exit 1
fi
[ "$WHAT" = install ] || exit 0
# gcc9 の Makefile は GCC_PREFIX を持たない。空のままだと /bin/gcc (system の gcc) を測る。
P=$(bmake show-var VARNAME=GCC_PREFIX); [ -n "$P" ] || P=/usr/pkg/$G; echo "GCC_PREFIX=$P"
[ -x $P/bin/gcc ] || { echo "!! $P/bin/gcc が無い"; exit 1; }; /usr/pkg/sbin/pkg_info -e $G
cd /var/tmp && printf '#include <limits.h>\n#include <stdio.h>\nint main(void){printf("c: %%ld\\n", LONG_MIN);return 0;}\n' > t.c && printf '#include <iostream>\n#include <vector>\nint main(){std::vector<int> v{6,7};std::cout<<"c++: "<<v[0]*v[1]<<std::endl;}\n' > t.cc
$P/bin/gcc --version | head -1
$P/bin/gcc -O2 -o tc t.c && ./tc; echo "C-RC=$?"
# gcc9 は -std=c++20 を知らず -std=c++2a と書く。
STD=c++20; echo 'int main(){}' > e.cc; $P/bin/g++ -std=$STD -c -o e.o e.cc 2>/dev/null || STD=c++2a
$P/bin/g++ -std=$STD -O2 -o tcc t.cc && ./tcc; echo "CXX-RC=$? std=$STD"
