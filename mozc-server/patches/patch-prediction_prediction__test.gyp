$NetBSD$

The tests follow the decoders that replaced
dictionary_prediction_aggregator in 3.35.

--- prediction/prediction_test.gyp.orig
+++ prediction/prediction_test.gyp
@@ -37,13 +37,17 @@
       'target_name': 'prediction_test',
       'type': 'executable',
       'sources': [
-        'dictionary_prediction_aggregator_test.cc',
+        'decoder_util_test.cc',
+        'dictionary_decoder_test.cc',
         'dictionary_predictor_test.cc',
+        'english_decoder_test.cc',
+        'handwriting_decoder_test.cc',
         'number_decoder_test.cc',
         'predictor_test.cc',
         'realtime_decoder_test.cc',
         'single_kanji_decoder_test.cc',
         'user_history_predictor_test.cc',
+        'zero_query_decoder_test.cc',
         'zero_query_dict_test.cc',
       ],
       'dependencies': [
