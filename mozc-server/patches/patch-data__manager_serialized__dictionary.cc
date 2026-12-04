$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); write and verify the token arrays as little-endian, and drop the
static_assert that refused big-endian hosts.

--- data_manager/serialized_dictionary.cc.orig
+++ data_manager/serialized_dictionary.cc
@@ -30,7 +30,6 @@
 #include "data_manager/serialized_dictionary.h"
 
 #include <algorithm>
-#include <bit>
 #include <cstdint>
 #include <cstring>
 #include <istream>
@@ -112,8 +111,6 @@
     const std::map<std::string, TokenList>& dic,
     std::unique_ptr<uint32_t[]>* output_token_array_buf,
     std::unique_ptr<uint32_t[]>* output_string_array_buf) {
-  static_assert(std::endian::native == std::endian::little);
-
   // Build a mapping from string to its index in a serialized string array.
   // Note that duplicate keys share the same index, so data is slightly
   // compressed.
@@ -150,13 +147,13 @@
         const uint32_t desc_index = string_index[token_ptr->description];
         const uint32_t adddesc_index =
             string_index[token_ptr->additional_description];
-        iter = StoreUnaligned<uint32_t>(key_index, iter);
-        iter = StoreUnaligned<uint32_t>(value_index, iter);
-        iter = StoreUnaligned<uint32_t>(desc_index, iter);
-        iter = StoreUnaligned<uint32_t>(adddesc_index, iter);
-        iter = StoreUnaligned<uint16_t>(token_ptr->lid, iter);
-        iter = StoreUnaligned<uint16_t>(token_ptr->rid, iter);
-        iter = StoreUnaligned<uint16_t>(token_ptr->cost, iter);
+        iter = StoreUnaligned<uint32_t>(HostToLittle(key_index), iter);
+        iter = StoreUnaligned<uint32_t>(HostToLittle(value_index), iter);
+        iter = StoreUnaligned<uint32_t>(HostToLittle(desc_index), iter);
+        iter = StoreUnaligned<uint32_t>(HostToLittle(adddesc_index), iter);
+        iter = StoreUnaligned<uint16_t>(HostToLittle(token_ptr->lid), iter);
+        iter = StoreUnaligned<uint16_t>(HostToLittle(token_ptr->rid), iter);
+        iter = StoreUnaligned<uint16_t>(HostToLittle(token_ptr->cost), iter);
         iter = StoreUnaligned<uint16_t>(static_cast<uint16_t>(0), iter);
       }
     }
@@ -222,10 +219,10 @@
        ptr != token_array_data.data() + token_array_data.size();
        ptr += kTokenByteLength) {
     const uint32_t* u32_ptr = reinterpret_cast<const uint32_t*>(ptr);
-    if (u32_ptr[0] >= string_array.size() ||
-        u32_ptr[1] >= string_array.size() ||
-        u32_ptr[2] >= string_array.size() ||
-        u32_ptr[3] >= string_array.size()) {
+    if (LittleToHost(u32_ptr[0]) >= string_array.size() ||
+        LittleToHost(u32_ptr[1]) >= string_array.size() ||
+        LittleToHost(u32_ptr[2]) >= string_array.size() ||
+        LittleToHost(u32_ptr[3]) >= string_array.size()) {
       return false;
     }
   }
