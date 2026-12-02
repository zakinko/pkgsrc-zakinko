$NetBSD$

Put the other Unix systems on the same branch as Linux.

Linux and macOS have their own branches; every other Unix -- the BSDs,
Solaris, HP-UX, Cygwin -- is told apart by __unix__ or __unix, which macOS
does not define.  Android also defines __unix__, but it already takes the
__linux__ branch wherever it is not excluded.

--- base/password_manager.cc.orig
+++ base/password_manager.cc
@@ -264,7 +264,8 @@
 // We use plain text file for password storage on Linux. If you port this module
 // to other Linux distro, you might want to implement a new password manager
 // which adopts some secure mechanism such like gnome-keyring.
-#if defined(__linux__) || defined(__wasm__)
+#if defined(__linux__) || defined(__wasm__) || defined(__unix__) || \
+    defined(__unix)
 typedef PlainPasswordManager DefaultPasswordManager;
 #endif  // __linux__ || __wasm__
 
