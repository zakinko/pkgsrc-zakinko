$NetBSD$

Use fts where there is one and nftw() elsewhere.

fts is not POSIX.  Linux, the BSDs, Cygwin and macOS have it; Solaris and
HP-UX do not.  <fts.h> used to be included on every system but Windows,
which stops the build before nftw() is ever considered.

--- base/file/recursive.cc.orig
+++ base/file/recursive.cc
@@ -45,7 +45,6 @@
 #include "base/win32/hresult.h"
 #include "base/win32/wide_char.h"
 #else  // _WIN32
-#include <fts.h>
 #include <sys/stat.h>
 #include <sys/types.h>
 
@@ -59,9 +58,16 @@
 #include <TargetConditionals.h>  // for TARGET_OS_OSX
 #endif                           // __APPLE__
 
-#if defined(__ANDROID__) || (defined(TARGET_OS_IPHONE) && TARGET_OS_IPHONE)
+// fts is not POSIX.  Linux, the BSDs, Cygwin and macOS have it; Solaris and
+// HP-UX do not, and use nftw() like Android and iOS.
+#if ((defined(__linux__) || defined(__unix__) || defined(__unix)) && \
+     !defined(__ANDROID__) && !defined(__sun) && !defined(__hpux)) ||   \
+    (defined(TARGET_OS_OSX) && TARGET_OS_OSX)
+#define MOZC_USE_FTS 1
+#include <fts.h>
+#elif !defined(_WIN32)
 #include <ftw.h>
-#endif  // __ANDROID__ || TARGET_OS_IPHONE
+#endif
 
 namespace mozc::file {
 
@@ -103,8 +109,7 @@
 }
 }  // namespace
 
-#if (defined(__linux__) && !defined(__ANDROID__)) || \
-    (defined(TARGET_OS_OSX) && TARGET_OS_OSX)
+#ifdef MOZC_USE_FTS
 
 absl::Status DeleteRecursively(const absl::string_view path) {
   // fts is not POSIX, but it's available on both Linux and MacOS.
@@ -155,7 +160,7 @@
   return absl::OkStatus();
 }
 
-#else  // (__linux__ && !__ANDROID__) || TARGET_OS_OSX
+#else  // MOZC_USE_FTS
 
 namespace {
 int FtwDelete(const char* path, const struct stat* sb, int typeflag,
@@ -193,7 +198,7 @@
   return absl::OkStatus();
 }
 
-#endif  // !(__linux__ && !__ANDROID__) || TARGET_OS_OSX)
+#endif  // !MOZC_USE_FTS
 #endif  // !_WIN32
 
 }  // namespace mozc::file
