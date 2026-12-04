$NetBSD$

Big-endian support.  Read the header words with LittleToHost; the bit
stream writes them little-endian.

--- storage/louds/bit_vector_based_array.cc.orig
+++ storage/louds/bit_vector_based_array.cc
@@ -48,9 +48,9 @@
 }  // namespace
 
 void BitVectorBasedArray::Open(const uint8_t *image) {
-  const int index_length = LoadUnalignedAdvance<uint32_t>(image);
-  const int base_length = LoadUnalignedAdvance<uint32_t>(image);
-  const int step_length = LoadUnalignedAdvance<uint32_t>(image);
+  const int index_length = LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
+  const int base_length = LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
+  const int step_length = LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
   // Check 0 padding.
   CHECK_EQ(LoadUnalignedAdvance<uint32_t>(image), 0);
 
