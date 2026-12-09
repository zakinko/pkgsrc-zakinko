# $NetBSD$

PKGNAME=	ibus-${DISTNAME}

INSTALLATION_DIRS+=	libexec share/ibus share/ibus/component \
			share/ibus-mozc

DEPENDS+=	xdg-utils-[0-9]*:../../misc/xdg-utils
DEPENDS+=	mozc-renderer-${PKGVERSION_NOREV}{,nb*}:../../zakinko/mozc-renderer
DEPENDS+=	mozc-server-${PKGVERSION_NOREV}{,nb*}:../../zakinko/mozc-server
DEPENDS+=	mozc-tool-${PKGVERSION_NOREV}{,nb*}:../../zakinko/mozc-tool

# 3.35 has no unix/ibus/ibus.gyp: upstream removed it in 2023.
# patch-unix_ibus_ibus.gyp brings back the last one and fits it to the 3.35
# sources, and --unix_frontend=ibus has build_mozc.py generate it.  The
# server directory goes into mozc.xml as the place of mozc_tool.
MOZC_GYP_ARGS=	--noqt --server_dir=${PREFIX}/libexec --unix_frontend=ibus

# mozc's pkg_config_repository collects only the -l flags of ibus-1.0 and
# glib, and Bazel does not read LDFLAGS, so the library path is given to
# cc_configure, as mozc-tool does for Qt.
MAKE_ENV+=	BAZEL_CXXOPTS=-std=gnu++17:-I${PREFIX}/include:-I${X11BASE}/include
MAKE_ENV+=	BAZEL_LINKOPTS=-L${PREFIX}/lib:${COMPILER_RPATH_FLAG}${PREFIX}/lib:-L${X11BASE}/lib:${COMPILER_RPATH_FLAG}${X11BASE}/lib

.include "../../zakinko/mozc-server/options.mk"

.if ${MOZC_BUILDER} == "bazel"
do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} \
		${PREFIX}/bin/bazel \
			--output_user_root=${WRKDIR}/bazel \
			build \
			unix/ibus:ibus_mozc unix/ibus:gen_mozc_xml \
			--jobs=${MAKE_JOBS:U1} \
			--host_action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--host_action_env=PATH=${PATH:Q} \
			--action_env=PATH=${PATH:Q} \
			--verbose_failures \
			${BAZEL_ARGS} \
			--config oss_linux --config release_build

MOZC_IBUS_OUT=	${WRKSRC}/bazel-out/${OSDEST}/bin/unix/ibus
MOZC_IBUS_XML=	${MOZC_IBUS_OUT}/mozc.xml
.else
do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} \
		${PYTHONBIN} build_mozc.py build -c ${MOZC_BUILD_MODE} \
			--jobs=${MAKE_JOBS:U1} \
			unix/ibus/ibus.gyp:ibus_mozc

MOZC_IBUS_OUT=	${WRKSRC}/out_${OSDEST}/${MOZC_BUILD_MODE}
MOZC_IBUS_XML=	${MOZC_IBUS_OUT}/gen/unix/ibus/mozc.xml
.endif

do-install:
	${INSTALL_PROGRAM} ${MOZC_IBUS_OUT}/ibus_mozc \
		${DESTDIR}${PREFIX}/libexec/ibus-engine-mozc
	${INSTALL_DATA} ${MOZC_IBUS_XML} \
		${DESTDIR}${PREFIX}/share/ibus/component/mozc.xml
	${INSTALL_DATA} ${WRKSRC}/data/images/unix/ime_product_icon_opensource-32.png \
		${DESTDIR}${PREFIX}/share/ibus-mozc/product_icon.png

.include "../../inputmethod/ibus/buildlink3.mk"
.include "../../zakinko/mozc-server/Makefile.common"

# Makefile.common sets the maintainer of the mozc packages; this one's is
# the tree's.
MAINTAINER=	ryoon@NetBSD.org

.include "../../mk/bsd.pkg.mk"
