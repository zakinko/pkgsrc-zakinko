#!/bin/sh
# verify-tree-diffs.sh の NetBSD/aarch64 版。ubuntu-24.04-arm には /dev/kvm が
# 無く VM は TCG で走るので、一つの job の 6 時間に収まるよう組みを分ける。
#
#   STEP=bazel  devel/bazel を組んで入れ、hello を組む。package を out/ に置く
#   STEP=server in/ の bazel を入れ、mozc-server を bazel で組む
#   STEP=pkg    in/ の bazel と mozc の package を入れ、PKGS の物を bazel で組む
#   STEP=gyp    mozc 六つを GYP で組む
#
# 組んだ package は $WS/out に写し、workflow が次の job へ渡す。検査は
# verify-tree-diffs.sh と同じで、その job で組んだ物にだけ掛ける。
# verify-tree-diffs.sh との違いは、木を 1a13b59 (doc/TODO 1.28566) に固定する
# こと、uname -m が evbarm を返すので X11 のセットは evbarm-aarch64/ から、
# package は uname -p から引くこと。

WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH
STEP=${STEP:?STEP=bazel、server、pkg、gyp のどれか}
case $STEP in
gyp)	MODE=gyp ;;
*)	MODE=bazel ;;
esac
ARCH=$(uname -p)
case $(uname -m) in
evbarm)	SETDIR=evbarm-$ARCH ;;
*)	SETDIR=$(uname -m) ;;
esac
mkdir -p "$WS/out"
ETYPE=${ETYPE:-emacs30nox}

set -e
STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

uname -a
df -h

stage "pkgsrc の木を置く (GitHub の trunk の 1a13b59)"
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
chmod 755 "$REAL"
PSHA=1a13b59fbd8e8215817dbebd27e2080e8a26344f
ftp -o "$REAL/pkgsrc.tar.gz" https://codeload.github.com/NetBSD/pkgsrc/tar.gz/$PSHA
tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL"
rm -f "$REAL/pkgsrc.tar.gz"
mv "$REAL/pkgsrc-$PSHA" "$REAL/pkgsrc"
ln -s "$REAL/pkgsrc" /usr/pkgsrc
T=/usr/pkgsrc
grep -h '\$NetBSD' $T/doc/TODO $T/devel/bazel/Makefile \
	$T/inputmethod/mozc-server/Makefile.common || true

stage "diff を当てる"
for d in bazel mozc; do
	(cd $T && patch -f -F0 -E -s -p0 -i "$WS/.github/ci/tree-diffs/$d.diff" < /dev/null)
	echo "patch $d.diff rc=0"
done
# $T は symlink なので、find には $T/ で渡す。$T のままだと find は辿らずに
# 0 件と言い、patch の残した .orig が mozc-server/patches に残る。fcitx5-mozc
# の post-patch はそこの patch-* を全部当てるので、.orig まで当てて落ちた。
echo "当たらなかった hunk: $(find $T/ -name '*.rej' | wc -l)"
[ "$(find $T/ -name '*.rej' | wc -l)" -eq 0 ]
echo "patch の控え (.orig): $(find $T/ -name '*.orig' | wc -l)"
find $T/ -name '*.orig' -exec rm {} +
[ "$(find $T/ -name '*.orig' | wc -l)" -eq 0 ]
head -1 $T/devel/bazel/Makefile $T/inputmethod/mozc-server/Makefile.common

# 11.0 の binary package は木より古い。nb の違いで依存を source から組み
# 直さないよう、bazel を組む前から USE_ABI_DEPENDS=no にする。
cat >> /etc/mk.conf <<MK
USE_ABI_DEPENDS=	no
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
PKG_JVM_DEFAULT=	openjdk21
EMACS_TYPE=	$ETYPE
MK
[ $MODE = bazel ] && echo "PKG_OPTIONS.mozc=	bazel" >> /etc/mk.conf
cat /etc/mk.conf

case $STEP in
bazel)	PKGS= ;;
server)	PKGS=mozc-server ;;
pkg)	PKGS=${PKGS:?STEP=pkg には PKGS が要る} ;;
gyp)	PKGS="mozc-server mozc-elisp mozc-renderer mozc-tool ibus-mozc uim-mozc" ;;
esac
want() { case " $PKGS " in *" $1 "*) return 0 ;; esac; return 1; }

