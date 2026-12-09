#!/bin/sh
# zakinko/mozc-server と zakinko/mozc-elisp を NetBSD の中で GYP で組み、
# mozc_emacs_helper に nihongo を打って 日本語 が返るかまで見る。
# vmactions/netbsd-vm の中で、root で走る。
#
#   sh verify-mozc.sh
#
# 版を上げた直後は distinfo が合わないので、先に makesum と makepatchsum で
# 取り直し、log に全文を出す。手元へ写して commit する。
#
# 依存は公式のバイナリパッケージで入れる。emacs をその場で組むと、それだけで
# 一時間かかる。

set -e
WS=$(cd "$(dirname "$0")/../.." && pwd)
PATH=/sbin:/usr/sbin:/bin:/usr/bin:/usr/pkg/sbin:/usr/pkg/bin
export PATH
unset PKG_PATH
ETYPE=${ETYPE:-emacs30nox}

STAGE=開始
stage() { STAGE=$1; echo; echo "=== $STAGE ==="; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "=== ここで止まった: $STAGE (exit=$rc) ==="' EXIT

uname -a
df -h

stage "pkgsrc のツリーを置く"
BIG=$(df -k | awk 'NR>1 && NF>=6 && $NF!="/dev" && $NF!="/tmp" && $(NF-2)+0>m {m=$(NF-2)+0; b=$NF} END {print b}')
REAL=${BIG%/}/pkgsrc-ci
mkdir -p "$REAL/obj"
chmod 755 "$REAL"
if [ ! -d /usr/pkgsrc/mk ]; then
	ftp -o "$REAL/pkgsrc.tar.gz" http://cdn.netbsd.org/pub/pkgsrc/current/pkgsrc.tar.gz
	tar xzf "$REAL/pkgsrc.tar.gz" -C "$REAL"
	rm -f "$REAL/pkgsrc.tar.gz"
	[ -d /usr/pkgsrc ] || ln -s "$REAL/pkgsrc" /usr/pkgsrc
fi
echo "ツリーの鮮度: $(ls -t /usr/pkgsrc/doc/CHANGES-* | head -1 | xargs tail -1)"
mkdir -p /usr/pkgsrc/zakinko
for p in mozc-server mozc-elisp mozc-renderer mozc-tool; do
	rm -rf /usr/pkgsrc/zakinko/$p
	cp -R "$WS/$p" /usr/pkgsrc/zakinko/$p
done
cat >> /etc/mk.conf <<MK
WRKOBJDIR=	$REAL/obj
MAKE_JOBS=	$(sysctl -n hw.ncpu)
ALLOW_VULNERABLE_PACKAGES=	yes
EMACS_TYPE=	$ETYPE
MK
# MOZC_OPTIONS=bazel なら GYP でなく bazel で組む (verify-mozc-bazel.sh)。
[ -z "${MOZC_OPTIONS:-}" ] || echo "PKG_OPTIONS.mozc=	${MOZC_OPTIONS}" >> /etc/mk.conf

stage "依存をバイナリで入れる"
command -v pkgin > /dev/null 2>&1 || {
	PKG_PATH="http://cdn.netbsd.org/pub/pkgsrc/packages/NetBSD/$(uname -m)/$(uname -r | cut -d_ -f1)/All" pkg_add pkgin
}
pkgin -y update
cd /usr/pkgsrc/zakinko/mozc-server
PY=$(make show-var VARNAME=PYPACKAGE)
PYP=$(make show-var VARNAME=PYPKGPREFIX)
EPKG=$(cd /usr/pkgsrc/zakinko/mozc-elisp && make show-var VARNAME=DEPENDS | tr ' ' '\n' | sed -n 's/^\(emacs[^>:<]*\)[>:<].*/\1/p' | head -1)
echo "python は $PY、emacs は $EPKG"
pkgin -y install "$PY" "$PYP-gyp" "$PYP-six" ninja-build pkgconf unzip "$EPKG" || true
pkg_info | egrep -i '^(python|py[0-9]+-gyp|ninja|emacs)' || true

stage "配布物を取って distinfo を作る"
make makesum
make makepatchsum
echo "--- distinfo ---"
cat distinfo
echo "--- ここまで ---"

stage "mozc-server を組む"
start=$(date +%s)
make package-install
echo "組むのに $(( $(date +%s) - start )) 秒"

stage "mozc-elisp を組む"
start=$(date +%s)
cd /usr/pkgsrc/zakinko/mozc-elisp
make package-install
echo "組むのに $(( $(date +%s) - start )) 秒"

for p in mozc-renderer mozc-tool; do
	stage "$p を組む"
	start=$(date +%s)
	cd /usr/pkgsrc/zakinko/$p
	make package-install
	echo "組むのに $(( $(date +%s) - start )) 秒"
done

stage "出来たもの"
for f in /usr/pkg/libexec/mozc_server /usr/pkg/bin/mozc_emacs_helper /usr/pkg/libexec/mozc_renderer /usr/pkg/libexec/mozc_tool; do
	ls -l "$f"
	file "$f"
done

stage "打てるか"
# mozc は root を拒む (base/run_level.cc)。一般ユーザで測る。profile の
# 置き場も先に作る。無ければ server は起動せず、server が無いときと同じ
# 応答になる。
id mozctest > /dev/null 2>&1 || useradd -m -s /bin/sh mozctest
su - mozctest -c 'mkdir -p ~/.config/mozc'
KEYS=$REAL/keys
OUT=$REAL/conv.out
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > "$KEYS"
chmod 644 "$KEYS"
su - mozctest -c "/usr/pkg/bin/mozc_emacs_helper < $KEYS" > "$OUT" 2>&1 || true
cat "$OUT"
grep -q '日本語' "$OUT"

stage "外す"
# mozc-elisp は EMACS_PKGNAME_PREFIX が付いて emacs30-mozc-elisp のように
# 入るので、入っている名前を引いてから外す。
ELISP=$(pkg_info -e '*mozc-elisp-[0-9]*')
pkg_delete mozc-renderer mozc-tool "$ELISP" mozc-server
[ ! -e /usr/pkg/libexec/mozc_server ]
echo "=== 通った ==="
