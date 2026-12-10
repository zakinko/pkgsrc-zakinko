# $NetBSD$

PKGNAME=	${DISTNAME:S/mozc-/uim-mozc-/}

INSTALLATION_DIRS+=	lib/uim/plugin share/uim/pixmaps

DEPENDS+=	mozc-server-${PKGVERSION_NOREV}{,nb*}:../../zakinko/mozc-server

# The uim front end is not part of mozc.  It lives in e-kato/macuim, under
# Mozc/uim (sources and uim.gyp) and Mozc/scm.  The commit is the one the
# Arch Linux AUR package uim-mozc builds with mozc 3.34.6239.
GITHUB_SUBMODULES+=	e-kato macuim 7beac7ba000e0459a4dc933f3873b521664d2665 uim

# AUR's mozc.patch brings the macuim sources up to the current mozc API
# (candidate_window, SWITCH_COMPOSITION_MODE, absl logging).
UIM_MOZC_AUR=				186d5689ae73e9239b4024c16adaea39af76d7ad
UIM_MOZC_PATCH=				uim-mozc-mozc.patch-${UIM_MOZC_AUR}
PATCHFILES+=				${UIM_MOZC_PATCH}
SITES.${UIM_MOZC_PATCH}=		-https://aur.archlinux.org/cgit/aur.git/plain/mozc.patch?h=uim-mozc&id=${UIM_MOZC_AUR}
PATCH_DIST_STRIP.${UIM_MOZC_PATCH}=	-p1

# --unix_frontend=uim has build_mozc.py generate unix/uim/uim.gyp.
MOZC_GYP_ARGS=	--noqt --unix_frontend=uim

# mozc's pkg_config_repository collects only the -l flags of uim, and Bazel
# does not read LDFLAGS, so the library path is given to cc_configure, as
# mozc-tool does for Qt.  files/BUILD.bazel is AUR's.
MAKE_ENV+=	BAZEL_CXXOPTS=-std=gnu++17:-I${PREFIX}/include:-I${X11BASE}/include
MAKE_ENV+=	BAZEL_LINKOPTS=-L${PREFIX}/lib:${COMPILER_RPATH_FLAG}${PREFIX}/lib

.include "../../zakinko/mozc-server/options.mk"

# Makefile.common owns post-extract, so the front end is put in place here.
# The PATCHFILES above apply to it after this.
pre-patch:
	${CP} -R ${WRKSRC}/uim/Mozc/uim ${WRKSRC}/unix/uim
	${CP} ${FILESDIR}/BUILD.bazel ${WRKSRC}/unix/uim/BUILD.bazel

.if ${MOZC_BUILDER} == "bazel"
do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} \
		${PREFIX}/bin/bazel \
			--output_user_root=${WRKDIR}/bazel \
			build \
			unix/uim:uim-mozc \
			--jobs=${MAKE_JOBS:U1} \
			--host_action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--host_action_env=PATH=${PATH:Q} \
			--action_env=PATH=${PATH:Q} \
			--verbose_failures \
			${BAZEL_ARGS} \
			--config oss_linux --config release_build

MOZC_UIM_SO=	${WRKSRC}/bazel-out/${OSDEST}/bin/unix/uim/libuim-mozc.so
.else
do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} \
		${PYTHONBIN} build_mozc.py build -c ${MOZC_BUILD_MODE} \
			--jobs=${MAKE_JOBS:U1} \
			unix/uim/uim.gyp:uim-mozc

MOZC_UIM_SO=	${WRKSRC}/out_${OSDEST}/${MOZC_BUILD_MODE}/libuim-mozc.so
.endif

do-install:
	${INSTALL_LIB} ${MOZC_UIM_SO} \
		${DESTDIR}${PREFIX}/lib/uim/plugin/libuim-mozc.so
	${INSTALL_DATA} ${WRKSRC}/data/images/unix/ime_product_icon_opensource-32.png \
		${DESTDIR}${PREFIX}/share/uim/pixmaps/mozc.png
	${INSTALL_DATA} ${WRKSRC}/data/images/unix/ui-tool.png \
		${DESTDIR}${PREFIX}/share/uim/pixmaps/mozc_tool_selector.png
	${INSTALL_DATA} ${WRKSRC}/data/images/unix/ui-properties.png \
		${DESTDIR}${PREFIX}/share/uim/pixmaps/mozc_tool_config_dialog.png
	${INSTALL_DATA} ${WRKSRC}/data/images/unix/ui-dictionary.png \
		${DESTDIR}${PREFIX}/share/uim/pixmaps/mozc_tool_dictionary_tool.png
.for f in mozc-custom.scm mozc-key-custom.scm mozc.scm
	${INSTALL_DATA} ${WRKSRC}/uim/Mozc/scm/${f} ${DESTDIR}${PREFIX}/share/uim
.endfor

UIM_MODULES=	mozc
.include "../../inputmethod/uim/modules.mk"

.include "../../inputmethod/uim/buildlink3.mk"
.include "../../zakinko/mozc-server/Makefile.common"

# The macuim tarball and the AUR patch are not mozc-server's, so they are
# summed here rather than in the shared distinfo, where a makesum in
# mozc-server would drop them.  The shared patches are summed here too.
DISTINFO_FILE=	${.CURDIR}/distinfo
MAINTAINER=	ryoon@NetBSD.org

.include "../../mk/bsd.pkg.mk"
