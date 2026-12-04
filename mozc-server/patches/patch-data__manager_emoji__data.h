$NetBSD$

Big-endian support.  Note that the fields are stored little-endian.

--- data_manager/emoji_data.h.orig
+++ data_manager/emoji_data.h
@@ -90,6 +90,7 @@
 // be search by binary search.
 //
 // The following iterator class can be used to iterate over token array.
+// The fields are stored little-endian; read them through LittleToHost().
 struct EmojiData {
   uint32_t key_index = 0;
   uint32_t emoji_index = 0;
