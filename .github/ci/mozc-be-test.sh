#!/bin/sh
# mozc の big endian の測り、打つ段。引数は mozc_server と mozc_emacs_helper
# の在る dir。mozc_emacs_helper に n-i-h-o-n-g-o と空白を送って「日本語」が
# 出るかを見る。手順は verify-mozc.sh の「打てるか」と同じ。
#
# helper に server を起こさせると server の標準エラーが捨てられ、落ちたとき
# に abseil の CHECK の文言が残らない。server を先に自分で起こし、その出力を
# 取っておく。
set -u
BIN=${1:?usage: $0 <bin dir>}
HOME=/build/home; mkdir -p "$HOME"; export HOME
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > /build/keys
# qemu の user-mode では、別のプロセスの /proc/<pid>/exe が mozc_server で
# なく qemu を指す。server の見張り役 (SessionWatchDog) は自分の server に
# IPC で問い合わせ、server の path が合わないので失敗し続け、LOG(FATAL) で
# server を止める (gdb で backtrace を取って確かめた)。見張り役が動き出す
# までの間を上限の 600 秒にして、その前に打ち終える。
"$BIN/mozc_server" --watch_dog_interval=600 > /build/server.out 2>&1 &
# qemu の user-mode では起動に時間がかかる。
sleep 30
"$BIN/mozc_emacs_helper" < /build/keys > /build/conv.out 2>&1
echo "=== helper"; cat /build/conv.out
sleep 5
echo "=== server の出力"; cat /build/server.out
find "$HOME" -name '*.log' | while read -r l; do echo "=== $l"; tail -80 "$l"; done
grep -q '日本語' /build/conv.out || exit 1
echo "=== big endian で「日本語」が出た ==="
