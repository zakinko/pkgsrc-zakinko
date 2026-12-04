#!/bin/sh
# mozc の big endian の測り、段 2 (big endian の Debian の container の中)。
#
# 段 1 の木を OS の gcc と gyp と ninja で組み、mozc-be-test.sh で打つ。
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
# 組むのに数時間かかるので、binary を残して試験だけ回し直せるようにする。
mkdir -p "$WS/be-bin"
cp "$OUT/mozc_server" "$OUT/mozc_emacs_helper" "$WS/be-bin/"
# 打つのは一般ユーザなので、木を読めるようにしておく。
chmod -R a+rX /build
sh "$WS/.github/ci/mozc-be-test.sh" "$OUT"
