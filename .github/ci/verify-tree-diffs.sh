#!/bin/sh
# send-pr に貼る diff (tree-diffs/) を、今日の pkgsrc-current にそのまま当てて
# 木の path で建てる。vmactions/netbsd-vm の中で root で走る。
#
#   MODE=gyp   mozc 四つを GYP で組み変換まで見る。uim-mozc を bazel6 で組む
#   MODE=bazel devel/bazel を組んで入れ、mozc 四つを bazel の option で組む
#
# 送る diff と測る物を同じにするため、diff は手を加えずに当てる。devel/bazel6
# は committer が cvs で写す分なので、ここでは mv で作る。
set -u
WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH
MODE=${MODE:?}
r() { echo "RESULT $MODE $*"; }
fail=0
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"; chmod 755 "$REAL"
# cdn.netbsd.org の pkgsrc/current/pkgsrc.tar.gz は数日遅れる (2026-12-09 に 12-05 01:18 の物
# だった)。送る diff は anoncvs の今日の木から作るので、遅れた木には当たらない。GitHub の
# mirror は数時間遅れで追うので、その trunk を取る。
ftp -o "$REAL/pkgsrc.tar.gz" https://codeload.github.com/NetBSD/pkgsrc/tar.gz/refs/heads/trunk
tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL" && rm -f "$REAL/pkgsrc.tar.gz"
mv "$REAL/pkgsrc-trunk" "$REAL/pkgsrc"
ln -s "$REAL/pkgsrc" /usr/pkgsrc
T=/usr/pkgsrc
r "devel/bazel was: $(head -1 $T/devel/bazel/Makefile)"
r "mozc-server was: $(head -1 $T/inputmethod/mozc-server/Makefile.common)"
mv $T/devel/bazel $T/devel/bazel6
mkdir $T/devel/bazel && cp -R $T/devel/bazel6/. $T/devel/bazel/
for d in bazel mozc; do
	(cd $T && patch -f -E -s -p0 -i "$WS/.github/ci/tree-diffs/$d.diff" < /dev/null); rc=$?; r "patch $d rc=$rc"; [ $rc = 0 ] || exit 1
done
r "leftover .orig/.rej: $(find $T -name '*.orig' -o -name '*.rej' | wc -l)"
find $T -name '*.orig' -delete
cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
PKG_JVM_DEFAULT=	openjdk21
EMACS_TYPE=	emacs30nox
MK
[ $MODE = bazel ] && echo "PKG_OPTIONS.mozc=	bazel" >> /etc/mk.conf
if [ ! -e /usr/X11R7/lib/libX11.so ]; then
	REL=$(uname -r | cut -d_ -f1)
	ftp -o "$REAL/xbase.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$(uname -m)/binary/sets/xbase.tar.xz"
	tar -xJpf "$REAL/xbase.tar.xz" -C / && rm -f "$REAL/xbase.tar.xz"
fi
command -v pkgin > /dev/null 2>&1 || {
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)/All" pkg_add pkgin
}
pkgin -y update > /dev/null
cd $T/inputmethod/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE); PYP=$(make show-var VARNAME=PYPKGPREFIX)
r "MOZC_BUILDER=$(make show-var VARNAME=MOZC_BUILDER)"
pkgin -y install "$PY" "$PYP-gyp" "$PYP-six" ninja-build pkgconf unzip zip bash emacs30-nox11 > /dev/null 2>&1; r "pkgin rc=$?"
step() { # dir
	cd $T/$1 || return 1
	s=$(date +%s); make package-install > "$REAL/$(basename $1).log" 2>&1; rc=$?
	r "$1 package-install rc=$rc $(( $(date +%s) - s ))s"
	[ $rc = 0 ] || { fail=1; tail -30 "$REAL/$(basename $1).log" | sed "s|^|RESULT $MODE $1 tail: |"; }
	return $rc
}
if [ $MODE = bazel ]; then
	GOPKG=$(cd $T/devel/bazel && make show-var VARNAME=GOVERSSUFFIX)
	pkgin -y install openjdk21 "go$GOPKG" > /dev/null 2>&1
	step devel/bazel && r "bazel: $(/usr/pkg/bin/bazel --version)"
fi
for p in mozc-server mozc-elisp mozc-renderer mozc-tool; do step inputmethod/$p; done
for f in libexec/mozc_server bin/mozc_emacs_helper libexec/mozc_renderer libexec/mozc_tool; do r "file $f: $(file /usr/pkg/$f 2>&1 | cut -c1-90)"; done
id mozctest > /dev/null 2>&1 || useradd -m -s /bin/sh mozctest
su - mozctest -c 'mkdir -p ~/.config/mozc'
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > $REAL/keys; chmod 644 $REAL/keys
su - mozctest -c "/usr/pkg/bin/mozc_emacs_helper < $REAL/keys" > $REAL/conv.out 2>&1
r "conversion 日本語: $(grep -c '日本語' $REAL/conv.out)"
pkg_delete mozc-renderer mozc-tool "$(pkg_info -e '*mozc-elisp-[0-9]*')" mozc-server; r "pkg_delete rc=$? server left: $(ls /usr/pkg/libexec/mozc_server 2>&1 | head -1)"
if [ $MODE = gyp ]; then
	Q3=http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)_2026Q3/All
	PKG_PATH=$Q3 pkg_add bazel-6.4.0; r "bazel 6 binary: $(/usr/pkg/bin/bazel --version 2>&1 | head -1)"
	r "uim-mozc TOOL_DEPENDS=$(cd $T/inputmethod/uim-mozc && make show-var VARNAME=TOOL_DEPENDS)"
	r "fcitx5-mozc TOOL_DEPENDS=$(cd $T/inputmethod/fcitx5-mozc && make show-var VARNAME=TOOL_DEPENDS)"
	pkgin -y install uim clang > /dev/null 2>&1
	step inputmethod/uim-mozc
fi
r "overall fail=$fail"
exit $fail
