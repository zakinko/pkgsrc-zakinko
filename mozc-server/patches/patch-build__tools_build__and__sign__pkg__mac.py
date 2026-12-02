$NetBSD$

ActivatePane.bundle and DevConfirmPane.bundle are no longer built in 3.35
(see patch-mac_mac.gyp), so there is nothing to sign.

--- build_tools/build_and_sign_pkg_mac.py.orig
+++ build_tools/build_and_sign_pkg_mac.py
@@ -95,9 +95,7 @@
   ] + [
       product_name + '.app',
       'AboutDialog.app',
-      'ActivatePane.bundle',
       'ConfigDialog.app',
-      'DevConfirmPane.bundle',
       'DictionaryTool.app',
       'ErrorMessageDialog.app',
       'UninstallGoogleJapaneseInput.app',
