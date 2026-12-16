$NetBSD$

Do not define _XOPEN_SOURCE 500 on DragonFly either.  Like FreeBSD, its
libc declares strptime() by default, and SUSv2 hides the C99 wide
character functions, so <cwchar> fails (vfwscanf, wcstof).  MidnightBSD
needs nothing here: its compilers define __FreeBSD__ as well.

--- third_party/abseil-cpp/absl/time/internal/cctz/src/time_zone_format.cc.orig
+++ third_party/abseil-cpp/absl/time/internal/cctz/src/time_zone_format.cc
@@ -21,7 +21,8 @@
 #endif
 
 #if HAS_STRPTIME
-#if !defined(_XOPEN_SOURCE) && !defined(__FreeBSD__) && !defined(__OpenBSD__)
+#if !defined(_XOPEN_SOURCE) && !defined(__FreeBSD__) && !defined(__OpenBSD__) && \
+    !defined(__DragonFly__)
 #define _XOPEN_SOURCE 500  // Exposes definitions for SUSv2 (UNIX 98).
 #endif
 #endif
