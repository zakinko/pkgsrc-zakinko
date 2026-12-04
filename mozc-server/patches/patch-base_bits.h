$NetBSD$

Make HostToLittle and LittleToHost constexpr where the compiler allows,
so that the generated constexpr POS matcher accessors can call them.

--- base/bits.h.orig
+++ base/bits.h
@@ -185,7 +185,7 @@
 // HostToLittle changes the host byte order value to the little endian order.
 template <typename T>
   requires(std::integral<T>)
-inline T HostToLittle(const T n) {
+inline MOZC_BITS_BYTESWAP_CONSTEXPR T HostToLittle(const T n) {
   if constexpr (std::endian::native == std::endian::little) {
     return n;
   } else {
@@ -196,7 +196,7 @@
 // LittleToHost changes the little endian byte order to the host byte order.
 template <typename T>
   requires(std::integral<T>)
-inline T LittleToHost(const T n) {
+inline MOZC_BITS_BYTESWAP_CONSTEXPR T LittleToHost(const T n) {
   return HostToLittle(n);
 }
 
