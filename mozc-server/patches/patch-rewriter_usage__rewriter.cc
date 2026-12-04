$NetBSD$

Big-endian support.  Read the usage dictionary with LittleToHost.

--- rewriter/usage_rewriter.cc.orig
+++ rewriter/usage_rewriter.cc
@@ -82,15 +82,19 @@
 
   // TODO(taku): To reduce memory footprint, better to replace it with
   // binary search over the conjugation_suffix_data directly.
+  // All the data are stored little-endian.
   for (const UsageDictItem& token : tokens) {
-    const absl::string_view key = string_array_[token.key_index];
-    const absl::string_view value = string_array_[token.value_index];
-    for (size_t i = conjugation_suffix_data_index[token.conjugation_id];
-         i < conjugation_suffix_data_index[token.conjugation_id + 1]; ++i) {
+    const absl::string_view key = string_array_[LittleToHost(token.key_index)];
+    const absl::string_view value =
+        string_array_[LittleToHost(token.value_index)];
+    const uint32_t conjugation_id = LittleToHost(token.conjugation_id);
+    for (size_t i = LittleToHost(conjugation_suffix_data_index[conjugation_id]);
+         i < LittleToHost(conjugation_suffix_data_index[conjugation_id + 1]);
+         ++i) {
       const absl::string_view key_suffix =
-          string_array_[conjugation_suffix[2 * i + 1]];
+          string_array_[LittleToHost(conjugation_suffix[2 * i + 1])];
       const absl::string_view value_suffix =
-          string_array_[conjugation_suffix[2 * i]];
+          string_array_[LittleToHost(conjugation_suffix[2 * i])];
       const StrPair key_value1(absl::StrCat(key, key_suffix),
                                absl::StrCat(value, value_suffix));
       key_value_usageitem_map_[key_value1] = &token;
@@ -160,7 +164,8 @@
     return nullptr;
   }
   // Check result key part is a prefix of the content_key.
-  const absl::string_view key = string_array_[itr->second->key_index];
+  const absl::string_view key =
+      string_array_[LittleToHost(itr->second->key_index)];
   if (candidate.content_key.starts_with(key)) {
     return itr->second;
   }
@@ -228,24 +233,24 @@
           token) {
         converter::Candidate* candidate = segment->mutable_candidate(j);
         DCHECK(candidate);
-        candidate->usage_id = token->usage_id;
+        candidate->usage_id = LittleToHost(token->usage_id);
 
-        const absl::string_view value_suffix =
-            string_array_[base_conjugation_suffix_[2 * token->conjugation_id]];
-        candidate->usage_title.assign(string_array_[token->value_index].data(),
-                                      string_array_[token->value_index].size());
+        const uint32_t conjugation_id = LittleToHost(token->conjugation_id);
+        const absl::string_view value_suffix = string_array_[LittleToHost(
+            base_conjugation_suffix_[2 * conjugation_id])];
+        const absl::string_view usage_value =
+            string_array_[LittleToHost(token->value_index)];
+        const absl::string_view meaning =
+            string_array_[LittleToHost(token->meaning_index)];
+        candidate->usage_title.assign(usage_value.data(), usage_value.size());
         candidate->usage_title.append(value_suffix.data(), value_suffix.size());
 
-        candidate->usage_description.assign(
-            string_array_[token->meaning_index].data(),
-            string_array_[token->meaning_index].size());
+        candidate->usage_description.assign(meaning.data(), meaning.size());
 
         MOZC_VLOG(2) << i << ":" << j << ":" << candidate->content_key << ":"
                      << candidate->content_value << ":"
-                     << string_array_[token->key_index] << ":"
-                     << string_array_[token->value_index] << ":"
-                     << token->conjugation_id << ":"
-                     << string_array_[token->meaning_index];
+                     << string_array_[LittleToHost(token->key_index)] << ":"
+                     << usage_value << ":" << conjugation_id << ":" << meaning;
         modified = true;
       }
     }
