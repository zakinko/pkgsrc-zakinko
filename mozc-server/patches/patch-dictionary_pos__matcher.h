$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the rule table with LittleToHost.

--- dictionary/pos_matcher.h.orig
+++ dictionary/pos_matcher.h
@@ -33,6 +33,7 @@
 #include <cstdint>
 
 #include "absl/types/span.h"
+#include "base/bits.h"
 
 namespace mozc::dictionary {
 
@@ -111,9 +112,10 @@
 constexpr bool PosMatcher::IsRuleInTable(const int index,
                                          const uint16_t id) const {
   // kLidTableSize is defined in pos_matcher_impl.inc.
-  const uint16_t offset = data_[kLidTableSize + index];
+  const uint16_t offset = LittleToHost(data_[kLidTableSize + index]);
+  // 0xFFFF reads the same in either byte order.
   for (const uint16_t* ptr = data_.data() + offset; *ptr != 0xFFFFu; ptr += 2) {
-    if (id >= *ptr && id <= *(ptr + 1)) {
+    if (id >= LittleToHost(*ptr) && id <= LittleToHost(*(ptr + 1))) {
       return true;
     }
   }
