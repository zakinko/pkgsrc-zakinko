#!/bin/sh
# zakinko/bazel を NetBSD の中で pkgsrc の手順どおりに組む。
# vmactions/netbsd-vm の中で、root で走る。
#
#   sh verify-bazel.sh
#
# 版を上げた直後は distinfo に配布物の行が無いので、先に makesum で取る。
# 出来た distinfo は log の最後に全文を出す。手元へ写して commit する。
#
# 依存は公式のバイナリパッケージで入れる。openjdk21 と go をその場で
# 組むと、それだけで制限時間を使い切る。

set -e
WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH

STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

uname -a
df -h

stage "pkgsrc のツリーを置く"
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
if [ ! -d /usr/pkgsrc/mk ]; then
	curl -fsSL -o "$REAL/pkgsrc.tar.gz" http://cdn.netbsd.org/pub/pkgsrc/current/pkgsrc.tar.gz ||
		ftp -o "$REAL/pkgsrc.tar.gz" http://cdn.netbsd.org/pub/pkgsrc/current/pkgsrc.tar.gz
	tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL"
	rm -f "$REAL/pkgsrc.tar.gz"
	[ -d /usr/pkgsrc ] || ln -s "$REAL/pkgsrc" /usr/pkgsrc
fi
echo "ツリーの鮮度: $(ls -t /usr/pkgsrc/doc/CHANGES-* | head -1 | xargs tail -1)"
mkdir -p /usr/pkgsrc/zakinko
rm -rf /usr/pkgsrc/zakinko/bazel
cp -R "$WS/bazel" /usr/pkgsrc/zakinko/bazel
cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
PKG_JVM_DEFAULT=	openjdk21
MK

stage "X11 のセットを入れる"
# 公式の openjdk21 は X11 を引いて組まれていて、/usr/X11R7 の libX11 などが
# 無いと入らない。vmactions のイメージには X11 のセットが無い。
if [ ! -e /usr/X11R7/lib/libX11.so ]; then
	REL=$(uname -r | cut -d_ -f1)
	ftp -o "$REAL/xbase.tar.xz" "http://cdn.netbsd.org/pub/NetBSD/NetBSD-$REL/$(uname -m)/binary/sets/xbase.tar.xz"
	tar -xJpf "$REAL/xbase.tar.xz" -C /
	rm -f "$REAL/xbase.tar.xz"
fi

stage "依存をバイナリで入れる"
command -v pkgin > /dev/null 2>&1 || {
	export PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)/All"
	pkg_add pkgin
	unset PKG_PATH
}
pkgin -y update
cd /usr/pkgsrc/zakinko/bazel
GOPKG=$(make show-var VARNAME=GOVERSSUFFIX)
PY=$(make show-var VARNAME=PYPACKAGE)
echo "木の go は go$GOPKG、python は $PY"
pkgin -y install openjdk21 "go$GOPKG" bash zip unzip pkgconf "$PY" || true
pkg_info | egrep '^(openjdk|go[0-9]|bash|python)' || true
# 木が go や openjdk21 を binary より新しくしていると、bazel の依存で
# source から組み直したものが入っている古い版と衝突して pkg_add が落ちる。
# 木の版に届かない binary は先に外し、木の版を組ませる。nb の違いだけなら
# 外さない (openjdk21 を source から組むと X の header まで要り、何時間も
# かかる)。nb の違いは呼ぶ側の USE_ABI_DEPENDS=no で受ける。
for d in "go$GOPKG:lang/go$GOPKG" openjdk21:lang/openjdk21; do
	n=${d%%:*}
	v=$(cd "../../${d#*:}" && make show-var VARNAME=PKGVERSION_NOREV)
	if pkg_info -e "$n" > /dev/null && ! pkg_info -e "$n>=$v" > /dev/null; then
		echo "$(pkg_info -e "$n") は木の $n-$v より古いので外す"
		pkg_delete -f "$n"
	fi
done

stage "配布物を取って distinfo を作る"
make makesum
make makepatchsum
echo "--- distinfo ---"
cat distinfo
echo "--- ここまで ---"

stage "当て物を当てる"
make patch

stage "組む"
start=$(date +%s)
make package
echo "組むのに $(( $(date +%s) - start )) 秒"

stage "入れて動かす"
make install
/usr/pkg/bin/bazel --version
cd "$REAL" && mkdir -p hello && cd hello
touch MODULE.bazel
printf 'genrule(name="h", outs=["h.txt"], cmd="echo hello > $@")\n' > BUILD
/usr/pkg/bin/bazel build //:h
cat bazel-bin/h.txt
/usr/pkg/bin/bazel shutdown

# mozc を bazel で組む測定は、ここで入れた bazel をそのまま使う。
if [ -n "${KEEP_BAZEL:-}" ]; then echo "=== bazel は入れたまま残す ==="; exit 0; fi

stage "外す"
pkg_delete bazel
[ ! -e /usr/pkg/bin/bazel ]
echo "=== 通った ==="
