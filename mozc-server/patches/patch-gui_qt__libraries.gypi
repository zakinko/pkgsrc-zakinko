$NetBSD$

Take the Qt flags from pkg-config on the Unix systems other than Linux
and macOS too.  build_mozc.py names them "Unix" (patch-build__mozc.py),
so a test for "NetBSD" never matched and Qt was left out.

--- gui/qt_libraries.gypi.orig
+++ gui/qt_libraries.gypi
@@ -108,7 +108,7 @@
         '$(SDKROOT)/System/Library/Frameworks/Carbon.framework',
       ]
     }],
-    ['target_platform=="Linux"', {
+    ['target_platform=="Linux" or target_platform=="Unix"', {
       'cflags': ['<!@(pkg-config --cflags Qt<(qt_ver)Widgets Qt<(qt_ver)Gui Qt<(qt_ver)Core)'],
       'libraries': ['<!@(pkg-config --libs Qt<(qt_ver)Widgets Qt<(qt_ver)Gui Qt<(qt_ver)Core)'],
     }],
