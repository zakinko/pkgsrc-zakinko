$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the single kanji and variant tokens with LittleToHost.

--- dictionary/single_kanji_dictionary.cc.orig
+++ dictionary/single_kanji_dictionary.cc
@@ -116,16 +116,17 @@
   const auto iter = std::lower_bound(
       tokens.begin(), tokens.end(), key,
       [&](const Token& token, absl::string_view target_key) {
-        return single_kanji_string_array_[token.key_index] < target_key;
+        return single_kanji_string_array_[LittleToHost(token.key_index)] <
+               target_key;
       });
 
   if (iter == tokens.end() ||
-      single_kanji_string_array_[iter->key_index] != key) {
+      single_kanji_string_array_[LittleToHost(iter->key_index)] != key) {
     return kanji_list;
   }
 
   const absl::string_view values =
-      single_kanji_string_array_[iter->value_index];
+      single_kanji_string_array_[LittleToHost(iter->value_index)];
   if (use_svs) {
     std::string svs_values;
     if (TextNormalizer::NormalizeTextToSvs(values, &svs_values)) {
@@ -181,17 +182,19 @@
   const auto iter = std::lower_bound(
       tokens.begin(), tokens.end(), kanji_surface,
       [&](const Token& token, absl::string_view target_key) {
-        return variant_string_array_[token.target_index] < target_key;
+        return variant_string_array_[LittleToHost(token.target_index)] <
+               target_key;
       });
 
   if (iter == tokens.end() ||
-      variant_string_array_[iter->target_index] != kanji_surface) {
+      variant_string_array_[LittleToHost(iter->target_index)] !=
+          kanji_surface) {
     return false;
   }
 
   const absl::string_view original =
-      variant_string_array_[iter->original_index];
-  const uint32_t type_id = iter->variant_type;
+      variant_string_array_[LittleToHost(iter->original_index)];
+  const uint32_t type_id = LittleToHost(iter->variant_type);
   DCHECK_LT(type_id, variant_type_array_.size());
   // Format like "XXXのYYY"
   *desc = absl::StrCat(original, "の", variant_type_array_[type_id]);
