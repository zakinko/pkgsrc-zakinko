#!/bin/sh
# zakinko/ibus-mozc と zakinko/uim-mozc を NetBSD の中で組んで入れ、読み込める
# かを見て外す。vmactions/netbsd-vm の中で root で走る。
#
#   sh verify-ibus-uim.sh            GYP で組む
#   MOZC_OPTIONS=bazel sh verify-ibus-uim.sh   bazel で組む
#
# 当て物を足したときは distinfo が合わないので、mozc-server と uim-mozc で
# makesum と makepatchsum を取り直し、commit してある物との差を log に出す。
# 差が在れば全文を手元へ写して commit する。
#
# 二つの front end は片方が落ちても、もう片方を最後まで組む。

WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH

set -e
STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

uname -a
df -h

# 依存は 11.0 の binary package で入れる。11.0 の repository は 2026Q3 の
# 枝から作られていて、current の木はそれより新しい ibus、glib2、qt6-qtbase
# などを要求し、source から組み始めて制限時間に収まらない。binary と同じ
# 枝の木で測る。PKGSRC_TREE=current で current の木になる。
TREE=${PKGSRC_TREE:-pkgsrc-2026Q3}
stage "pkgsrc のツリーを置く ($TREE)"
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
chmod 755 "$REAL"
if [ ! -d /usr/pkgsrc/mk ]; then
	ftp -o "$REAL/pkgsrc.tar.gz" "http://cdn.netbsd.org/pub/pkgsrc/$TREE/pkgsrc.tar.gz"
	tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL"
	rm -f "$REAL/pkgsrc.tar.gz"
	[ -d /usr/pkgsrc ] || ln -s "$REAL/pkgsrc" /usr/pkgsrc
fi
echo "ツリーの鮮度: $(ls -t /usr/pkgsrc/doc/CHANGES-* | head -1 | xargs tail -1)"
grep '\$NetBSD' /usr/pkgsrc/inputmethod/ibus/Makefile /usr/pkgsrc/x11/qt6-qtbase/Makefile

# verify-bazel.sh は上で置いた木をそのまま使う。
if [ "${MOZC_OPTIONS:-}" = bazel ]; then
	KEEP_BAZEL=1 sh "$WS/.github/ci/verify-bazel.sh"
fi
mkdir -p /usr/pkgsrc/zakinko
for p in mozc-server mozc-renderer mozc-tool ibus-mozc uim-mozc; do
	rm -rf /usr/pkgsrc/zakinko/$p
	cp -R "$WS/$p" /usr/pkgsrc/zakinko/$p
done
grep -q '^WRKOBJDIR' /etc/mk.conf 2>/dev/null || cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
MK
[ -z "${MOZC_OPTIONS:-}" ] || echo "PKG_OPTIONS.mozc=	${MOZC_OPTIONS}" >> /etc/mk.conf

stage "X11 のセットを入れる"
# 公式の qt6 や ibus は X11 を引いて組まれていて、/usr/X11R7 が無いと入らない。
# mozc-renderer と mozc-tool は x11-links を引き、こちらは X の header まで
# 要る。header は xcomp に在る。
REL=$(uname -r | cut -d_ -f1)
for set in xbase xcomp; do
	case $set in
	xbase)	[ -e /usr/X11R7/lib/libX11.so ] && continue ;;
	xcomp)	[ -e /usr/X11R7/include/X11/Xlib.h ] && continue ;;
	esac
	ftp -o "$REAL/$set.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$(uname -m)/binary/sets/$set.tar.xz"
	tar -xJpf "$REAL/$set.tar.xz" -C /
	rm -f "$REAL/$set.tar.xz"
done

stage "依存をバイナリで入れる"
command -v pkgin > /dev/null 2>&1 || {
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)/All" pkg_add pkgin
}
pkgin -y update
cd /usr/pkgsrc/zakinko/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE)
PYP=$(make show-var VARNAME=PYPKGPREFIX)
PYBIN=$(make show-var VARNAME=PYTHONBIN)
pkgin -y install "$PY" "$PYP-gyp" "$PYP-six" ninja-build pkgconf unzip \
	ibus uim qt6-qtbase MesaLib vulkan-headers xdg-utils pkglint || true
pkg_info | egrep '^(python|py[0-9]+-gyp|ninja|ibus|uim|qt6-qtbase|MesaLib|pkglint)' || true

stage "distinfo を取り直す"
for p in mozc-server uim-mozc; do
	cd /usr/pkgsrc/zakinko/$p
	cp distinfo "$REAL/$p.distinfo.committed" 2>/dev/null || : > "$REAL/$p.distinfo.committed"
	make makesum
	make makepatchsum
	if cmp -s distinfo "$REAL/$p.distinfo.committed"; then
		echo "$p: distinfo は commit した物と同じ"
	else
		echo "$p: distinfo が commit した物と違う"
		echo "--- $p/distinfo ---"
		cat distinfo
		echo "--- ここまで ---"
	fi
done

stage "mozc-server を組む"
cd /usr/pkgsrc/zakinko/mozc-server
start=$(date +%s)
make package-install
echo "組むのに $(( $(date +%s) - start )) 秒"
echo "MOZC_BUILDER=$(make show-var VARNAME=MOZC_BUILDER)"

set +e
FAIL=

