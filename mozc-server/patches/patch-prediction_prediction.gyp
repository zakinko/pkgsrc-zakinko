$NetBSD$

3.35 replaces dictionary_prediction_aggregator.cc with a set of decoders,
the split BUILD.bazel lists for the prediction target.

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