stage "X11 のセットを入れる"
# 公式の qt6、ibus、openjdk21 は X11 を引いて組まれていて、/usr/X11R7 が
# 無いと入らない。x11-links は X の header (xcomp) まで要る。
REL=$(uname -r | cut -d_ -f1)
for set in xbase xcomp; do
	case $set in
	xbase)	[ -e /usr/X11R7/lib/libX11.so ] && continue ;;
	xcomp)	[ -e /usr/X11R7/include/X11/Xlib.h ] && continue ;;
	esac
	ftp -o "$REAL/$set.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$SETDIR/binary/sets/$set.tar.xz"
	tar -xJpf "$REAL/$set.tar.xz" -C /
	rm -f "$REAL/$set.tar.xz"
done

stage "依存をバイナリで入れる"
command -v pkgin > /dev/null 2>&1 || {
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$ARCH/$REL/All" pkg_add pkgin
}
pkgin -y update
cd $T/inputmethod/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE)
PYP=$(make show-var VARNAME=PYPKGPREFIX)
PYBIN=$(make show-var VARNAME=PYTHONBIN)
EPKG=$(cd $T/inputmethod/mozc-elisp && make show-var VARNAME=DEPENDS | tr ' ' '\n' | sed -n 's/^\(emacs[^>:<]*\)[>:<].*/\1/p' | head -1)
echo "python は $PY、emacs は $EPKG"
pkgin -y install "$PY" "$PYP-gyp" "$PYP-six" ninja-build pkgconf unzip zip bash "$EPKG" \
	ibus uim qt6-qtbase MesaLib vulkan-headers xdg-utils pkglint \
	fcitx5 hicolor-icon-theme gettext-tools glib2-tools || true
pkg_info | egrep -i '^(python|py[0-9]+-gyp|ninja|emacs|ibus|uim|qt6-qtbase|fcitx5|glib2|MesaLib|pkglint)' || true

set +e
FAIL=

# makesum と makepatchsum で取り直し、diff が置いた物と比べる。
sumcheck() { # dir
	cd $T/$1 || { FAIL="$FAIL $1-cd"; return; }
	DI=$(make show-var VARNAME=DISTINFO_FILE)
	cp "$DI" "$REAL/distinfo.committed"
	make makesum && make makepatchsum
	if cmp -s "$DI" "$REAL/distinfo.committed"; then
		echo "$1: distinfo は diff の物と同じ ($DI)"
	else
		echo "$1: distinfo が diff の物と違う ($DI)"
		diff -u "$REAL/distinfo.committed" "$DI"
		FAIL="$FAIL ${1##*/}-distinfo"
		cp "$REAL/distinfo.committed" "$DI"
	fi
}

if [ $STEP = bazel ]; then
	stage "devel/bazel の依存"
	cd $T/devel/bazel
	GOPKG=$(make show-var VARNAME=GOVERSSUFFIX)
	pkgin -y install openjdk21 "go$GOPKG" || true
	pkg_info | egrep '^(openjdk|go[0-9])' || true
	# 木の go や openjdk21 が binary より新しいと、bazel の依存で source
	# から組み直した物が古い版と衝突して pkg_add が落ちる。木の版に届かない
	# binary は先に外して木の版を組ませる。nb の違いだけなら外さない
	# (openjdk21 を source から組むと X の header で止まる)。
	for d in "go$GOPKG:lang/go$GOPKG" openjdk21:lang/openjdk21; do
		n=${d%%:*}
		v=$(cd "$T/${d#*:}" && make show-var VARNAME=PKGVERSION_NOREV)
		if pkg_info -e "$n" > /dev/null && ! pkg_info -e "$n>=$v" > /dev/null; then
			echo "$(pkg_info -e "$n") は木の $n-$v より古いので外す"
			pkg_delete -f "$n"
		fi
	done

	stage "devel/bazel の distinfo"
	sumcheck devel/bazel

	stage "devel/bazel を組んで入れる"
	cd $T/devel/bazel
	start=$(date +%s)
	make package-install
	rc=$?
	echo "devel/bazel: make package-install rc=$rc、$(( $(date +%s) - start )) 秒"
	if [ $rc -ne 0 ]; then
		echo "=== 落ちた物: devel/bazel ==="
		exit 1
	fi
	/usr/pkg/bin/bazel --version
	mkdir -p "$REAL/hello" && cd "$REAL/hello"
	touch MODULE.bazel
	printf 'genrule(name="h", outs=["h.txt"], cmd="echo hello > $@")\n' > BUILD
	/usr/pkg/bin/bazel build //:h && cat bazel-bin/h.txt
	grep -q '^hello$' bazel-bin/h.txt || FAIL="$FAIL bazel-hello"
	/usr/pkg/bin/bazel shutdown
	cp "$(cd $T/devel/bazel && make show-var VARNAME=PKGFILE)" "$WS/out/"
