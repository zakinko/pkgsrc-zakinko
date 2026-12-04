$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the offset array with LittleToHost and write it with
HostToLittle, and drop the static_assert that refused big-endian hosts.

--- base/container/serialized_string_array.cc.orig
+++ base/container/serialized_string_array.cc
@@ -29,7 +29,6 @@
 
 #include "base/container/serialized_string_array.h"
 
-#include <bit>
 #include <cstdint>
 #include <cstring>
 #include <memory>
@@ -40,13 +39,11 @@
 #include "absl/log/log.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/file_util.h"
 
 namespace mozc {
 
-static_assert(std::endian::native == std::endian::little,
-              "Little endian is assumed");
-
 bool SerializedStringArray::Init(
     absl::string_view data_aligned_at_4byte_boundary) {
   if (VerifyData(data_aligned_at_4byte_boundary)) {
@@ -69,7 +66,7 @@
     return false;
   }
   const uint32_t* u32_array = reinterpret_cast<const uint32_t*>(data.data());
-  const size_type size = u32_array[0];
+  const size_type size = LittleToHost(u32_array[0]);
 
   const size_type min_required_data_size = 4 + (4 + 4) * size;
   if (data.size() < min_required_data_size) {
@@ -80,8 +77,8 @@
 
   difference_type prev_str_end = min_required_data_size;
   for (difference_type i = 0; i < size; ++i) {
-    const difference_type offset = u32_array[2 * i + 1];
-    const difference_type len = u32_array[2 * i + 2];
+    const difference_type offset = LittleToHost(u32_array[2 * i + 1]);
+    const difference_type len = LittleToHost(u32_array[2 * i + 2]);
     if (offset < prev_str_end) {
       LOG(ERROR) << "Invalid offset for string " << i << ": len = " << len
                  << ", offset = " << offset;
@@ -125,11 +122,11 @@
   // image.  Allocate a necessary buffer as uint32_t array.
   *buffer = std::make_unique<uint32_t[]>((current_offset + 3) / 4);
 
-  (*buffer)[0] = static_cast<uint32_t>(strs.size());
+  (*buffer)[0] = HostToLittle(static_cast<uint32_t>(strs.size()));
   for (SerializedStringArray::difference_type i = 0; i < strs.size(); ++i) {
     // Fill offset and length.
-    (*buffer)[2 * i + 1] = offsets[i];
-    (*buffer)[2 * i + 2] = static_cast<uint32_t>(strs[i].size());
+    (*buffer)[2 * i + 1] = HostToLittle(offsets[i]);
+    (*buffer)[2 * i + 2] = HostToLittle(static_cast<uint32_t>(strs[i].size()));
 
     // Copy string buffer at the calculated offset.  Guarantee that the buffer
     // is null-terminated.
