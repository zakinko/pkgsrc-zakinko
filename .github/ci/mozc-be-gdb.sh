#!/bin/sh
# mozc の big endian の測り、abort した所の backtrace を取る。
#
# s390x の server は最初のキーで abort するが、CHECK の文言も log も残さ
# ない。x86 の runner の上で qemu-user の gdb の口を使い、server を gdb の
# 下で走らせて、abort した所の backtrace を出す。binary は前の run の
# artifact (be-bin/) を使い、s390x の library は Debian の image から
# 書き出した rootfs から引く。ARCH=amd64 で amd64 の binary を qemu-x86_64
# の user-mode で走らせると、qemu の user-mode 自体のせいかどうかの対照になる。
set -eu
WS=${GITHUB_WORKSPACE:-$(pwd)}
ARCH=${ARCH:-s390x}
case $ARCH in amd64) Q=qemu-x86_64; LIBDIR=x86_64-linux-gnu;; *) Q=qemu-$ARCH; LIBDIR=$ARCH-linux-gnu;; esac
R=$RUNNER_TEMP/$ARCH-root
sudo apt-get update -qq
sudo apt-get install -y -qq qemu-user gdb-multiarch > /dev/null
mkdir -p "$R"
docker create --platform linux/$ARCH --name be-root debian:13 > /dev/null
docker export be-root | tar xf - -C "$R"
docker rm be-root > /dev/null
ls "$R"/usr/lib/$LIBDIR/libstdc++.so.6* > /dev/null
# helper は組んだときの --server_dir (/build/src/out_linux/Release) から server
# を起こし、動いている server の path をそれと照合する。同じ所に置く。
B=/build/src/out_linux/Release
sudo mkdir -p "$B"; sudo chown -R "$(id -u)" /build
cp "$WS"/be-bin/* "$B"/; chmod +x "$B"/*
# mozc は profile の置き場が無いと server を起こさない (verify-mozc.sh)。
# runner は root ではないので、そのまま打てる。
export HOME=$RUNNER_TEMP/home; mkdir -p "$HOME/.config/mozc"
$Q -L "$R" -g 1234 "$B/mozc_server" > "$RUNNER_TEMP/server.out" 2>&1 &
sleep 3
cat > "$RUNNER_TEMP/gdb.cmd" <<GDB
set pagination off
set sysroot $R
target remote :1234
continue
thread apply all bt 30
info registers pc
GDB
gdb-multiarch -batch -x "$RUNNER_TEMP/gdb.cmd" "$B/mozc_server" > "$RUNNER_TEMP/gdb.out" 2>&1 &
GDBPID=$!
sleep 20
printf '(1 CreateSession)\n(2 SendKey 1 110)\n(3 SendKey 1 105)\n' | timeout 300 $Q -L "$R" "$B/mozc_emacs_helper" || true
timeout 300 sh -c "while kill -0 $GDBPID 2>/dev/null; do sleep 5; done" || true
echo "=== gdb"; cat "$RUNNER_TEMP/gdb.out"
echo "=== server"; cat "$RUNNER_TEMP/server.out"
find "$HOME" -name '*.log' | while read -r l; do echo "=== $l"; tail -80 "$l"; done
