$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the l/r tables and the boundary data with LittleToHost.

--- converter/segmenter.cc.orig
+++ converter/segmenter.cc
@@ -35,6 +35,7 @@
 
 #include "absl/log/check.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/container/bitarray.h"
 #include "converter/node.h"
 
@@ -82,17 +83,17 @@
 }
 
 bool Segmenter::IsBoundary(uint16_t rid, uint16_t lid) const {
-  const uint32_t bitarray_index =
-      l_table_[rid] + l_num_elements_ * r_table_[lid];
+  const uint32_t bitarray_index = LittleToHost(l_table_[rid]) +
+                                  l_num_elements_ * LittleToHost(r_table_[lid]);
   return BitArray::GetValue(bitarray_data_.data(), bitarray_index);
 }
 
 int32_t Segmenter::GetPrefixPenalty(uint16_t lid) const {
-  return boundary_data_[2 * lid];
+  return LittleToHost(boundary_data_[2 * lid]);
 }
 
 int32_t Segmenter::GetSuffixPenalty(uint16_t rid) const {
-  return boundary_data_[2 * rid + 1];
+  return LittleToHost(boundary_data_[2 * rid + 1]);
 }
 
 }  // namespace mozc
