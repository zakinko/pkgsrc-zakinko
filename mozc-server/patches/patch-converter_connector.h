$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); load the bit-vector word with LittleToHost before testing a bit.

--- converter/connector.h.orig
+++ converter/connector.h
@@ -116,7 +116,9 @@
     // Returns the number of 1-bits in [0, n) if bit n is set.
     std::optional<int> Rank1IfSet(uint32_t n) const {
       const size_t word_index = n / kWordBits;
-      const Word word = LoadUnaligned<Word>(&data_[sizeof(Word) * word_index]);
+      // The bits are stored in little-endian words.
+      const Word word = LittleToHost(
+          LoadUnaligned<Word>(&data_[sizeof(Word) * word_index]));
       const Word bit = Word{1} << (n % kWordBits);
       if ((word & bit) == 0) {
         return std::nullopt;
