$NetBSD$

Big-endian support.  Load the bit-vector words with LittleToHost before
the bit arithmetic that assumes little-endian words.

--- storage/louds/simple_succinct_bit_vector_index.cc.orig
+++ storage/louds/simple_succinct_bit_vector_index.cc
@@ -214,7 +214,8 @@
   if (n % 32 > 0) {
     const int offset = 4 * (n / 32);
     const int shift = 32 - n % 32;
-    result += std::popcount(LoadUnaligned<uint32_t>(data_ + offset) << shift);
+    result += std::popcount(
+        LittleToHost(LoadUnaligned<uint32_t>(data_ + offset)) << shift);
   }
 
   return result;
@@ -256,7 +257,7 @@
 
   // Select the n-th 0-bit in the word: clear the lowest (n - 1) 1-bits of the
   // inverted word, then the target position is the number of trailing zeros.
-  uint32_t word = ~LoadUnaligned<uint32_t>(ptr);
+  uint32_t word = ~LittleToHost(LoadUnaligned<uint32_t>(ptr));
   for (; n > 1; --n) {
     word &= word - 1;
   }
@@ -294,7 +295,7 @@
 
   // Select the n-th 1-bit in the word: clear the lowest (n - 1) 1-bits, then
   // the target position is the number of trailing zeros.
-  uint32_t word = LoadUnaligned<uint32_t>(ptr);
+  uint32_t word = LittleToHost(LoadUnaligned<uint32_t>(ptr));
   for (; n > 1; --n) {
     word &= word - 1;
   }
