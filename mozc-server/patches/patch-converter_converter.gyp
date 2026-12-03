$NetBSD$

3.35 adds converter_util.cc, which converter.cc uses.

prediction_protocol now lives in prediction_base.gyp.

--- converter/converter.gyp.orig
+++ converter/converter.gyp
@@ -39,6 +39,7 @@
       'sources': [
         '<(gen_out_mozc_dir)/dictionary/pos_matcher_impl.inc',
         'converter.cc',
+        'converter_util.cc',
         'history_reconstructor.cc',
         'reverse_converter.cc',
       ],
@@ -48,7 +49,7 @@
         '<(mozc_oss_src_dir)/composer/composer.gyp:composer',
         '<(mozc_oss_src_dir)/dictionary/pos_matcher.gyp:pos_matcher',
         '<(mozc_oss_src_dir)/prediction/prediction.gyp:prediction',
-        '<(mozc_oss_src_dir)/prediction/prediction.gyp:prediction_protocol',
+        '<(mozc_oss_src_dir)/prediction/prediction_base.gyp:prediction_protocol',
         '<(mozc_oss_src_dir)/protocol/protocol.gyp:commands_proto',
         '<(mozc_oss_src_dir)/request/request.gyp:conversion_request',
         '<(mozc_oss_src_dir)/rewriter/rewriter.gyp:rewriter',
