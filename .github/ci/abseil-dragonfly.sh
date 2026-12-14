#!/bin/sh
# abseil-dragonfly.yml の VM の中身。引数は abseil の木。root で走らせる。
# 一つ目の compile error で止まらず、落ちる所を全部並べてから試験を打つ。
set -eu
S=${1:?usage: $0 <abseil tree>}
uname -a
export ASSUME_ALWAYS_YES=yes
# base の gcc 8 では C++17 が心許ないので mozc と同じ gcc13 を使う。
pkg install -y gcc13 cmake ninja git > /dev/null
export CC=gcc13 CXX=g++13 LDFLAGS=-Wl,-rpath=/usr/local/lib/gcc13
$CXX --version | head -1
printf '#include "absl/debugging/internal/vdso_support.h"\n#ifdef ABSL_HAVE_ELF_MEM_IMAGE\nELF_MEM_IMAGE=yes\n#else\nELF_MEM_IMAGE=no\n#endif\n#ifdef ABSL_HAVE_VDSO_SUPPORT\nVDSO_SUPPORT=yes\n#else\nVDSO_SUPPORT=no\n#endif\n' |
	$CXX -std=c++17 -I"$S" -E -x c++ - | grep -E '^(ELF_MEM_IMAGE|VDSO_SUPPORT)='
B=/var/tmp/absl-build
rm -rf "$B"
cmake -S "$S" -B "$B" -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
	-DCMAKE_CXX_STANDARD=17 -DABSL_BUILD_TESTING=ON \
	-DABSL_LOCAL_GOOGLETEST_DIR="$S/gtest-src" > "$B.cmake.log" 2>&1 || { tail -50 "$B.cmake.log"; exit 1; }
T=""
for d in debugging base; do
	T="$T $(awk '/absl_cc_test\(/{f=1} f&&/NAME/{getline; gsub(/ /,""); print "absl_" $0; f=0}' "$S/absl/$d/CMakeLists.txt")"
done
rc=0
ninja -C "$B" -k 0 -j 4 $T > "$B.build.log" 2>&1 || rc=$?
echo "== build rc=$rc"
grep -E 'error|FAILED' "$B.build.log" | head -60 || true
cd "$B"
ctest -j 4 --output-on-failure -R "^absl_($(echo $T | sed 's/absl_//g; s/ /|/g'))\$" 2>&1 | tail -80 || true
exit $rc
