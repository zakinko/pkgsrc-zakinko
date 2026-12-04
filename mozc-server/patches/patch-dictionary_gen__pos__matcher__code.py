$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); have the generated POS ID accessors read through LittleToHost.

--- dictionary/gen_pos_matcher_code.py.orig
+++ dictionary/gen_pos_matcher_code.py
@@ -78,7 +78,7 @@
   def _GenerateGetMethod(rule_name, index):
     return (
         '  constexpr uint16_t Get%(rule_name)sId() const {\n'
-        '    return data_[%(index)d];\n'
+        '    return LittleToHost(data_[%(index)d]);\n'
         '  }'
         % {
             'rule_name': rule_name,
