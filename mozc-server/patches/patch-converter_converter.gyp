$NetBSD$

3.35 adds converter_util.cc, which converter.cc uses.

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
