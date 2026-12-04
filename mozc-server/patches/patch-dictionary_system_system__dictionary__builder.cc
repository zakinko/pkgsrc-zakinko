$NetBSD$

Big-endian support.  Write the frequent POS table as little-endian.

--- dictionary/system/system_dictionary_builder.cc.orig
+++ dictionary/system/system_dictionary_builder.cc
@@ -52,6 +52,7 @@
 #include "absl/strings/str_cat.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/file_stream.h"
 #include "base/file_util.h"
 #include "base/japanese_util.h"
@@ -141,7 +142,7 @@
   sections.push_back(token_array_section);
   uint32_t frequent_pos_array[256] = {0};
   for (auto [pos, index] : frequent_pos_) {
-    frequent_pos_array[index] = pos;
+    frequent_pos_array[index] = HostToLittle(pos);
   }
   DictionaryFileSection frequent_pos_section(
       absl::string_view(reinterpret_cast<const char*>(frequent_pos_array),
