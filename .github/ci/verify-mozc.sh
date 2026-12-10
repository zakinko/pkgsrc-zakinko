#!/bin/sh
# zakinko の mozc 3.35 の package を全部、NetBSD の中で組んで入れ、動くかを
# 見て外す。vmactions/netbsd-vm の中で、root で走る。
#
#   sh verify-mozc.sh                    GYP で組む
#   MOZC_OPTIONS=bazel sh verify-mozc.sh  zakinko/bazel を組んでから bazel で組む
#
# GYP では mozc-server、mozc-elisp、mozc-renderer、mozc-tool、ibus-mozc、
# uim-mozc を、bazel ではそれに fcitx5-mozc を足して組む。fcitx5-mozc には
# GYP が無い。
#
# 木は GitHub の NetBSD/pkgsrc の trunk。cdn の pkgsrc.tar.gz は数日遅れる。
# 依存は 11.0 の公式のバイナリパッケージで入れ、それは木より古いので
# USE_ABI_DEPENDS=no で測る。
#
# distinfo は package ごとに makesum と makepatchsum で取り直し、commit
# した物と違えば全文を log に出して落とす。一つの package が落ちても、
# 残りは最後まで組む。

WS=$(cd "$(dirname "$0")/../.." && pwd)
D=$WS/.github/ci
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH
ETYPE=${ETYPE:-emacs30nox}

set -e
STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

uname -a
df -h

stage "pkgsrc の木を置く (GitHub の trunk)"
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
chmod 755 "$REAL"
if [ ! -d /usr/pkgsrc/mk ]; then
	ftp -o "$REAL/pkgsrc.tar.gz" https://codeload.github.com/NetBSD/pkgsrc/tar.gz/refs/heads/trunk
	tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL"
	rm -f "$REAL/pkgsrc.tar.gz"
	mv "$REAL/pkgsrc-trunk" "$REAL/pkgsrc"
	[ -d /usr/pkgsrc ] || ln -s "$REAL/pkgsrc" /usr/pkgsrc
fi
echo "木の鮮度: $(ls -t /usr/pkgsrc/doc/CHANGES-* | head -1 | xargs tail -1)"
grep -h '\$NetBSD' /usr/pkgsrc/doc/TODO /usr/pkgsrc/devel/bazel/Makefile \
	/usr/pkgsrc/inputmethod/ibus/Makefile /usr/pkgsrc/x11/qt6-qtbase/Makefile || true

# 11.0 の binary package は木より古い。nb の違いで依存を source から組み
# 直さないよう、bazel を組む前から USE_ABI_DEPENDS=no にする。
echo "USE_ABI_DEPENDS=	no" >> /etc/mk.conf
if [ "${MOZC_OPTIONS:-}" = bazel ]; then
	# verify-bazel.sh は上で置いた木をそのまま使い、bazel を入れたまま返る。
	KEEP_BAZEL=1 sh "$D/verify-bazel.sh"
	PKGS="mozc-server mozc-elisp mozc-renderer mozc-tool ibus-mozc uim-mozc fcitx5-mozc"
else
	PKGS="mozc-server mozc-elisp mozc-renderer mozc-tool ibus-mozc uim-mozc"
fi
mkdir -p /usr/pkgsrc/zakinko
# pkglint は mozc-server の TOOL_DEPENDS が指す zakinko/bazel を引くので、
# GYP でも置いておく。
for p in $PKGS bazel; do
	rm -rf /usr/pkgsrc/zakinko/$p
	cp -R "$WS/$p" /usr/pkgsrc/zakinko/$p
done
grep -q '^WRKOBJDIR' /etc/mk.conf 2>/dev/null || cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
MK
cat >> /etc/mk.conf <<MK
EMACS_TYPE=	$ETYPE
MK
[ -z "${MOZC_OPTIONS:-}" ] || echo "PKG_OPTIONS.mozc=	${MOZC_OPTIONS}" >> /etc/mk.conf
cat /etc/mk.conf

stage "X11 のセットを入れる"
# 公式の qt6 や ibus は X11 を引いて組まれていて、/usr/X11R7 が無いと
# 入らない。x11-links は X の header (xcomp) まで要る。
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
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$REL/All" pkg_add pkgin
}
pkgin -y update
cd /usr/pkgsrc/zakinko/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE)
PYP=$(make show-var VARNAME=PYPKGPREFIX)
PYBIN=$(make show-var VARNAME=PYTHONBIN)
EPKG=$(cd /usr/pkgsrc/zakinko/mozc-elisp && make show-var VARNAME=DEPENDS | tr ' ' '\n' | sed -n 's/^\(emacs[^>:<]*\)[>:<].*/\1/p' | head -1)
echo "python は $PY、emacs は $EPKG"
pkgin -y install "$PY" "$PYP-gyp" "$PYP-six" ninja-build pkgconf unzip "$EPKG" \
	ibus uim qt6-qtbase MesaLib vulkan-headers xdg-utils pkglint \
	fcitx5 hicolor-icon-theme gettext-tools glib2-tools || true
