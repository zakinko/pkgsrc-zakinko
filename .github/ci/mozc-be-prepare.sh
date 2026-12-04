#!/bin/sh
# mozc の big endian の測り、段 1 (x86 の runner)。
#
# pkgsrc を手元に bootstrap し、zakinko/mozc-server を当て物を当てた段まで
# 進めて、その木 (dist/ の配布物を含む) を一つの tar にする。依存は要らない
# ので SKIP_DEPENDS=yes で進める。組むのは段 2 の big endian の container。
set -eu
WS=${GITHUB_WORKSPACE:-$(pwd)}
REAL=${RUNNER_TEMP:-$WS/.tmp}/mozc-be
mkdir -p "$REAL"
cd "$REAL"
curl -fsSL -o pkgsrc.tar.gz http://cdn.netbsd.org/pub/pkgsrc/current/pkgsrc.tar.gz
tar xzf pkgsrc.tar.gz
TREE=$REAL/pkgsrc
# overlay は symlink にしない。../../mk が元の木へ抜ける。
rm -rf "$TREE/zakinko"
mkdir "$TREE/zakinko"
(cd "$WS" && tar cf - --exclude .git .) | (cd "$TREE/zakinko" && tar xf -)
cd "$TREE/bootstrap"
./bootstrap --unprivileged --prefix="$REAL/pkg" --workdir="$REAL/bw" > "$REAL/bootstrap.log" 2>&1 \
	|| { tail -50 "$REAL/bootstrap.log"; exit 1; }
PATH=$REAL/pkg/bin:$REAL/pkg/sbin:$PATH
# SKIP_DEPENDS は道具の依存まで飛ばすので、展開に使う bsdtar
# (archivers/libarchive。mozc は EXTRACT_USING=bsdtar) と、当て物に使う
# nbpatch (devel/nbpatch) を先に入れる。
for d in archivers/libarchive devel/nbpatch; do
	(cd "$TREE/$d" && bmake install WRKOBJDIR="$REAL/obj" > "$REAL/tool.log" 2>&1) \
		|| { tail -30 "$REAL/tool.log"; exit 1; }
done
cd "$TREE/zakinko/mozc-server"
bmake patch SKIP_DEPENDS=yes WRKOBJDIR="$REAL/obj"
W=$(bmake show-var VARNAME=WRKSRC SKIP_DEPENDS=yes WRKOBJDIR="$REAL/obj")
# pre-configure が張る dist/ の symlink は配布物を指すので、実体で包む。
bmake pre-configure SKIP_DEPENDS=yes WRKOBJDIR="$REAL/obj" 2>/dev/null || true
ls -la "$W/dist" || true
tar chzf "$WS/mozc-src.tar.gz" -C "$(dirname "$W")" "$(basename "$W")"
ls -l "$WS/mozc-src.tar.gz"
