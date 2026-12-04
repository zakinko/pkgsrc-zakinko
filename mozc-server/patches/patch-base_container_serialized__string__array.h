$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the offset array and the size with LittleToHost.

--- base/container/serialized_string_array.h.orig
+++ base/container/serialized_string_array.h
@@ -40,6 +40,7 @@
 #include "absl/log/check.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 
 namespace mozc {
 namespace serialized_string_array_internal {
@@ -49,11 +50,11 @@
 }
 
 inline uint32_t OffsetAt(const char* data, uint32_t index) {
-  return GetOffsetArray(data)[index * 2];
+  return LittleToHost(GetOffsetArray(data)[index * 2]);
 }
 
 inline uint32_t LengthAt(const char* data, uint32_t index) {
-  return GetOffsetArray(data)[index * 2 + 1];
+  return LittleToHost(GetOffsetArray(data)[index * 2 + 1]);
 }
 
 inline absl::string_view DataAt(const char* data, uint32_t index) {
@@ -158,9 +159,6 @@
 // array, in such a way that no deserialization is required at runtime, which is
 // different from protobuf's repeated string field.
 //
-// * Prerequisite
-// Little endian is assumed.
-//
 // * Serialized data creation
 // To create a binary image, use SerializedStringArray::SerializeToBuffer() or
 // build_tools/serialized_string_array_builder.py.
@@ -239,7 +237,8 @@
     // The first 4 bytes of data stores the number of elements in this array in
     // little endian order.
     if (data_.empty()) return 0;
-    return *std::launder(reinterpret_cast<const uint32_t*>(data_.data()));
+    return LittleToHost(
+        *std::launder(reinterpret_cast<const uint32_t*>(data_.data())));
   }
 
   value_type operator[](difference_type i) const {
