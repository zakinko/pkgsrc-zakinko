#!/bin/sh
# mozc の big endian の測り、打つ段。引数は mozc_server と mozc_emacs_helper
# の在る dir で、組んだときの --server_dir と同じ所であること (helper はそこ
# から server を起こす)。手順は verify-mozc.sh の「打てるか」と同じで、
# mozc_emacs_helper に n-i-h-o-n-g-o と空白を送って「日本語」が出るかを見る。
#
# mozc は root を拒む (base/run_level.cc)。一般ユーザで測り、profile の
# 置き場も先に作る。無ければ server は起動せず、helper の SendKey は
# "Session failed" になる。
set -u
BIN=${1:?usage: $0 <bin dir>}
id mozctest > /dev/null 2>&1 || useradd -m -s /bin/sh mozctest
su - mozctest -c 'mkdir -p ~/.config/mozc'
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n(4 SendKey 1 104)\n(5 SendKey 1 111)\n(6 SendKey 1 110)\n(7 SendKey 1 103)\n(8 SendKey 1 111)\n(9 SendKey 1 32)\n' > /build/keys
chmod 644 /build/keys
su - mozctest -c "$BIN/mozc_emacs_helper < /build/keys" > /build/conv.out 2>&1
echo "=== helper"; cat /build/conv.out
find /home/mozctest -name '*.log' | while read -r l; do echo "=== $l"; tail -80 "$l"; done
grep -q '日本語' /build/conv.out || exit 1
echo "=== 「日本語」が出た ==="
