#!/bin/sh
# mozc の big endian の測り、段 1 の別の形。pkgsrc の当て物の代わりに、
# zakinko/mozc の枝 (upstream の master に big endian の直しと、試験台だけの
# GYP の重ね合わせを載せた物) をそのまま包む。third_party は master が
# MODULE.bazel で指す版と同じ commit (mozc-server/Makefile.common と同じ)。
set -eu
REF=${1:?usage: $0 <zakinko/mozc ref>}
WS=${GITHUB_WORKSPACE:-$(pwd)}
T=${RUNNER_TEMP:-$WS/.tmp}/mozc-git
rm -rf "$T"; mkdir -p "$T"
git clone -q --depth 1 -b "$REF" https://github.com/zakinko/mozc.git "$T/mozc"
cd "$T/mozc/src"
git -C .. log -3 --oneline
while read -r repo commit dir; do
	mkdir -p "third_party/$dir"
	curl -fsSL "https://github.com/$repo/archive/$commit.tar.gz" |
		tar xz --strip-components=1 -C "third_party/$dir"
done <<'LIST'
google/googletest 52eb8108c5bdec04579160ae17225d66034bd723 gtest
chromium/gyp 9ecf45e37677743503342ee4c6a76eaee80e4a7f gyp
hiroyuki-komatsu/japanese-usage-dictionary e5b3425575734c323e1d947009dd74709437b684 japanese_usage_dictionary
protocolbuffers/protobuf 4b0c3aacf0657fbf38253b38918d3358dd4319ec protobuf
abseil/abseil-cpp 255c84dadd029fd8ad25c5efb5933e47beaa00c7 abseil-cpp
LIST
tar czf "$WS/mozc-src.tar.gz" -C "$T/mozc" src
ls -l "$WS/mozc-src.tar.gz"
