$NetBSD$

3.35 moves stats_config_util.cc to gui/base/.

character_form_manager.h includes user_history_predictor.pb.h since
3.35.  Depend on prediction_protocol and export it, so the generated
header is built before every object that includes character_form_manager.h.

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
@@ -70,11 +70,15 @@
         '<(mozc_oss_src_dir)/base/base.gyp:base',
         '<(mozc_oss_src_dir)/base/base.gyp:config_file_stream',
         '<(mozc_oss_src_dir)/base/base.gyp:japanese_util',
+        '<(mozc_oss_src_dir)/prediction/prediction_base.gyp:prediction_protocol',
         '<(mozc_oss_src_dir)/protocol/protocol.gyp:config_proto',
         # storage.gyp:storage is depended by character_form_manager.
         # TODO(komatsu): delete this line.
         '<(mozc_oss_src_dir)/storage/storage.gyp:storage',
-      ]
+      ],
+      'export_dependent_settings': [
+        '<(mozc_oss_src_dir)/prediction/prediction_base.gyp:prediction_protocol',
+      ],
     },
   ],
 }
