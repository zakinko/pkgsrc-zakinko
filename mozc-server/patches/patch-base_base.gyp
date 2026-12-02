$NetBSD$

3.34 gave up on Singleton and dropped singleton.h with it.  The GYP side still
has a target that builds nothing but singleton, so it goes.

What replaces it, protobuf_util, is new in 3.34 and is needed by
renderer_style_handler.  Its dependencies match the target of the same name in
BUILD.bazel.

3.35 adds base/date_util.cc and base/strings/strip.cc.  Both are small
libraries in BUILD.bazel; here they join the base target.

--- base/base.gyp.orig
+++ base/base.gyp
@@ -87,7 +87,6 @@
       'dependencies': [
         'base.gyp:version',
         'base_core',  # for logging, util, version
-        'singleton',
       ],
     },
     {
@@ -95,6 +94,7 @@
       'type': 'static_library',
       'toolsets': ['host', 'target'],
       'sources': [
+        'date_util.cc',
         'environ.cc',
         'file/recursive.cc',
         'file/temp_dir.cc',
@@ -104,6 +104,7 @@
         'log_file.cc',
         'mmap.cc',
         'random.cc',
+        'strings/strip.cc',
         'strings/unicode.cc',
         'strings/internal/utf8_internal.cc',
         'system_util.cc',
@@ -115,7 +116,6 @@
         'clock',
         'flags',
         'hash',
-        'singleton',
         'absl.gyp:absl_log',
         'absl.gyp:absl_random',
         'absl.gyp:absl_status',
@@ -200,14 +200,16 @@
       ],
     },
     {
-      'target_name': 'singleton',
+      'target_name': 'protobuf_util',
       'type': 'static_library',
       'toolsets': ['host', 'target'],
       'sources': [
-        'singleton.cc',
+        'protobuf_util.cc',
       ],
       'dependencies': [
-        'absl.gyp:absl_base',
+        '<(mozc_oss_src_dir)/protobuf/protobuf.gyp:protobuf',
+        'absl.gyp:absl_strings',
+        'base_core',
       ],
     },
     {
@@ -226,7 +228,6 @@
         'clock.cc',
       ],
       'dependencies': [
-        'singleton',
         'absl.gyp:absl_time',
       ],
     },
