$NetBSD$

Put the other Unix systems on the same branch as Linux.

Linux and macOS have their own branches; every other Unix -- the BSDs,
Solaris, HP-UX, Cygwin -- is told apart by __unix__ or __unix, which macOS
does not define.  Android also defines __unix__, but it already takes the
__linux__ branch wherever it is not excluded.

--- session/session.cc.orig
+++ session/session.cc
@@ -238,7 +238,7 @@
   // Tests for session layer (session_handler_scenario_test, etc) can be
   // unstable.
 #if (defined(TARGET_OS_IPHONE) && TARGET_OS_IPHONE) || defined(__linux__) || \
-    defined(__wasm__)
+    defined(__wasm__) || defined(__unix__) || defined(__unix)
   context->mutable_converter()->set_use_cascading_window(false);
 #endif  // TARGET_OS_IPHONE || __linux__ || __wasm__
 
@@ -1010,7 +1010,7 @@
   }
 
 #if (defined(TARGET_OS_IPHONE) && TARGET_OS_IPHONE) || defined(__linux__) || \
-    defined(__wasm__)
+    defined(__wasm__) || defined(__unix__) || defined(__unix)
   context_->mutable_converter()->set_use_cascading_window(false);
 #else   // TARGET_OS_IPHONE || __linux__ || __wasm__
   if (config.has_use_cascading_window()) {
