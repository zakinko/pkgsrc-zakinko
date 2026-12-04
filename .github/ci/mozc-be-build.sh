#!/bin/sh
# mozc の big endian の測り、段 2 (big endian の Debian の container の中)。
#
# 段 1 の木を OS の gcc と gyp と ninja で組み、mozc_emacs_helper に
# n-i-h-o-n-g-o と空白を送って「日本語」が出るかを見る。手順は
# verify-mozc.sh の「打てるか」と同じ。
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
	g++ make python3 python3-six ninja-build gyp file ca-certificates > /dev/null
uname -m
python3 -c 'import sys; print("byteorder", sys.byteorder)'
WS=${WS:-/ws}
mkdir -p /build && cd /build
tar xzf "$WS/mozc-src.tar.gz"
# 段 1 は WRKSRC (mozc の src そのもの) を包んでいる。
cd "$(dirname "$(find /build -maxdepth 3 -name build_mozc.py | head -1)")"
OUT=$(pwd)/out_linux/Release
python3 build_mozc.py gyp --noqt --target_platform=Linux --gypdir=/usr/bin \
	--server_dir="$OUT"
python3 build_mozc.py build -c Release --jobs="$(nproc)" \
	server/server.gyp:mozc_server unix/emacs/emacs.gyp:mozc_emacs_helper
file "$OUT/mozc_server" "$OUT/mozc_emacs_helper"
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > /build/keys
HOME=/build/home; mkdir -p "$HOME"; export HOME
"$OUT/mozc_emacs_helper" < /build/keys > /build/conv.out 2>&1 || true
cat /build/conv.out
# server が落ちたときに何処で止まったかを見る。mozc は ~/.mozc に log を書く。
for l in "$HOME"/.mozc/*.log; do [ -f "$l" ] && { echo "=== $l"; tail -60 "$l"; }; done
grep -q '日本語' /build/conv.out
echo "=== big endian で「日本語」が出た ==="
