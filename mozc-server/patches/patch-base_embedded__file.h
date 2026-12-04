$NetBSD$

Big-endian support.  Define MOZC_EMBEDDED_LE64, which swaps the values
embed_file.py writes back into byte order on a big-endian target.

--- base/embedded_file.h.orig
+++ base/embedded_file.h
@@ -57,6 +57,15 @@
 
 #include "absl/strings/string_view.h"
 
+// embed_file.py writes each 8 bytes of the file as the value they have when
+// read little-endian.  On a big-endian target the value has to be swapped
+// back, so that the array holds the bytes of the file in order.
+#if defined(__BYTE_ORDER__) && __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
+#define MOZC_EMBEDDED_LE64(x) __builtin_bswap64(x)
+#else  // __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
+#define MOZC_EMBEDDED_LE64(x) (x)
+#endif  // __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
+
 namespace mozc {
 
 // Stores a byte data of file and its file size.  To create this structure, use
