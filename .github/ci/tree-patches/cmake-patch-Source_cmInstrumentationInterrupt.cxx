$NetBSD$

Define _XOPEN_SOURCE on DragonFly as on FreeBSD and NetBSD.  DragonFly
declares SA_RESETHAND only when __XSI_VISIBLE, and with _POSIX_C_SOURCE
alone the build stops with SA_RESETHAND not declared.

--- Source/cmInstrumentationInterrupt.cxx.orig
+++ Source/cmInstrumentationInterrupt.cxx
@@ -7,8 +7,9 @@
 // NOLINTNEXTLINE(bugprone-reserved-identifier)
 #  define _POSIX_C_SOURCE 200809L
 #endif
-#if defined(__FreeBSD__) || defined(__NetBSD__) || defined(__QNX__)
-// For isascii
+#if defined(__FreeBSD__) || defined(__NetBSD__) || defined(__QNX__) ||     \
+  defined(__DragonFly__)
+// For isascii, and SA_RESETHAND on DragonFly, where it is XSI only
 // NOLINTNEXTLINE(bugprone-reserved-identifier)
 #  define _XOPEN_SOURCE 700
 #endif
