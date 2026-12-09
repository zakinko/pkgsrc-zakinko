#!/bin/sh
# zakinko/bazel を組んで入れ、そのまま mozc-server と mozc-elisp を bazel の
# option で組んで変換まで見る。vmactions/netbsd-vm の中で root で走る。
set -e
D=$(cd "$(dirname "$0")" && pwd)
KEEP_BAZEL=1 sh "$D/verify-bazel.sh"
MOZC_OPTIONS=bazel sh "$D/verify-mozc.sh"
echo "MOZC_BUILDER=$(cd /usr/pkgsrc/zakinko/mozc-server && make show-var VARNAME=MOZC_BUILDER)"
