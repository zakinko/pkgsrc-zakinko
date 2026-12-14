#!/bin/sh
# google/mozc に出す BSD の分岐 (zakinko/mozc の bsd-unix) を、FreeBSD・
# DragonFly・OpenBSD の VM の中で組んで打つ。段 1 (mozc-be-prepare-git.sh)
# が包んだ木を /build で GYP と ninja で組み、一般ユーザで
# mozc_emacs_helper に n-i-h-o-n-g-o と空白を送って「日本語」を見る。
# root で走らせる。引数は mozc-src.tar.gz の在る dir。
set -eu
WS=${1:?usage: $0 <dir of mozc-src.tar.gz>}
uname -a
case $(uname -s) in
FreeBSD|DragonFly)
	export ASSUME_ALWAYS_YES=yes
	for p in python3 python312 python311; do
		pkg install -y $p > /dev/null 2>&1 && break
	done
	PY=$(command -v python3 || ls /usr/local/bin/python3.[0-9]* | grep -v config | head -1)
	V=$($PY -c 'import sys; print("py%d%d" % sys.version_info[:2])')
	pkg install -y ninja $V-six > /dev/null
	;;
OpenBSD)
	pkg_add -I python%3 py3-six ninja > /dev/null
	PY=python3
	;;
esac
if [ "$(uname -s)" = DragonFly ]; then
	# base の gcc 8 は C++20 が足りない。
	pkg install -y gcc13 > /dev/null
	export CC=gcc13 CXX=g++13 LDFLAGS=-Wl,-rpath=/usr/local/lib/gcc13
fi
$PY --version; ${CXX:-c++} --version | head -1
if [ "$(uname -s)" = DragonFly ]; then
	# wchar の宣言が隠れる理由を見る。
	printf '#include <cwchar>\n' | $CXX -x c++ -std=gnu++20 -E -dM - |
		grep -E '__ISO_C_VISIBLE|__POSIX_VISIBLE|__BSD_VISIBLE|__STRICT_ANSI__|__XSI_VISIBLE|_LIBCPP|__DragonFly__' || true
	printf '#include <cwchar>\n' | $CXX -x c++ -std=gnu++20 -H -fsyntax-only - 2>&1 | grep -E 'wchar|cdefs' | head
	grep -n -B3 -A3 'wcstof' /usr/include/wchar.h | head -20
fi
# /build は DragonFly では HAMMER の PFS の置き場なので使わない。
B=/var/tmp/mozc-bsd
rm -rf "$B"; mkdir -p "$B/gyp" && cd "$B"
tar xzf "$WS/mozc-src.tar.gz"
cd src
if [ "$(uname -s)" = DragonFly ]; then
	# 台だけの細工。abseil の GetTID() は DragonFly の枝を持たず、既定の
	# pthread_self() の static_cast で compile できない (abseil master も同じ)。
	# mozc の当て物ではない。
	$PY - <<'PY'
f = 'third_party/abseil-cpp/absl/base/internal/sysinfo.cc'
t = open(f).read()
o = '#elif defined(__NetBSD__)\n'
assert t.count(o) == 1, 'sysinfo.cc changed'
t = t.replace(o, '#elif defined(__DragonFly__)\n\npid_t GetTID() { return static_cast<pid_t>(lwp_gettid()); }\n\n' + o, 1)
open(f, 'w').write(t)
# 同じく abseil。DragonFly は ELF だが Elf64_auxv_t が無く、vdso_support.cc
# が compile できない。OpenBSD と同じく ELF の memory image を使わない。
f = 'third_party/abseil-cpp/absl/debugging/internal/elf_mem_image.h'
t = open(f).read()
o = '#if defined(__ELF__) && !defined(__OpenBSD__)'
assert t.count(o) == 1, 'elf_mem_image.h changed'
open(f, 'w').write(t.replace(o, o + ' && !defined(__DragonFly__)', 1))
# DragonFly の libc の header は __STRICT_ANSI__ (-std=c++20) で C99 の
# wcstof などを隠し、gcc13 の libstdc++ が compile できない。GNU 方言で組む。
f = 'gyp/common.gypi'
t = open(f).read()
assert t.count("'-std=c++20',") == 2, 'common.gypi changed'
open(f, 'w').write(t.replace("'-std=c++20',", "'-std=gnu++20',"))
PY
fi
printf '#!/bin/sh\nexec %s %s/src/third_party/gyp/gyp_main.py "$@"\n' "$PY" "$B" > "$B/gyp/gyp"
chmod +x "$B/gyp/gyp"
OUT=$B/src/out_unix/Release
$PY build_mozc.py gyp --noqt --gypdir="$B/gyp" --server_dir="$OUT"
$PY build_mozc.py build -c Release --jobs=4 \
	server/server.gyp:mozc_server unix/emacs/emacs.gyp:mozc_emacs_helper || {
	# 一つ目で止まらず、落ちる所を全部並べる。
	PYTHONPATH=$B/src ninja -C out_unix/Release -k 0 -j 4 mozc_server mozc_emacs_helper 2>&1 |
		grep -v -E '^\[[0-9]+/[0-9]+\]|^ +[0-9]* *\||note:' | head -200
	exit 1
}
file "$OUT/mozc_server" "$OUT/mozc_emacs_helper"
chmod -R a+rX "$B"
# mozc は root を拒む (base/run_level.cc)。
if ! id mozctest > /dev/null 2>&1; then
	case $(uname -s) in
	OpenBSD) useradd -m -s /bin/sh mozctest ;;
	*) pw useradd mozctest -m -s /bin/sh ;;
	esac
fi
su -l mozctest -c 'mkdir -p ~/.config/mozc'
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > $B/keys
chmod 644 $B/keys
su -l mozctest -c "$OUT/mozc_emacs_helper < $B/keys" > $B/conv.out 2>&1 || true
echo "=== helper"; cat $B/conv.out
grep -q '日本語' $B/conv.out || exit 1
echo "=== 「日本語」が出た ==="
