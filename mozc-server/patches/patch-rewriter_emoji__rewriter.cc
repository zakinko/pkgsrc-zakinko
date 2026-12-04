$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the emoji data fields with LittleToHost.

--- rewriter/emoji_rewriter.cc.orig
+++ rewriter/emoji_rewriter.cc
@@ -44,6 +44,7 @@
 #include "absl/strings/str_cat.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/container/serialized_string_array.h"
 #include "base/japanese_util.h"
 #include "base/strings/assign.h"
@@ -105,12 +106,13 @@
                                   const SerializedStringArray& string_array) {
   EmojiEntryList utf8_emoji_list;
   for (const EmojiData& token : emoji_data) {
-    absl::string_view utf8_emoji = string_array[token.emoji_index];
+    absl::string_view utf8_emoji =
+        string_array[LittleToHost(token.emoji_index)];
     if (utf8_emoji.empty()) {
       continue;
     }
-    utf8_emoji_list.emplace_back(utf8_emoji,
-                                 string_array[token.description_utf8_index]);
+    utf8_emoji_list.emplace_back(
+        utf8_emoji, string_array[LittleToHost(token.description_utf8_index)]);
   }
 
   absl::c_sort(utf8_emoji_list);
@@ -134,12 +136,14 @@
   std::vector<std::unique_ptr<converter::Candidate>> candidates;
   candidates.reserve(range.size());
   for (const EmojiData& token : range) {
-    absl::string_view utf8_emoji = string_array[token.emoji_index];
+    absl::string_view utf8_emoji =
+        string_array[LittleToHost(token.emoji_index)];
     if (utf8_emoji.empty()) {
       continue;
     }
     candidates.push_back(CreateCandidate(
-        key, utf8_emoji, string_array[token.description_utf8_index], cost));
+        key, utf8_emoji,
+        string_array[LittleToHost(token.description_utf8_index)], cost));
   }
   return candidates;
 }
@@ -189,7 +193,7 @@
           // following block
           if constexpr (std::is_same_v<std::decay_t<decltype(arg)>,
                                        EmojiData>) {
-            return string_array_[arg.key_index];  // key in tokens
+            return string_array_[LittleToHost(arg.key_index)];  // key in tokens
           } else {
             return arg;  // key in query.
           }
