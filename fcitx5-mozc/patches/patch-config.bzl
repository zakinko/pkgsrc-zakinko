$NetBSD$

Point the Linux locations at pkgsrc.  With --config oss_linux,
mozc_select() takes the linux arm on NetBSD too, so base:system_util is
compiled with MOZC_SERVER_DIR from here, and that wins over the default in
base/system_util.cc.  Left at /usr/lib/mozc, the module cannot start
mozc_server.

--- config.bzl.orig
+++ config.bzl
@@ -37,9 +37,9 @@
 
 BAZEL_TOOLS_PREFIX = "@bazel_tools"
 
-LINUX_MOZC_BROWSER_COMMAND = "/usr/bin/xdg-open"
-LINUX_MOZC_ICONS_DIR = "/usr/share/icons/mozc"
-LINUX_MOZC_SERVER_DIR = "/usr/lib/mozc"
+LINUX_MOZC_BROWSER_COMMAND = "@PREFIX@/bin/xdg-open"
+LINUX_MOZC_ICONS_DIR = "@PREFIX@/share/icons/mozc"
+LINUX_MOZC_SERVER_DIR = "@PREFIX@/libexec"
 LINUX_MOZC_DOCUMENT_DIR = LINUX_MOZC_SERVER_DIR + "/documents"
 IBUS_COMPONENT_DIR = "/usr/share/ibus/component"
 IBUS_MOZC_INSTALL_DIR = "/usr/share/ibus-mozc"
