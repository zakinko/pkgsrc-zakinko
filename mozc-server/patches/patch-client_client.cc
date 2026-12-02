$NetBSD$

Put the other Unix systems on the same branch as Linux.

Linux and macOS have their own branches; every other Unix -- the BSDs,
Solaris, HP-UX, Cygwin -- is told apart by __unix__ or __unix, which macOS
does not define.  Android also defines __unix__, but it already takes the
__linux__ branch wherever it is not excluded.

--- client/client.cc.orig
+++ client/client.cc
@@ -884,7 +884,8 @@
     return false;
   }
 
-#if defined(_WIN32) || defined(__linux__)
+#if defined(_WIN32) || defined(__linux__) || defined(__unix__) || \
+    defined(__unix)
   std::string arg = absl::StrCat("--mode=", mode);
   if (!extra_arg.empty()) {
     absl::StrAppend(&arg, " ", extra_arg);
