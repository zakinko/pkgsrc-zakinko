$NetBSD$

Put the other Unix systems on the same branch as Linux.

Linux and macOS have their own branches; every other Unix -- the BSDs,
Solaris, HP-UX, Cygwin -- is told apart by __unix__ or __unix, which macOS
does not define.  Android also defines __unix__, but it already takes the
__linux__ branch wherever it is not excluded.

--- base/cpu_stats.cc.orig
+++ base/cpu_stats.cc
@@ -116,7 +116,8 @@
 
 #endif  // __APPLE__
 
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
   // NOT IMPLEMENTED
   // TODO(taku): implement Linux version
   // can take the info from /proc/stats
@@ -169,7 +170,8 @@
                              TimeValueTToInt64(task_times_info.system_time);
 #endif  // __APPLE__
 
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
   // not implemented
   const uint64_t total_times = 0;
   const uint64_t cpu_times = 0;
@@ -200,7 +202,8 @@
   return static_cast<size_t>(basic_info.avail_cpus);
 #endif  // __APPLE__
 
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
   // Not implemented
   return 1;
 #endif  // __linux__ || __wasm__
