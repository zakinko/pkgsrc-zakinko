$NetBSD$

3.35 replaces dictionary_prediction_aggregator.cc with a set of decoders,
the split BUILD.bazel lists for the prediction target.

prediction_protocol moves to prediction_base.gyp, because config.gyp now
needs it and prediction.gyp already depends on config.gyp.

--- prediction/prediction.gyp.orig
+++ prediction/prediction.gyp
@@ -39,7 +39,10 @@
       'hard_dependency': 1,
       'sources': [
         'dictionary_predictor.cc',
-        'dictionary_prediction_aggregator.cc',
+        'decoder_util.cc',
+        'dictionary_decoder.cc',
+        'english_decoder.cc',
+        'handwriting_decoder.cc',
         'number_decoder.cc',
         'predictor.cc',
         'realtime_decoder.cc',
@@ -48,6 +51,7 @@
         'single_kanji_decoder.cc',
         'user_history_predictor.cc',
         'user_history_storage.cc',
+        'zero_query_decoder.cc',
       ],
       'dependencies': [
         '<(mozc_oss_src_dir)/base/absl.gyp:absl_strings',
@@ -67,34 +71,8 @@
         '<(mozc_oss_src_dir)/rewriter/rewriter.gyp:rewriter',
         '<(mozc_oss_src_dir)/storage/storage.gyp:storage',
         'prediction_base.gyp:suggestion_filter',
-        'prediction_protocol',
+        'prediction_base.gyp:prediction_protocol',
       ],
     },
-    {
-      'target_name': 'genproto_prediction',
-      'type': 'none',
-      'toolsets': ['host'],
-      'sources': [
-        'user_history_predictor.proto',
-      ],
-      'includes': [
-        '../protobuf/genproto.gypi',
-      ],
-    },
-    {
-      'target_name': 'prediction_protocol',
-      'type': 'static_library',
-      'hard_dependency': 1,
-      'sources': [
-        '<(proto_out_dir)/<(relative_dir)/user_history_predictor.pb.cc',
-      ],
-      'dependencies': [
-        '<(mozc_oss_src_dir)/protobuf/protobuf.gyp:protobuf',
-        'genproto_prediction#host',
-      ],
-      'export_dependent_settings': [
-        'genproto_prediction#host',
-      ],
-    },
   ],
 }
\ No newline at end of file
