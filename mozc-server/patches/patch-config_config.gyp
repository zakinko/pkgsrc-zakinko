$NetBSD$

3.35 moves stats_config_util.cc to gui/base/.

--- config/config.gyp.orig
+++ config/config.gyp
@@ -52,7 +52,7 @@
       'target_name': 'stats_config_util',
       'type': 'static_library',
       'sources': [
-        'stats_config_util.cc',
+        '../gui/base/stats_config_util.cc',
       ],
       'dependencies': [
         '<(mozc_oss_src_dir)/base/absl.gyp:absl_synchronization',
