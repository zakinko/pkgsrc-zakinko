$NetBSD$

Give the Unix systems other than Linux and macOS a platform of their own,
kUnix, rather than listing them one by one.  The BSDs, Solaris, HP-UX and
Cygwin all land there; Cygwin defines __unix__ and not _WIN32.

--- base/port.h.orig
+++ base/port.h
@@ -47,6 +47,7 @@
   kIos,       // iOS Devices or Simulator
   kWasm,      // WebAssembly
   kChromeos,  // ChromeOS
+  kUnix,      // Other Unix: the BSDs, Solaris, HP-UX, Cygwin
 };
 
 // kTargetPlatform is the current build target platform.
@@ -70,7 +71,10 @@
 #endif                   // !TARGET_OS_IPHONE
 #elif defined(__wasm__)  // __APPLE__
 inline constexpr PlatformType kTargetPlatform = PlatformType::kWasm;
-#else                    // __wasm__
+#elif defined(__unix__) || defined(__unix)  // __wasm__
+// Cygwin defines __unix__ and not _WIN32, so it lands here too.
+inline constexpr PlatformType kTargetPlatform = PlatformType::kUnix;
+#else                                        // __unix__ || __unix
 #error "Unsupported target platform."
 #endif  // !__wasm__
 
@@ -129,6 +133,12 @@
   return internal::kTargetPlatform == internal::PlatformType::kLinux;
 }
 
+// The build target is a Unix other than Linux and macOS: the BSDs, Solaris,
+// HP-UX and Cygwin.
+constexpr bool IsUnix() {
+  return internal::kTargetPlatform == internal::PlatformType::kUnix;
+}
+
 // The build target is Android.
 constexpr bool IsAndroid() {
   return internal::kTargetPlatform == internal::PlatformType::kAndroid;
