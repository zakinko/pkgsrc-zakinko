$NetBSD$

Put the other Unix systems on the same branch as Linux.  xdg-open lives
under pkgsrc.

Linux and macOS have their own branches; every other Unix -- the BSDs,
Solaris, HP-UX, Cygwin -- is told apart by __unix__ or __unix, which macOS
does not define.  Android also defines __unix__, but it already takes the
__linux__ branch wherever it is not excluded.

--- base/process.cc.orig
+++ base/process.cc
@@ -100,12 +100,12 @@
       L"open", win32::Utf8ToWide(url).c_str(), nullptr);
 #endif  // _WIN32
 
-#ifdef __linux__
+#if defined(__linux__) || defined(__unix__) || defined(__unix)
 
 #ifndef MOZC_BROWSER_COMMAND
   // xdg-open which uses kfmclient or gnome-open internally works both on KDE
   // and GNOME environments.
-#define MOZC_BROWSER_COMMAND "/usr/bin/xdg-open"
+#define MOZC_BROWSER_COMMAND "@PREFIX@/bin/xdg-open"
 #endif  // MOZC_BROWSER_COMMAND
 
   return SpawnProcess(MOZC_BROWSER_COMMAND, url);
@@ -189,7 +189,7 @@
   }
 #endif  // __APPLE__
 
-#ifdef __linux__
+#if defined(__linux__) || defined(__unix__) || defined(__unix)
   // Do not call posix_spawn() for obviously bad path.
   if (!S_ISREG(statbuf.st_mode)) {
     LOG(ERROR) << "Not a regular file: " << path;
@@ -389,7 +389,8 @@
   }
 #endif  // _WIN32
 
-#if defined(__linux__) && !defined(__ANDROID__)
+#if (defined(__linux__) || defined(__unix__) || defined(__unix)) && \
+    !defined(__ANDROID__)
   constexpr char kMozcTool[] = "mozc_tool";
   const std::string arg =
       absl::StrCat("--mode=error_message_dialog --error_type=", error_type);
