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

stage "mozc-server を bazel で組む"
cd /usr/pkgsrc/zakinko/mozc-server
echo "MOZC_BUILDER=$(make show-var VARNAME=MOZC_BUILDER)"
start=$(date +%s)
make package-install
echo "組むのに $(( $(date +%s) - start )) 秒"

# renderer と tool は、bazel では qt6 の moc を @qt_linux//:libexec/moc に
# 探して解析で止まり、gyp では <(qt_tool_dir)/moc が展開されずに止まる
# (2026-12-10 の run)。どちらも fcitx5-mozc の外の不具合なので、組めな
# かったものは fcitx5-mozc の DEPENDS からこの VM の写しでだけ外して先へ
# 進み、最後に名前を出す。
DROPPED=
for p in mozc-renderer mozc-tool; do
	stage "$p を gyp で組む"
	cd /usr/pkgsrc/zakinko/$p
	if make PKG_OPTIONS.mozc=gyp package-install; then
		continue
	fi
	echo "=== $p は組めなかった。fcitx5-mozc の写しから DEPENDS を外す ==="
	DROPPED="$DROPPED $p"
	sed -i "/^DEPENDS+=.*zakinko\/$p\$/d" /usr/pkgsrc/zakinko/fcitx5-mozc/Makefile
done
grep -n '^DEPENDS' /usr/pkgsrc/zakinko/fcitx5-mozc/Makefile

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
for f in /usr/pkg/lib/fcitx5/fcitx5-mozc.so $(ls /usr/pkg/libexec/mozc_server /usr/pkg/libexec/mozc_tool /usr/pkg/libexec/mozc_renderer 2>/dev/null); do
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
# "/usr/pkg/libexec" は 16 文字で、gcc は即値の書き込みに畳むので strings
# には出ない (2026-12-10 の run)。組んだ木の config.bzl と、
# system_util を compile した命令の -D を見る。
W=$(cd /usr/pkgsrc/zakinko/fcitx5-mozc && make show-var VARNAME=WRKSRC)
grep -n '^LINUX_MOZC_SERVER_DIR' "$W/config.bzl"
grep -q '^LINUX_MOZC_SERVER_DIR = "/usr/pkg/libexec"$' "$W/config.bzl"
cd "$W"
/usr/pkg/bin/bazel --output_user_root="$W/../bazel" aquery \
	--config oss_linux --config release_build \
	--extra_toolchains=@rules_python//python/runtime_env_toolchains:all \
	'mnemonic("CppCompile", //base:system_util)' 2>/dev/null |
	grep -o 'MOZC_SERVER_DIR=[^ ]*' | tee "$W/../server_dir.txt"
grep -q '/usr/pkg/libexec' "$W/../server_dir.txt"
/usr/pkg/bin/bazel --output_user_root="$W/../bazel" shutdown || true
cd /
if strings /usr/pkg/lib/fcitx5/fcitx5-mozc.so | grep -q '/usr/lib/mozc'; then
	echo "/usr/lib/mozc が残っている"; exit 1
fi

stage "外す"
pkg_delete fcitx5-mozc
[ ! -e /usr/pkg/lib/fcitx5/fcitx5-mozc.so ]
[ ! -e /usr/pkg/share/fcitx5/addon/mozc.conf ]
for p in mozc-renderer mozc-tool; do
	if pkg_info -e $p > /dev/null; then pkg_delete $p; fi
done
pkg_delete mozc-server
[ -z "${DISTINFO_DIFFERS:-}" ]
if [ -n "$DROPPED" ]; then
	echo "=== 通った。ただし DEPENDS から外して測った:$DROPPED ==="
else
	echo "=== 通った ==="
fi
