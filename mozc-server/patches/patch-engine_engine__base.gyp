$NetBSD$

modules.h includes prediction/user_history_storage.h since 3.35, which
includes user_history_predictor.pb.h.

--- engine/engine_base.gyp.orig
+++ engine/engine_base.gyp
@@ -53,6 +53,7 @@
         '<(mozc_oss_src_dir)/dictionary/pos_matcher.gyp:pos_matcher',
         '<(mozc_oss_src_dir)/dictionary/system/system_dictionary.gyp:system_dictionary',
         '<(mozc_oss_src_dir)/dictionary/system/system_dictionary.gyp:value_dictionary',
+        '<(mozc_oss_src_dir)/prediction/prediction_base.gyp:prediction_protocol',
         '<(mozc_oss_src_dir)/prediction/prediction_base.gyp:suggestion_filter',
         '<(mozc_oss_src_dir)/protocol/protocol.gyp:commands_proto',
         '<(mozc_oss_src_dir)/protocol/protocol.gyp:user_dictionary_storage_proto',
