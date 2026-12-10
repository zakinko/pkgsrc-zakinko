$NetBSD$

Find moc and the other Qt tools through pkg-config on the Unix systems
other than Linux and macOS too.  build_mozc.py names them "Unix"
(patch-build__mozc.py); without this qt_tool_dir is never set and the
rules run "<(qt_tool_dir)/moc" literally.

--- gui/qt_tool_dir.gypi.orig
+++ gui/qt_tool_dir.gypi
@@ -32,10 +32,10 @@
   'variables': {
     'variables': {
       'conditions': [
-        ['qt_ver==6 and target_platform=="Linux"', {
+        ['qt_ver==6 and (target_platform=="Linux" or target_platform=="Unix")', {
           'qt_tool_dir': '<!(pkg-config --variable=libexecdir Qt6Core)',
         }],
-        ['qt_ver==5 and target_platform=="Linux"', {
+        ['qt_ver==5 and (target_platform=="Linux" or target_platform=="Unix")', {
           'qt_tool_dir': '<!(pkg-config --variable=host_bins Qt5Core)',
         }],
         ['qt_ver==6 and target_platform=="Mac"', {
