$NetBSD$

Give the Unix systems other than Linux and macOS the flags Linux gets:
-fPIC, -fno-exceptions and -pthread.  Without this they get none of them.

--- gyp/common.gypi.orig
+++ gyp/common.gypi
@@ -74,6 +74,13 @@
       '-fstack-protector',
       '--param=ssp-buffer-size=4',
     ],
+    # unix_cflags will be used on the Unix systems other than Linux and macOS.
+    'unix_cflags': [
+      '<@(gcc_cflags)',
+      '-fPIC',
+      '-fno-exceptions',
+      '<!(echo $CFLAGS)',
+    ],
     # mac_cflags will be used in Mac.
     # Xcode 4.5 which we are currently using does not support ssp-buffer-size.
     # TODO(horo): When we can use Xcode 4.6 which supports ssp-buffer-size,
@@ -103,6 +110,12 @@
         'compiler_target': 'gcc',
         'compiler_host': 'gcc',
       }],
+      ['target_platform=="Unix"', {
+        'compiler_target': 'gcc',
+        'compiler_target_version_int': 409,  # GCC 4.9 or higher
+        'compiler_host': 'gcc',
+        'compiler_host_version_int': 409,  # GCC 4.9 or higher
+      }],
     ],
   },
   'target_defaults': {
@@ -222,6 +235,28 @@
           '-Wno-deprecated',
         ],
       }],
+      ['OS!="linux" and OS!="mac" and OS!="win"', {
+        'cflags': [
+          '<@(unix_cflags)',
+          '-fPIC',
+          '-fno-exceptions',
+        ],
+        'cflags_cc': [
+          # We use deprecated <hash_map> and <hash_set> instead of upcoming
+          # <unordered_map> and <unordered_set>.
+          '-Wno-deprecated',
+        ],
+        'ldflags': [
+          '-pthread',
+        ],
+        'conditions': [
+          ['OS=="netbsd"', {
+            'defines': [
+              '_NETBSD_SOURCE',
+            ],
+          }],
+        ],
+      }],
       ['OS=="mac"', {
         'make_global_settings': [
           ['CC', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang'],
