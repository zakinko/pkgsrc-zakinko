$NetBSD$

Big-endian support.  Write the usage dictionary as little-endian and drop
the static_assert that refused big-endian hosts.

--- rewriter/gen_usage_rewriter_dictionary_main.cc.orig
+++ rewriter/gen_usage_rewriter_dictionary_main.cc
@@ -37,11 +37,8 @@
 //    --output_usage_item_array=usage_item_array.data
 //    --output_string_array=string_array.data
 //
-// * Prerequisite
-// Little endian is assumed.
-//
 // * Output file format
-// The output data consists of five files:
+// The output data consists of five files, and integers are little endian:
 //
 // ** String array
 // All the strings (e.g., usage of word) are stored in this array and are
@@ -93,12 +90,12 @@
 // suffix array.
 
 #include <algorithm>
-#include <bit>
 #include <cstddef>
 #include <cstdint>
 #include <ios>
 #include <iostream>
 #include <map>
+#include <ostream>
 #include <set>
 #include <string>
 #include <utility>
@@ -112,6 +109,7 @@
 #include "absl/strings/str_split.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/container/serialized_string_array.h"
 #include "base/file_stream.h"
 #include "base/init_mozc.h"
@@ -260,9 +258,12 @@
   return iter->second;
 }
 
-void Convert() {
-  static_assert(std::endian::native == std::endian::little);
+void WriteUint32(std::ostream& os, uint32_t value) {
+  value = HostToLittle(value);
+  os.write(reinterpret_cast<const char*>(&value), 4);
+}
 
+void Convert() {
   // Load cforms_file
   absl::btree_map<std::string, std::vector<ConjugationType>> inflection_map;
   std::map<std::string, ConjugationType> baseform_map;
@@ -316,8 +317,8 @@
           Lookup(string_index, baseform_map[conj].key_suffix);
       const uint32_t value_suffix_index =
           Lookup(string_index, baseform_map[conj].value_suffix);
-      ostream.write(reinterpret_cast<const char*>(&key_suffix_index), 4);
-      ostream.write(reinterpret_cast<const char*>(&value_suffix_index), 4);
+      WriteUint32(ostream, key_suffix_index);
+      WriteUint32(ostream, value_suffix_index);
     }
   }
 
@@ -333,8 +334,8 @@
       conjugation_index[i] = out_count;
       if (conjugations.empty()) {
         const uint32_t index = Lookup(string_index, "");
-        ostream.write(reinterpret_cast<const char*>(&index), 4);
-        ostream.write(reinterpret_cast<const char*>(&index), 4);
+        WriteUint32(ostream, index);
+        WriteUint32(ostream, index);
         ++out_count;
       } else {
         using StrPair = std::pair<std::string, std::string>;
@@ -346,8 +347,8 @@
         for (const auto& kv : key_and_value_suffix_set) {
           const uint32_t value_suffix_index = Lookup(string_index, kv.first);
           const uint32_t key_suffix_index = Lookup(string_index, kv.second);
-          ostream.write(reinterpret_cast<const char*>(&value_suffix_index), 4);
-          ostream.write(reinterpret_cast<const char*>(&key_suffix_index), 4);
+          WriteUint32(ostream, value_suffix_index);
+          WriteUint32(ostream, key_suffix_index);
           ++out_count;
         }
       }
@@ -359,8 +360,9 @@
   {
     OutputFileStream ostream(absl::GetFlag(FLAGS_output_conjugation_index),
                              std::ios_base::out | std::ios_base::binary);
-    ostream.write(reinterpret_cast<const char*>(conjugation_index.data()),
-                  4 * conjugation_index.size());
+    for (const int index : conjugation_index) {
+      WriteUint32(ostream, index);
+    }
   }
 
   // Output usage data.
@@ -372,11 +374,11 @@
       const uint32_t key_index = Lookup(string_index, item.key);
       const uint32_t value_index = Lookup(string_index, item.value);
       const uint32_t meaning_index = Lookup(string_index, item.meaning);
-      ostream.write(reinterpret_cast<const char*>(&usage_id), 4);
-      ostream.write(reinterpret_cast<const char*>(&key_index), 4);
-      ostream.write(reinterpret_cast<const char*>(&value_index), 4);
-      ostream.write(reinterpret_cast<const char*>(&item.conjugation_id), 4);
-      ostream.write(reinterpret_cast<const char*>(&meaning_index), 4);
+      WriteUint32(ostream, usage_id);
+      WriteUint32(ostream, key_index);
+      WriteUint32(ostream, value_index);
+      WriteUint32(ostream, item.conjugation_id);
+      WriteUint32(ostream, meaning_index);
       ++usage_id;
     }
   }