fi

if [ $STEP = server ] || [ $STEP = pkg ]; then
	stage "前の job の package を入れる"
	ls -l "$WS/in"
	for p in bazel mozc-server mozc-renderer mozc-tool; do
		f=$(ls "$WS/in/$p"-[0-9]*.tgz 2>/dev/null | head -1)
		[ -n "$f" ] || continue
		PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$ARCH/$REL/All" pkg_add "$f" ||
			{ echo "=== 入らなかった: $f ==="; exit 1; }
	done
	/usr/pkg/bin/bazel --version
fi

stage "mozc の distinfo"
for p in $PKGS; do sumcheck inputmethod/$p; done

stage "pkglint -Wall"
for p in $PKGS; do
	echo "--- $p"
	(cd $T/inputmethod/$p && pkglint -Wall)
done
[ $STEP = bazel ] && (echo "--- devel/bazel"; cd $T/devel/bazel && pkglint -Wall)

for p in $PKGS; do
	stage "$p を組む"
	start=$(date +%s)
	(cd $T/inputmethod/$p && make package-install)
	rc=$?
	echo "$p: make package-install rc=$rc、$(( $(date +%s) - start )) 秒"
	if [ $rc -eq 0 ]; then
		cp "$(cd $T/inputmethod/$p && make show-var VARNAME=PKGFILE)" "$WS/out/"
	else
		FAIL="$FAIL $p"
	fi
	[ $p = fcitx5-mozc ] || (cd $T/inputmethod/$p && make clean)
	df -h /
done
echo "MOZC_BUILDER=$(cd $T/inputmethod/mozc-server && make show-var VARNAME=MOZC_BUILDER)"

stage "出来た物が ELF で、library が全部解決するか"
for f in /usr/pkg/libexec/mozc_server /usr/pkg/bin/mozc_emacs_helper \
    /usr/pkg/libexec/mozc_renderer /usr/pkg/libexec/mozc_tool \
    /usr/pkg/libexec/ibus-engine-mozc /usr/pkg/lib/uim/plugin/libuim-mozc.so \
    /usr/pkg/lib/fcitx5/fcitx5-mozc.so; do
	case $f in
	*/mozc_server)		want mozc-server ;;
	*/mozc_emacs_helper)	want mozc-elisp ;;
	*/mozc_renderer)	want mozc-renderer ;;
	*/mozc_tool)		want mozc-tool ;;
	*/ibus-engine-mozc)	want ibus-mozc ;;
	*/libuim-mozc.so)	want uim-mozc ;;
	*/fcitx5-mozc.so)	want fcitx5-mozc ;;
	esac || continue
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

if want mozc-elisp; then
stage "mozc_emacs_helper で変換できるか (mozc-server と mozc-elisp)"
# mozc は root を拒む (base/run_level.cc)。一般ユーザで測る。
KEYS=$REAL/keys
OUT=$REAL/conv.out
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > "$KEYS"
chmod 644 "$KEYS"
su - mozctest -c "/usr/pkg/bin/mozc_emacs_helper < $KEYS" > "$OUT" 2>&1
cat "$OUT"
grep -q '日本語' "$OUT" || FAIL="$FAIL convert"
printf '%s\n' "(require 'mozc)" "(princ (format \"mozc %s\\n\" (fboundp 'mozc-mode)))" > "$REAL/el.el"
chmod 644 "$REAL/el.el"
# -Q は --no-site-lisp を含むので、mozc.el の在処を -L で渡す。
ELDIR=$(pkg_info -qL "$(pkg_info -e '*mozc-elisp-[0-9]*')" | grep '/mozc\.el$' | xargs dirname)
echo "mozc.el の在処: $ELDIR"
su - mozctest -c "emacs --batch -Q -L $ELDIR -l $REAL/el.el" > "$REAL/el.out" 2>&1
cat "$REAL/el.out"
grep -q '^mozc t$' "$REAL/el.out" || FAIL="$FAIL elisp-load"
fi

