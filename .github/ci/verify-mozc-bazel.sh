#!/bin/sh
# verify-mozc.sh を bazel で走らせる。zakinko/bazel を組むところから始まる。
set -e
D=$(cd "$(dirname "$0")" && pwd)
MOZC_OPTIONS=bazel sh "$D/verify-mozc.sh"
