$NetBSD$

3.35 moves stats_config_util_test.cc to gui/base/.

--- config/config_test.gyp.orig
+++ config/config_test.gyp
@@ -69,7 +69,7 @@
       'target_name': 'stats_config_util_test',
       'type': 'executable',
       'sources': [
-        'stats_config_util_test.cc',
+        '../gui/base/stats_config_util_test.cc',
       ],
       'dependencies': [
         '<(mozc_oss_src_dir)/testing/testing.gyp:gtest_main',
