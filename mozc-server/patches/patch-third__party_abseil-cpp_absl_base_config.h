$NetBSD$

Decide ABSL_HAVE_MMAP by whether <sys/mman.h> exists, as upstream abseil
does now, instead of a list of systems.  DragonFly is not on the list, so
LowLevelAlloc was left out and the mutex code failed to link.

--- third_party/abseil-cpp/absl/base/config.h.orig
+++ third_party/abseil-cpp/absl/base/config.h
@@ -374,13 +374,12 @@
 // POSIX.1-2001.
 #ifdef ABSL_HAVE_MMAP
 #error ABSL_HAVE_MMAP cannot be directly set
-#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__) || \
-    defined(_AIX) || defined(__ros__) || defined(__asmjs__) ||            \
-    defined(__EMSCRIPTEN__) || defined(__Fuchsia__) || defined(__sun) ||  \
-    defined(__myriad2__) || defined(__HAIKU__) || defined(__OpenBSD__) || \
-    defined(__NetBSD__) || defined(__QNX__) || defined(__VXWORKS__) ||    \
-    defined(__hexagon__) || defined(__XTENSA__) ||                        \
-    defined(_WASI_EMULATED_MMAN)
+#elif defined(__wasi__)
+// Avoid mmap on WASI unless _WASI_EMULATED_MMAN is defined.
+#if defined(_WASI_EMULATED_MMAN)
+#define ABSL_HAVE_MMAP 1
+#endif
+#elif __has_include(<sys/mman.h>)
 #define ABSL_HAVE_MMAP 1
 #endif
 
