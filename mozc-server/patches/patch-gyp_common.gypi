$NetBSD$

Give the Unix systems other than Linux and macOS the flags Linux gets:
-fPIC, -fno-exceptions and -pthread.  Without this they get none of them.

On macOS keep the Xcode.app compilers and the pinned SDK to the Mac IME
build.  The Unix target uses the compiler from the environment and the
SDK that is installed; with the SDK pinned, gyp fails when Xcode does not
carry that exact version.  It also names the architecture of the build
machine: without ARCHS gyp falls back to i386 when it cannot tell the
Xcode version, and the link fails.

On illumos and Solaris include gyp/sunos_unsigned_char.h before every
source file, so that int8_t stays signed under -funsigned-char, and link
libsocket and libnsl, which hold the socket calls there.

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
@@ -222,23 +235,67 @@
           '-Wno-deprecated',
         ],
       }],
-      ['OS=="mac"', {
-        'make_global_settings': [
-          ['CC', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang'],
-          ['CXX', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
-          ['LINK', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
-          ['LDPLUSPLUS', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
+      ['OS!="linux" and OS!="mac" and OS!="win"', {
+        'cflags': [
+          '<@(unix_cflags)',
+          '-fPIC',
+          '-fno-exceptions',
         ],
+        'cflags_cc': [
+          # We use deprecated <hash_map> and <hash_set> instead of upcoming
+          # <unordered_map> and <unordered_set>.
+          '-Wno-deprecated',
+        ],
+        'ldflags': [
+          '-pthread',
+        ],
         'conditions': [
+          ['OS=="netbsd"', {
+            'defines': [
+              '_NETBSD_SOURCE',
+            ],
+          }],
+          ['OS=="solaris"', {
+            # illumos and Solaris make int8_t a plain char whenever the ISA's
+            # char is signed, whatever -funsigned-char says.  Read the
+            # header that puts that right before anything else.
+            'cflags': [
+              '-include', '<(abs_depth)/gyp/sunos_unsigned_char.h',
+            ],
+            # The socket calls live in libsocket, and some of what they
+            # use in libnsl, rather than in libc.
+            'link_settings': {
+              'libraries': [
+                '-lsocket',
+                '-lnsl',
+              ],
+            },
+          }],
+        ],
+      }],
+      ['OS=="mac"', {
+        'conditions': [
           ['target_platform=="Mac"', {
+            'make_global_settings': [
+              ['CC', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang'],
+              ['CXX', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
+              ['LINK', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
+              ['LDPLUSPLUS', '/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++'],
+            ],
             'xcode_settings': {
               'ARCHS': ['x86_64'],
               'MACOSX_DEPLOYMENT_TARGET': '<(mac_deployment_target)',
+              'SDKROOT': 'macosx<(mac_sdk)',
             },
           }],
         ],
         'xcode_settings': {
-          'SDKROOT': 'macosx<(mac_sdk)',
+          # The Unix target on macOS builds with the compiler in the
+          # environment and the SDK that is installed, for the machine it
+          # runs on.  Without ARCHS gyp falls back to i386 when it cannot
+          # tell the Xcode version.
+          'SDKROOT': 'macosx',
+          'ARCHS': ['<!(uname -m)'],
           'GCC_ENABLE_CPP_EXCEPTIONS': 'NO',  # -fno-exceptions
           'GCC_SYMBOLS_PRIVATE_EXTERN': 'NO',  # No -fvisibility=hidden
           'OTHER_CFLAGS': [
