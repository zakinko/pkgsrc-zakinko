#!/bin/sh
# zakinko/bazel を組んで入れ、mozc-server・mozc-tool・mozc-renderer を bazel
# の option で組んで入れ、その上で zakinko/fcitx5-mozc を組む。
# vmactions/netbsd-vm の中で root で走る。
#
# fcitx5 と qt6 は公式のバイナリパッケージで入れる。
set -e
D=$(cd "$(dirname "$0")" && pwd)
WS=$(cd "$D/../.." && pwd)
KEEP_BAZEL=1 sh "$D/verify-bazel.sh"

PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

stage "mozc の package を置く"
for p in mozc-server mozc-renderer mozc-tool fcitx5-mozc; do
	rm -rf /usr/pkgsrc/zakinko/$p
	cp -R "$WS/$p" /usr/pkgsrc/zakinko/$p
done
cp "$WS/Makefile" /usr/pkgsrc/zakinko/Makefile
echo "PKG_OPTIONS.mozc=	bazel" >> /etc/mk.conf
# cdn のバイナリパッケージは木より古く、木が nb を上げた依存は
# BUILDLINK_ABI_DEPENDS を満たさない。qt6-qtbase>=6.11.3nb1 を求めて qt6 と
# icu までを手元で組み始め、4 時間で打ち切られた。測りたいのは mozc の方
# なので、API の版だけを見させる。
echo "USE_ABI_DEPENDS=	no" >> /etc/mk.conf

stage "X11 の headers を入れる"
# verify-bazel.sh が入れるのは xbase だけ。renderer と tool は x11-links を
# 求め、x11-links は /usr/X11R7 に headers (xcomp) が無いと組めない。
if [ ! -e /usr/X11R7/include/X11/Xlib.h ]; then
	REL=$(uname -r | cut -d_ -f1)
	BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
	ftp -o "${BIG%/}/xcomp.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$(uname -m)/binary/sets/xcomp.tar.xz"
	tar -xJpf "${BIG%/}/xcomp.tar.xz" -C /
	rm -f "${BIG%/}/xcomp.tar.xz"
fi
ls -l /usr/X11R7/include/X11/Xlib.h

stage "依存をバイナリで入れる"
cd /usr/pkgsrc/zakinko/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE)
PYP=$(make show-var VARNAME=PYPKGPREFIX)
pkgin -y install "$PYP-gyp" "$PYP-six" ninja-build || true
pkgin -y install "$PY" pkgconf unzip fcitx5 qt6-qtbase MesaLib xdg-utils \
	hicolor-icon-theme gettext-tools pkglint \
	glib2-tools vulkan-headers || true
pkg_info | egrep -i '^(python|fcitx5|qt6-qtbase|MesaLib|gettext-tools|pkglint)' || true

stage "fcitx5-mozc の distinfo を取り直して突き合わせる"
cd /usr/pkgsrc/zakinko/fcitx5-mozc
cp distinfo "$D/../../fcitx5-mozc.distinfo.committed"
make makesum
make makepatchsum
echo "--- distinfo ---"
cat distinfo
echo "--- ここまで ---"
if diff -u "$D/../../fcitx5-mozc.distinfo.committed" distinfo; then
	echo "distinfo: commit したものと一致"
else
	echo "distinfo: commit したものと違う"
	DISTINFO_DIFFERS=1
fi

stage "pkglint"
pkglint -Wall || true

# renderer と tool の bazel の経路は、qt6 の moc を
# @qt_linux//:libexec/moc に探して解析で止まる (pkgsrc の qt6 は
# ${PREFIX}/qt6/libexec に置く)。fcitx5-mozc が要るのは入っていることだけで、
# 組み方は問わないので、その二つは gyp で組む。
for p in mozc-server:bazel mozc-renderer:gyp mozc-tool:gyp; do
	b=${p#*:}; p=${p%:*}
	stage "$p を $b で組む"
	cd /usr/pkgsrc/zakinko/$p
	echo "MOZC_BUILDER=$(make PKG_OPTIONS.mozc=$b show-var VARNAME=MOZC_BUILDER)"
	start=$(date +%s)
	make PKG_OPTIONS.mozc=$b package-install
	echo "組むのに $(( $(date +%s) - start )) 秒"
done

stage "fcitx5-mozc を組む"
cd /usr/pkgsrc/zakinko/fcitx5-mozc
start=$(date +%s)
make package-install
echo "組むのに $(( $(date +%s) - start )) 秒"

stage "入ったもの"
pkg_info -L fcitx5-mozc
missing=0
for f in $(pkg_info -qL fcitx5-mozc); do
	[ -e "$f" ] || { echo "無い: $f"; missing=1; }
done
[ $missing -eq 0 ]
for f in /usr/pkg/lib/fcitx5/fcitx5-mozc.so /usr/pkg/libexec/mozc_server \
    /usr/pkg/libexec/mozc_tool /usr/pkg/libexec/mozc_renderer; do
	file "$f"
	file "$f" | grep -q ELF
	ldd "$f"
	if ldd "$f" 2>&1 | grep -q 'not found'; then
		echo "解決しない library: $f"; exit 1
	fi
done
cat /usr/pkg/share/fcitx5/addon/mozc.conf
cat /usr/pkg/share/fcitx5/inputmethod/mozc.conf
# mozc_server を探す場所が pkgsrc を指しているか (patch-config.bzl)。
strings /usr/pkg/lib/fcitx5/fcitx5-mozc.so | grep -n '/usr/pkg/libexec\|/usr/lib/mozc' || true
strings /usr/pkg/lib/fcitx5/fcitx5-mozc.so | grep -q '^/usr/pkg/libexec$'

stage "外す"
pkg_delete fcitx5-mozc
[ ! -e /usr/pkg/lib/fcitx5/fcitx5-mozc.so ]
[ ! -e /usr/pkg/share/fcitx5/addon/mozc.conf ]
pkg_delete mozc-renderer mozc-tool mozc-server
[ -z "${DISTINFO_DIFFERS:-}" ]
echo "=== 通った ==="
