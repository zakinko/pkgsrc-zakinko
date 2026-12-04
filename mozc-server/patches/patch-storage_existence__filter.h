$NetBSD$

Big-endian support.  Keep the bitmap words little-endian in memory, so
they serialize as they are, and drop the static_assert.

--- storage/existence_filter.h.orig
+++ storage/existence_filter.h
@@ -30,7 +30,6 @@
 #ifndef MOZC_STORAGE_EXISTENCE_FILTER_H_
 #define MOZC_STORAGE_EXISTENCE_FILTER_H_
 
-#include <bit>
 #include <cstddef>
 #include <cstdint>
 #include <ostream>
@@ -44,6 +43,7 @@
 #include "absl/strings/str_join.h"
 #include "absl/strings/string_view.h"
 #include "absl/types/span.h"
+#include "base/bits.h"
 #include "base/hash.h"
 
 namespace mozc {
@@ -57,7 +57,7 @@
 inline constexpr int kBlockWords = kBlockBits >> 5;
 
 // BlockBitmap is an immutable view, directly referencing data given to the
-// constructors.
+// constructors. The words are little-endian.
 class BlockBitmap {
  public:
   BlockBitmap() = default;
@@ -71,7 +71,7 @@
     const uint32_t bindex = index >> kBlockShift;
     const uint32_t windex = (index & kBlockMask) >> 5;
     const uint32_t bitpos = index & 31;
-    return (blocks_[bindex][windex] >> bitpos) & 1;
+    return (LittleToHost(blocks_[bindex][windex]) >> bitpos) & 1;
   }
 
  protected:
@@ -90,7 +90,8 @@
     const uint32_t bindex = index >> kBlockShift;
     const uint32_t windex = (index & kBlockMask) >> 5;
     const uint32_t bitpos = index & 31;
-    blocks_[bindex][windex] |= (static_cast<uint32_t>(1) << bitpos);
+    // Kept little-endian, as Build() hands the words to BlockBitmap as is.
+    blocks_[bindex][windex] |= HostToLittle(static_cast<uint32_t>(1) << bitpos);
   }
 
   // Serializes the bitmap to the area indicated by `it`.
@@ -138,8 +139,6 @@
   // The old code defines `num_hashes` as 32 bits int. To store the fp_type,
   // splits the `num_hashes` into two 16 bits int.
   uint16_t fp_type = kDefaultFpType;
-
-  static_assert(std::endian::native == std::endian::little);
 };
 
 static_assert(sizeof(ExistenceFilterParams) == sizeof(uint32_t) * 3);