pkg_info | egrep -i '^(python|py[0-9]+-gyp|ninja|emacs|ibus|uim|qt6-qtbase|fcitx5|glib2|MesaLib|pkglint)' || true

set +e
FAIL=

stage "distinfo を取り直して突き合わせる"
for p in $PKGS; do
	cd /usr/pkgsrc/zakinko/$p
	DI=$(make show-var VARNAME=DISTINFO_FILE)
	cp "$DI" "$REAL/distinfo.committed"
	make makesum && make makepatchsum
	if cmp -s "$DI" "$REAL/distinfo.committed"; then
		echo "$p: distinfo は commit した物と同じ ($DI)"
	else
		echo "$p: distinfo が commit した物と違う ($DI)"
		diff -u "$REAL/distinfo.committed" "$DI"
		echo "--- $DI ---"; cat "$DI"; echo "--- ここまで ---"
		FAIL="$FAIL $p-distinfo"
		cp "$REAL/distinfo.committed" "$DI"
	fi
done

stage "pkglint -Wall"
for p in $PKGS; do
	echo "--- $p"
	(cd /usr/pkgsrc/zakinko/$p && pkglint -Wall)
done

for p in $PKGS; do
	stage "$p を組む"
	start=$(date +%s)
	(cd /usr/pkgsrc/zakinko/$p && make package-install)
	rc=$?
	echo "$p: make package-install rc=$rc、$(( $(date +%s) - start )) 秒"
	[ $rc -eq 0 ] || FAIL="$FAIL $p"
done
echo "MOZC_BUILDER=$(cd /usr/pkgsrc/zakinko/mozc-server && make show-var VARNAME=MOZC_BUILDER)"

stage "出来た物が ELF で、library が全部解決するか"
for f in /usr/pkg/libexec/mozc_server /usr/pkg/bin/mozc_emacs_helper \
    /usr/pkg/libexec/mozc_renderer /usr/pkg/libexec/mozc_tool \
    /usr/pkg/libexec/ibus-engine-mozc /usr/pkg/lib/uim/plugin/libuim-mozc.so \
    /usr/pkg/lib/fcitx5/fcitx5-mozc.so; do
	case $f in
	*fcitx5*) [ "${MOZC_OPTIONS:-}" = bazel ] || continue ;;
	esac
	echo "--- $f"
	if ! file "$f" | tee /dev/stderr | grep -q ELF; then
		FAIL="$FAIL elf:${f##*/}"; continue
	fi
	ldd "$f" > "$REAL/ldd.out" 2>&1
	cat "$REAL/ldd.out"
	grep -q 'not found' "$REAL/ldd.out" && FAIL="$FAIL ldd:${f##*/}"
done

id mozctest > /dev/null 2>&1 || useradd -m -s /bin/sh mozctest
su - mozctest -c 'mkdir -p ~/.config/mozc'

stage "mozc_emacs_helper で変換できるか (mozc-server と mozc-elisp)"
# mozc は root を拒む (base/run_level.cc)。一般ユーザで測る。
KEYS=$REAL/keys
OUT=$REAL/conv.out
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > "$KEYS"
chmod 644 "$KEYS"
su - mozctest -c "/usr/pkg/bin/mozc_emacs_helper < $KEYS" > "$OUT" 2>&1
cat "$OUT"
grep -q '日本語' "$OUT" || FAIL="$FAIL convert"
# mozc.el が emacs に読み込めるか。
printf '%s\n' "(require 'mozc)" "(princ (format \"mozc %s\\n\" (fboundp 'mozc-mode)))" > "$REAL/el.el"
chmod 644 "$REAL/el.el"
# -Q は --no-site-lisp を含むので、mozc.el の在処を -L で渡す。
ELDIR=$(pkg_info -qL "$(pkg_info -e '*mozc-elisp-[0-9]*')" | grep '/mozc\.el$' | xargs dirname)
echo "mozc.el の在処: $ELDIR"
su - mozctest -c "emacs --batch -Q -L $ELDIR -l $REAL/el.el" > "$REAL/el.out" 2>&1
cat "$REAL/el.out"
grep -q '^mozc t$' "$REAL/el.out" || FAIL="$FAIL elisp-load"

if pkg_info -e ibus-mozc > /dev/null; then
	stage "ibus-mozc を見る"
	E=/usr/pkg/libexec/ibus-engine-mozc
	cat /usr/pkg/share/ibus/component/mozc.xml
	grep -q "<exec>$E --ibus</exec>" /usr/pkg/share/ibus/component/mozc.xml || FAIL="$FAIL ibus-xml"
	# --xml は ibus-daemon 無しで engine の定義を出して終わる。
	su - mozctest -c "$E --xml" > "$REAL/ibus.xml" 2>&1
	echo "ibus-engine-mozc --xml rc=$?"
	cat "$REAL/ibus.xml"
	grep -q '<engine>' "$REAL/ibus.xml" || FAIL="$FAIL ibus-run"
