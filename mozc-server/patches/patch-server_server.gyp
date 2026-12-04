$NetBSD$

On macOS build mozc_server as a plain executable for the Unix target.
The Converter app bundle and its Breakpad framework belong to the Mac IME
build.

--- server/server.gyp.orig
+++ server/server.gyp
@@ -53,7 +53,7 @@
         'mozc_server_lib',
       ],
       'conditions': [
-        ['OS=="mac"', {
+        ['OS=="mac" and target_platform=="Mac"', {
           'product_name': '<(branding)Converter',
           'sources': [
             'Info.plist',