# ibus-mozc は木と同じく mozc-renderer と mozc-tool に依存し、この二つは Qt6
# を buildlink する。木の qt6-qtbase が 11.0 の binary package より新しいと
# Qt6 を source から組み始め、制限時間に収まらない。そのときは、この測定に
# 限って写した ibus-mozc から二つの DEPENDS を外し、外したと log に出す。
QTDEP=$(cd /usr/pkgsrc/zakinko/mozc-renderer && make show-var VARNAME=BUILDLINK_API_DEPENDS.qt6-qtbase | tr ' ' '\n' | tail -1)
QTABI=$(cd /usr/pkgsrc/zakinko/mozc-renderer && make show-var VARNAME=BUILDLINK_ABI_DEPENDS.qt6-qtbase | tr ' ' '\n' | tail -1)
echo "木の qt6-qtbase の要求: $QTDEP $QTABI、入っている物: $(pkg_info -e qt6-qtbase)"
if ! pkg_info -e "$QTABI" > /dev/null; then
	echo "=== qt6-qtbase の binary が木の要求を満たさないので、ibus-mozc の renderer と tool の DEPENDS を外して測る ==="
	sed -i -e '/^DEPENDS+=.*mozc-renderer/d' -e '/^DEPENDS+=.*mozc-tool/d' /usr/pkgsrc/zakinko/ibus-mozc/Makefile
	grep -n '^DEPENDS' /usr/pkgsrc/zakinko/ibus-mozc/Makefile
fi
for p in ibus-mozc uim-mozc; do
	stage "$p を組む"
	start=$(date +%s)
	(cd /usr/pkgsrc/zakinko/$p && make package-install)
	rc=$?
	echo "$p: make package-install rc=$rc、$(( $(date +%s) - start )) 秒"
	[ $rc -eq 0 ] || FAIL="$FAIL $p"
done

stage "pkglint"
for p in ibus-mozc uim-mozc; do
	(cd /usr/pkgsrc/zakinko/$p && pkglint -Wall)
done

id mozctest > /dev/null 2>&1 || useradd -m -s /bin/sh mozctest

if pkg_info -e ibus-mozc > /dev/null; then
	stage "ibus-mozc を見る"
	pkg_info -L ibus-mozc | grep '^/'
	E=/usr/pkg/libexec/ibus-engine-mozc
	file "$E"
	ldd "$E" | tee "$REAL/ldd.ibus"
	grep -q 'not found' "$REAL/ldd.ibus" && FAIL="$FAIL ibus-ldd"
	cat /usr/pkg/share/ibus/component/mozc.xml
	grep -q "<exec>$E --ibus</exec>" /usr/pkg/share/ibus/component/mozc.xml || FAIL="$FAIL ibus-xml"
	# --xml は ibus-daemon 無しで engine の定義を出して終わる。
	su - mozctest -c "$E --xml" > "$REAL/ibus.xml" 2>&1
	echo "ibus-engine-mozc --xml rc=$?"
	cat "$REAL/ibus.xml"
	grep -q '<engine>' "$REAL/ibus.xml" || FAIL="$FAIL ibus-run"
	strings "$E" | grep -E '^/usr/(pkg|lib)/.*(mozc|ibus)' | sort -u
fi

if pkg_info -e uim-mozc > /dev/null; then
	stage "uim-mozc を見る"
	pkg_info -L uim-mozc | grep '^/'
	M=/usr/pkg/lib/uim/plugin/libuim-mozc.so
	file "$M"
	ldd "$M" | tee "$REAL/ldd.uim"
	grep -q 'not found' "$REAL/ldd.uim" && FAIL="$FAIL uim-ldd"
	# 未定義の symbol まで解決できるかは dlopen して見る。
	"$PYBIN" -c "import ctypes, os, sys; ctypes.CDLL(sys.argv[1], os.RTLD_NOW); print('dlopen ok')" "$M" ||
		FAIL="$FAIL uim-dlopen"
	# uim-module-manager が module の一覧に mozc を足したか。在処は uim の
	# 組み方で変わるので探す。
	IM=$(find /usr/pkg/etc /usr/pkg/share/uim /usr/pkg/var /var -name installed-modules.scm 2>/dev/null)
	echo "installed-modules.scm: $IM"
	[ -n "$IM" ] && grep -n mozc $IM || FAIL="$FAIL uim-registered"
	# require-dynlib が plugin/libuim-mozc.so を読み込めば mozc-lib-alloc-context が
	# 定義される。
	su - mozctest -c "uim-sh -e '(list (require-dynlib \"mozc\") (symbol-bound? (quote mozc-lib-alloc-context)))'" > "$REAL/uim-sh.out" 2>&1
	echo "uim-sh rc=$?"; cat "$REAL/uim-sh.out"
	grep -q '^(#t #t)' "$REAL/uim-sh.out" || FAIL="$FAIL uim-load"
	strings "$M" | grep -E '^/usr/(pkg|lib)/.*mozc' | sort -u
fi

stage "外す"
for p in ibus-mozc uim-mozc; do
	pkg_info -e $p > /dev/null || continue
	pkg_delete $p || FAIL="$FAIL $p-delete"
done
[ ! -e /usr/pkg/libexec/ibus-engine-mozc ] || FAIL="$FAIL ibus-left"
[ ! -e /usr/pkg/lib/uim/plugin/libuim-mozc.so ] || FAIL="$FAIL uim-left"
for p in mozc-renderer mozc-tool mozc-server; do
	pkg_info -e $p > /dev/null || continue
	pkg_delete $p || FAIL="$FAIL $p-delete"
done
[ ! -e /usr/pkg/libexec/mozc_server ] || FAIL="$FAIL server-left"

if [ -n "$FAIL" ]; then
	echo "=== 落ちた物:$FAIL ==="
	exit 1
fi
echo "=== 通った ==="
