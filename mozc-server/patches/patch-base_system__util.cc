$NetBSD$

Put the other Unix systems on the same branch as Linux, and point the
locations at pkgsrc.  The OS name comes from uname(3) there rather than
from a list of names.

3.34 lets MOZC_SERVER_DIR be passed in at build time, but handing a string
macro through GYP means dealing with the quoting.  Rewriting the default is
shorter.

--- base/system_util.cc.orig
+++ base/system_util.cc
@@ -75,6 +75,7 @@
 #else  // _WIN32
 #include <pwd.h>
 #include <sys/mman.h>
+#include <sys/utsname.h>
 #include <unistd.h>
 
 #include "absl/container/fixed_array.h"
@@ -86,13 +87,13 @@
 #if defined(MOZC_SERVER_DIR)
 constexpr absl::string_view kMozcServerDir = MOZC_SERVER_DIR;
 #else  // MOZC_SERVER_DIR
-constexpr absl::string_view kMozcServerDir = "/usr/lib/mozc";
+constexpr absl::string_view kMozcServerDir = "@PREFIX@/libexec";
 #endif  // MOZC_SERVER_DIR
 
 #if defined(MOZC_DOCUMENT_DIR)
 constexpr absl::string_view kMozcDocumentDir = MOZC_DOCUMENT_DIR;
 #else  // MOZC_DOCUMENT_DIR
-constexpr absl::string_view kMozcDocumentDir = "/usr/lib/mozc/documents";
+constexpr absl::string_view kMozcDocumentDir = "@PREFIX@/libexec/documents";
 #endif  // MOZC_DOCUMENT_DIR
 
 class ProgramInvocationNameHolder final {
@@ -215,7 +216,7 @@
     return FileUtil::JoinPath(dir, "Mozc");
 #endif  //  GOOGLE_JAPANESE_INPUT_BUILD
 
-#elif defined(__linux__)
+#elif defined(__linux__) || defined(__unix__) || defined(__unix)
     // 1. If "$HOME/.mozc" already exists,
     //    use "$HOME/.mozc" for backward compatibility.
     // 2. If $XDG_CONFIG_HOME is defined
@@ -313,7 +314,7 @@
 #endif  // _WIN32
 
 std::string SystemUtil::GetServerDirectory() {
-  if constexpr (port::IsLinuxBase() || port::IsWasm()) {
+  if constexpr (port::IsLinuxBase() || port::IsWasm() || port::IsUnix()) {
     return std::string(kMozcServerDir);
   }
 
@@ -369,7 +370,7 @@
 }
 
 std::string SystemUtil::GetDocumentDirectory() {
-  if constexpr (port::IsLinuxBase()) {
+  if constexpr (port::IsLinuxBase() || port::IsUnix()) {
     return std::string(kMozcDocumentDir);
   } else if constexpr (port::IsAppleBase()) {
     return GetServerDirectory();
@@ -562,7 +563,8 @@
 #endif  // _WIN32
 
 std::string SystemUtil::GetDesktopNameAsString() {
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
   return Environ::GetEnv("DISPLAY");
 #endif  // __linux__ || __wasm__
 
@@ -623,6 +625,12 @@
                           AndroidUtil::kSystemPropertyOsVersion, "Unknown"));
 #elif defined(__linux__)
   return "Linux";
+#elif defined(__unix__) || defined(__unix)
+  struct utsname name;
+  if (uname(&name) < 0) {
+    return "Unknown";
+  }
+  return name.sysname;
 #else   // !_WIN32 && !__APPLE__ && !__linux__
   return "Unknown";
 #endif  // _WIN32, __APPLE__, __linux__
@@ -660,7 +668,8 @@
   return total_memory;
 #endif  // __APPLE__
 
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
 #if defined(_SC_PAGESIZE) && defined(_SC_PHYS_PAGES)
   const int32_t page_size = sysconf(_SC_PAGESIZE);
   const int32_t number_of_phyisical_pages = sysconf(_SC_PHYS_PAGES);
