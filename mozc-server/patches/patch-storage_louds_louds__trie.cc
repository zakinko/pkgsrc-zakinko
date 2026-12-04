$NetBSD$

Big-endian support.  Read the header words with LittleToHost; the bit
stream writes them little-endian.

--- storage/louds/louds_trie.cc.orig
+++ storage/louds/louds_trie.cc
@@ -69,10 +69,12 @@
   //   [3]
   // In this case, [0] and [1] are not terminal (as the original words contains
   // neither "" nor "a"), and [2] and [3] are terminal.
-  const int louds_size = LoadUnalignedAdvance<uint32_t>(image);
-  const int terminal_size = LoadUnalignedAdvance<uint32_t>(image);
-  const int num_character_bits = LoadUnalignedAdvance<uint32_t>(image);
-  const int edge_character_size = LoadUnalignedAdvance<uint32_t>(image);
+  const int louds_size = LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
+  const int terminal_size = LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
+  const int num_character_bits =
+      LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
+  const int edge_character_size =
+      LittleToHost(LoadUnalignedAdvance<uint32_t>(image));
   CHECK_EQ(num_character_bits, 8);
   CHECK_GT(edge_character_size, 0);
 
