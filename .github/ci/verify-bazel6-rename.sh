#!/bin/sh
# 木の devel/bazel (6.4.0) を devel/bazel6 へ移し、devel/bazel を 9 系にする
# 依頼の前に、移す前と後で木の bazel 6 の利用者 (uim-mozc, fcitx5-mozc) が
# 同じように振る舞うかを測る。vmactions/netbsd-vm の中で root で走る。
#
#   sh verify-bazel6-rename.sh
#
# bazel 6.4.0 は 11.0_2026Q3 のバイナリを入れる。組むと時間を使い切る。
set -u
WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH
r() { echo "RESULT $*"; }

BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
curl -fsSL -o "$REAL/pkgsrc.tar.gz" http://cdn.netbsd.org/pub/pkgsrc/current/pkgsrc.tar.gz
tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL" && rm -f "$REAL/pkgsrc.tar.gz"
ln -s "$REAL/pkgsrc" /usr/pkgsrc
T=/usr/pkgsrc
r "tree: $(ls -t $T/doc/CHANGES-* | head -1 | xargs tail -1)"
r "devel/bazel: $(sed -n 's/^# \$NetBSD: \(.*\) Exp \$/\1/p' $T/devel/bazel/Makefile)"
cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
PKG_JVM_DEFAULT=	openjdk21
MK

if [ ! -e /usr/X11R7/lib/libX11.so ]; then
	REL=$(uname -r | cut -d_ -f1)
	ftp -o "$REAL/xbase.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$(uname -m)/binary/sets/xbase.tar.xz"
	tar -xJpf "$REAL/xbase.tar.xz" -C / && rm -f "$REAL/xbase.tar.xz"
fi
command -v pkgin > /dev/null 2>&1 || {
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)/All" pkg_add pkgin
}
pkgin -y update
Q3=http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)_2026Q3/All
PKG_PATH=$Q3 pkg_add bazel-6.4.0; r "bazel-6.4.0 binary rc=$? : $(/usr/pkg/bin/bazel --version 2>&1 | head -1)"
cd $T/inputmethod/uim-mozc
pkgin -y install uim clang $(make show-var VARNAME=PYPACKAGE) bash zip unzip pkgconf > /dev/null 2>&1; r "deps pkgin rc=$?"

show() {
	for p in inputmethod/uim-mozc inputmethod/fcitx5-mozc; do
		r "$1 $p TOOL_DEPENDS=$(cd $T/$p && make show-var VARNAME=TOOL_DEPENDS 2>&1 | tr '\n' ' ')"
	done
}
build() {
	cd $T/inputmethod/uim-mozc && make clean > /dev/null 2>&1
	make package > "$REAL/uim-mozc-$1.log" 2>&1; rc=$?
	r "$1 uim-mozc make package rc=$rc"
	grep -E '^=+> (Building binary|Install)|^\*\*\* Error|failed|Error:' "$REAL/uim-mozc-$1.log" | tail -8 | sed "s/^/RESULT $1 log: /"
	[ $rc = 0 ] || tail -25 "$REAL/uim-mozc-$1.log" | sed "s/^/RESULT $1 tail: /"
	ls "$T/packages/All/" 2>/dev/null | grep uim-mozc | sed "s/^/RESULT $1 pkg: /"
	rm -f "$T"/packages/All/uim-mozc-*
}

show before
build before

# 移す
mv $T/devel/bazel $T/devel/bazel6
cp -R "$WS/bazel" $T/devel/bazel
sed -i 's|SUBDIR+=	bazel$|SUBDIR+=	bazel\nSUBDIR+=	bazel6|' $T/devel/Makefile
r "devel/Makefile: $(grep -c 'SUBDIR+=	bazel6$' $T/devel/Makefile) bazel6 line"
for f in inputmethod/uim-mozc/Makefile inputmethod/fcitx5-mozc/Makefile.common; do
	sed -i 's|^TOOL_DEPENDS+=\([	]*\)bazel-\[0-9\]\*:../../devel/bazel$|TOOL_DEPENDS+=\1bazel>=6<7:../../devel/bazel6|' $T/$f
	r "$f: $(grep -n 'devel/bazel' $T/$f)"
done
r "bazel6 PKGNAME=$(cd $T/devel/bazel6 && make show-var VARNAME=PKGNAME)  bazel PKGNAME=$(cd $T/devel/bazel && make show-var VARNAME=PKGNAME)"
for v in bazel-6.4.0 bazel-9.3.3; do pkg_admin pmatch 'bazel>=6<7' $v; r "pmatch bazel>=6<7 $v rc=$?"; done
show after
build after
