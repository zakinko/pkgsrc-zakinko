$NetBSD$

Big-endian support.  Write the l/r tables and the bit array as little-
endian words; BitArray::GetValue reads them byte by byte from the least
significant bit.  Drop the static_assert that refused big-endian hosts.

--- converter/gen_segmenter_bitarray.cc.orig
+++ converter/gen_segmenter_bitarray.cc
@@ -34,7 +34,6 @@
 
 #include "converter/gen_segmenter_bitarray.h"
 
-#include <bit>
 #include <cstddef>
 #include <cstdint>
 #include <ios>
@@ -46,6 +45,7 @@
 #include "absl/container/flat_hash_map.h"
 #include "absl/log/check.h"
 #include "absl/strings/string_view.h"
+#include "base/bits.h"
 #include "base/container/bitarray.h"
 #include "base/file_stream.h"
 #include "protocol/segmenter_data.pb.h"
@@ -101,10 +101,14 @@
 
   size_t compressed_size() const { return compressed_size_; }
 
+  // Writes the table as little-endian uint16_t.
   void Output(std::ostream* os) {
-    const char* data = reinterpret_cast<const char*>(compressed_table_.data());
-    const size_t bytelen = compressed_table_.size() * sizeof(uint16_t);
-    os->write(data, bytelen);
+    std::string data(compressed_table_.size() * sizeof(uint16_t), '\0');
+    auto it = data.begin();
+    for (const uint16_t value : compressed_table_) {
+      it = StoreUnaligned<uint16_t>(HostToLittle(value), it);
+    }
+    os->write(data.data(), data.size());
   }
 
  private:
@@ -197,8 +201,6 @@
   CHECK(barray.array());
   CHECK_GT(barray.size(), 0);
 
-  static_assert(std::endian::native == std::endian::little,
-                "Architecture must be little endian");
   {
     converter::SegmenterDataSizeInfo pb;
     pb.set_compressed_lsize(kCompressedLSize);
@@ -227,7 +229,15 @@
     OutputFileStream ofs(output_bitarray,
                          std::ios_base::out | std::ios_base::binary);
     CHECK(ofs);
-    ofs.write(barray.array(), barray.array_size());
+    // BitArray::GetValue() reads the bits byte by byte from the LSB, so the
+    // uint32_t words are written little-endian.
+    std::string data(barray.array_size(), '\0');
+    auto it = data.begin();
+    for (size_t i = 0; i < data.size(); i += sizeof(uint32_t)) {
+      it = StoreUnaligned<uint32_t>(
+          HostToLittle(LoadUnaligned<uint32_t>(barray.array() + i)), it);
+    }
+    ofs.write(data.data(), data.size());
     ofs.close();
   }
 }
