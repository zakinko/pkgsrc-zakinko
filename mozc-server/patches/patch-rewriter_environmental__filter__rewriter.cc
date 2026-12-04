$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the emoji data fields with LittleToHost.

--- rewriter/environmental_filter_rewriter.cc.orig
+++ rewriter/environmental_filter_rewriter.cc
@@ -215,7 +215,8 @@
       MakeAlignedConstSpan<EmojiData>(token_array_data);
 
   for (const EmojiData& token : tokens) {
-    const uint32_t unicode_version_index = token.unicode_version_index;
+    const uint32_t unicode_version_index =
+        LittleToHost(token.unicode_version_index);
     // unicode_version_index will not be negative.
     if (unicode_version_index > EMOJI_MAX_VERSION) {
       continue;
@@ -225,7 +226,8 @@
     if (!results.contains(version)) {
       continue;
     }
-    const absl::string_view utf8_emoji = string_array[token.emoji_index];
+    const absl::string_view utf8_emoji =
+        string_array[LittleToHost(token.emoji_index)];
     results[version].push_back(Util::Utf8ToUtf32(utf8_emoji));
   }
   return results;
