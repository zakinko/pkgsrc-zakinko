$NetBSD$

Hold genproto_prediction and prediction_protocol here rather than in
prediction.gyp.  config.gyp needs user_history_predictor.pb.h since
3.35, and prediction.gyp depends on config.gyp, so a dependency on
prediction.gyp would close a cycle between the two files.

--- prediction/prediction_base.gyp.orig
+++ prediction/prediction_base.gyp
@@ -58,5 +58,31 @@
         '<(mozc_oss_src_dir)/storage/storage.gyp:storage',
       ],
     },
+    {
+      'target_name': 'genproto_prediction',
+      'type': 'none',
+      'toolsets': ['host'],
+      'sources': [
+        'user_history_predictor.proto',
+      ],
+      'includes': [
+        '../protobuf/genproto.gypi',
+      ],
+    },
+    {
+      'target_name': 'prediction_protocol',
+      'type': 'static_library',
+      'hard_dependency': 1,
+      'sources': [
+        '<(proto_out_dir)/<(relative_dir)/user_history_predictor.pb.cc',
+      ],
+      'dependencies': [
+        '<(mozc_oss_src_dir)/protobuf/protobuf.gyp:protobuf',
+        'genproto_prediction#host',
+      ],
+      'export_dependent_settings': [
+        'genproto_prediction#host',
+      ],
+    },
   ],
 }
