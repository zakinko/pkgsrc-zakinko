$NetBSD$

Big-endian support.  Read the frequent POS table with LittleToHost.

--- dictionary/system/token_decode_iterator.h.orig
+++ dictionary/system/token_decode_iterator.h
@@ -38,6 +38,7 @@
 #include "absl/strings/str_cat.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/japanese_util.h"
 #include "dictionary/dictionary_token.h"
 #include "dictionary/system/codec.h"
@@ -183,7 +184,8 @@
   }
 
   if (token_info_.pos_type == TokenInfo::FREQUENT_POS) {
-    const uint32_t pos = frequent_pos_[token_info_.id_in_frequent_pos_map];
+    const uint32_t pos =
+        LittleToHost(frequent_pos_[token_info_.id_in_frequent_pos_map]);
     token_.lid = pos >> 16;
     token_.rid = pos & 0xffff;
   }
