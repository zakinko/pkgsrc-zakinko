# $NetBSD$

PKGNAME=	fcitx5-${DISTNAME}

INSTALLATION_DIRS+=	lib/fcitx5
INSTALLATION_DIRS+=	share/fcitx5/addon
INSTALLATION_DIRS+=	share/fcitx5/inputmethod
.for lang in ca da de fr he ja ka ko ru sv tr vi zh_CN zh_TW
INSTALLATION_DIRS+=	share/locale/${lang}/LC_MESSAGES
.endfor
INSTALLATION_DIRS+=	share/metainfo
.for size in 128x128 32x32 48x48
INSTALLATION_DIRS+=	share/icons/hicolor/${size}/apps
.endfor

USE_TOOLS+=	bash

DEPENDS+=	xdg-utils-[0-9]*:../../misc/xdg-utils
DEPENDS+=	mozc-server>=3.35:../../zakinko/mozc-server
DEPENDS+=	mozc-renderer>=3.35:../../zakinko/mozc-renderer
DEPENDS+=	mozc-tool>=3.35:../../zakinko/mozc-tool

# pkg_config_repository asks pkg-config for --libs-only-l, so the -L for the
# Fcitx5 libraries is lost, and Bazel runs the link with env - so LDFLAGS
# does not reach it either.  cc_configure reads BAZEL_LINKOPTS, as in
# zakinko/mozc-tool.
MAKE_ENV+=	BAZEL_CXXOPTS=-std=gnu++17:-I${PREFIX}/include
MAKE_ENV+=	BAZEL_LINKOPTS=-L${PREFIX}/lib:${COMPILER_RPATH_FLAG}${PREFIX}/lib

do-build:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} \
		${PREFIX}/bin/bazel \
			--output_user_root=${WRKDIR}/bazel \
			build \
			unix/fcitx5:fcitx5-mozc.so \
			--jobs=${MAKE_JOBS:U1} \
			--host_action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--action_env=CWRAPPERS_CONFIG_DIR=${CWRAPPERS_CONFIG_DIR} \
			--host_action_env=PATH=${PATH:Q} \
			--action_env=PATH=${PATH:Q} \
			--verbose_failures \
			${BAZEL_ARGS} \
			--config oss_linux --config release_build

do-install:
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${INSTALL_ENV} \
		${BASH} ../scripts/install_fcitx5_bazel
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${INSTALL_ENV} \
		${BASH} ../scripts/install_fcitx5_data
	cd ${WRKSRC} && ${SETENV} ${MAKE_ENV} ${INSTALL_ENV} \
		${BASH} ../scripts/install_fcitx5_icons

.include "../../inputmethod/fcitx5/buildlink3.mk"
.include "../../zakinko/fcitx5-mozc/Makefile.common"
.include "../../graphics/hicolor-icon-theme/buildlink3.mk"
.include "../../devel/gettext-tools/msgfmt-desktop.mk"
.include "../../mk/bsd.pkg.mk"