if ! want ibus-mozc; then
	:
elif pkg_info -e ibus-mozc > /dev/null; then
	stage "ibus-mozc を見る"
	E=/usr/pkg/libexec/ibus-engine-mozc
	cat /usr/pkg/share/ibus/component/mozc.xml
	grep -q "<exec>$E --ibus</exec>" /usr/pkg/share/ibus/component/mozc.xml || FAIL="$FAIL ibus-xml"
	su - mozctest -c "$E --xml" > "$REAL/ibus.xml" 2>&1
	echo "ibus-engine-mozc --xml rc=$?"
	cat "$REAL/ibus.xml"
	grep -q '<engine>' "$REAL/ibus.xml" || FAIL="$FAIL ibus-run"
else
	FAIL="$FAIL ibus-missing"
fi

if ! want uim-mozc; then
	:
elif pkg_info -e uim-mozc > /dev/null; then
	stage "uim-mozc を見る"
	M=/usr/pkg/lib/uim/plugin/libuim-mozc.so
	"$PYBIN" -c "import ctypes, os, sys; ctypes.CDLL(sys.argv[1], os.RTLD_NOW); print('dlopen ok')" "$M" ||
		FAIL="$FAIL uim-dlopen"
	IM=$(find /usr/pkg/etc /usr/pkg/share/uim /usr/pkg/var /var -name installed-modules.scm 2>/dev/null)
	echo "installed-modules.scm: $IM"
	[ -n "$IM" ] && grep -n mozc $IM || FAIL="$FAIL uim-registered"
	su - mozctest -c "uim-sh -e '(list (require-dynlib \"mozc\") (symbol-bound? (quote mozc-lib-alloc-context)))'" > "$REAL/uim-sh.out" 2>&1
	echo "uim-sh rc=$?"; cat "$REAL/uim-sh.out"
	grep -q '^(#t #t)' "$REAL/uim-sh.out" || FAIL="$FAIL uim-load"
else
	FAIL="$FAIL uim-missing"
fi

if want fcitx5-mozc; then
	if pkg_info -e fcitx5-mozc > /dev/null; then
		stage "fcitx5-mozc を見る"
		for f in $(pkg_info -qL fcitx5-mozc); do
			[ -e "$f" ] || { echo "無い: $f"; FAIL="$FAIL fcitx5-plist"; }
		done
		cat /usr/pkg/share/fcitx5/addon/mozc.conf /usr/pkg/share/fcitx5/inputmethod/mozc.conf
		"$PYBIN" -c "import ctypes, os, sys; ctypes.CDLL(sys.argv[1], os.RTLD_NOW); print('dlopen ok')" \
			/usr/pkg/lib/fcitx5/fcitx5-mozc.so || FAIL="$FAIL fcitx5-dlopen"
		# "/usr/pkg/libexec" は 16 文字で gcc が即値に畳み strings には出ない
		# ので、組んだ木の config.bzl と、system_util の compile 命令の -D を見る。
		W=$(cd $T/inputmethod/fcitx5-mozc && make show-var VARNAME=WRKSRC)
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
	else
		FAIL="$FAIL fcitx5-missing"
	fi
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
pkg_info | grep -i mozc && FAIL="$FAIL mozc-still-installed"
if pkg_info -e bazel > /dev/null; then
	pkg_delete bazel || FAIL="$FAIL bazel-delete"
	[ ! -e /usr/pkg/bin/bazel ] || FAIL="$FAIL left:bazel"
fi

ls -l "$WS/out"
if [ -n "$FAIL" ]; then
	echo "=== 落ちた物:$FAIL ==="
	exit 1
fi
echo "=== 通った ==="