fi

if pkg_info -e uim-mozc > /dev/null; then
	stage "uim-mozc を見る"
	M=/usr/pkg/lib/uim/plugin/libuim-mozc.so
	"$PYBIN" -c "import ctypes, os, sys; ctypes.CDLL(sys.argv[1], os.RTLD_NOW); print('dlopen ok')" "$M" ||
		FAIL="$FAIL uim-dlopen"
	IM=$(find /usr/pkg/etc /usr/pkg/share/uim /usr/pkg/var /var -name installed-modules.scm 2>/dev/null)
	echo "installed-modules.scm: $IM"
	[ -n "$IM" ] && grep -n mozc $IM || FAIL="$FAIL uim-registered"
	# require-dynlib が plugin を読み込めば mozc-lib-alloc-context が定義される。
	su - mozctest -c "uim-sh -e '(list (require-dynlib \"mozc\") (symbol-bound? (quote mozc-lib-alloc-context)))'" > "$REAL/uim-sh.out" 2>&1
	echo "uim-sh rc=$?"; cat "$REAL/uim-sh.out"
	grep -q '^(#t #t)' "$REAL/uim-sh.out" || FAIL="$FAIL uim-load"
fi

if pkg_info -e fcitx5-mozc > /dev/null; then
	stage "fcitx5-mozc を見る"
	for f in $(pkg_info -qL fcitx5-mozc); do
		[ -e "$f" ] || { echo "無い: $f"; FAIL="$FAIL fcitx5-plist"; }
	done
	cat /usr/pkg/share/fcitx5/addon/mozc.conf /usr/pkg/share/fcitx5/inputmethod/mozc.conf
	"$PYBIN" -c "import ctypes, os, sys; ctypes.CDLL(sys.argv[1], os.RTLD_NOW); print('dlopen ok')" \
		/usr/pkg/lib/fcitx5/fcitx5-mozc.so || FAIL="$FAIL fcitx5-dlopen"
	# mozc_server を探す場所。"/usr/pkg/libexec" は 16 文字で gcc が即値に
	# 畳み strings には出ないので、組んだ木の config.bzl と、system_util を
	# compile した命令の -D を見る。patch-config.bzl は mozc-server の物が
	# post-patch で当たる。
	W=$(cd /usr/pkgsrc/zakinko/fcitx5-mozc && make show-var VARNAME=WRKSRC)
	grep -n '^LINUX_MOZC_SERVER_DIR' "$W/config.bzl"
	grep -q '^LINUX_MOZC_SERVER_DIR = "/usr/pkg/libexec"$' "$W/config.bzl" || FAIL="$FAIL fcitx5-config"
	(cd "$W" && /usr/pkg/bin/bazel --output_user_root="$W/../bazel" aquery \
		--config oss_linux --config release_build \
		--extra_toolchains=@rules_python//python/runtime_env_toolchains:all \
		'mnemonic("CppCompile", //base:system_util)' 2>/dev/null) |
		grep -o 'MOZC_SERVER_DIR=[^ ]*' | tee "$REAL/server_dir.txt"
	grep -q '/usr/pkg/libexec' "$REAL/server_dir.txt" || FAIL="$FAIL fcitx5-server-dir"
	(cd "$W" && /usr/pkg/bin/bazel --output_user_root="$W/../bazel" shutdown)
	strings /usr/pkg/lib/fcitx5/fcitx5-mozc.so | grep -q '/usr/lib/mozc' && FAIL="$FAIL fcitx5-usr-lib"
fi

stage "外す"
for p in fcitx5-mozc ibus-mozc uim-mozc mozc-renderer mozc-tool; do
	pkg_info -e $p > /dev/null || continue
	pkg_delete $p || FAIL="$FAIL $p-delete"
done
ELISP=$(pkg_info -e '*mozc-elisp-[0-9]*')
[ -z "$ELISP" ] || pkg_delete "$ELISP" || FAIL="$FAIL mozc-elisp-delete"
pkg_info -e mozc-server > /dev/null && { pkg_delete mozc-server || FAIL="$FAIL mozc-server-delete"; }
for f in /usr/pkg/libexec/mozc_server /usr/pkg/bin/mozc_emacs_helper \
    /usr/pkg/libexec/mozc_renderer /usr/pkg/libexec/mozc_tool \
    /usr/pkg/libexec/ibus-engine-mozc /usr/pkg/lib/uim/plugin/libuim-mozc.so \
    /usr/pkg/lib/fcitx5/fcitx5-mozc.so; do
	[ ! -e "$f" ] || FAIL="$FAIL left:${f##*/}"
done
pkg_info | grep -i mozc

if [ -n "$FAIL" ]; then
	echo "=== 落ちた物:$FAIL ==="
	exit 1
fi
echo "=== 通った ==="
