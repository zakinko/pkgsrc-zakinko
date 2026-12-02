$NetBSD$

Find the server's executable on the other Unix systems.

FreeBSD and DragonFly do not mount procfs by default, and NetBSD ships it
noauto, so those ask sysctl KERN_PROC_PATHNAME.  NetBSD's MIB is not laid
out as FreeBSD's: the pid is third and KERN_PROC_PATHNAME fourth.  Cygwin
has /proc/<pid>/exe like Linux, and Solaris has /proc/<pid>/path/a.out.
Where there is no way at all, the path is not checked; the peer's uid
already was.

--- ipc/ipc_path_manager.cc.orig
+++ ipc/ipc_path_manager.cc
@@ -67,6 +67,12 @@
 #include "base/mac/mac_util.h"
 #endif  // __APPLE__
 
+#if defined(__FreeBSD__) || defined(__DragonFly__) || defined(__NetBSD__)
+#include <sys/sysctl.h>
+
+#include <climits>
+#endif  // __FreeBSD__ || __DragonFly__ || __NetBSD__
+
 #ifdef _WIN32
 // clang-format off
 #include <windows.h>
@@ -389,9 +395,51 @@
   server_pid_ = pid;
 #endif  // __APPLE__
 
-#ifdef __linux__
+#if defined(__FreeBSD__) || defined(__DragonFly__)
+  // FreeBSD and DragonFly do not mount procfs by default, so ask the kernel
+  // instead.
+  {
+    int name[] = {CTL_KERN, KERN_PROC, KERN_PROC_PATHNAME,
+                  static_cast<int>(pid)};
+    char path[PATH_MAX];
+    size_t path_len = sizeof(path);
+    if (sysctl(name, std::size(name), path, &path_len, nullptr, 0) < 0) {
+      LOG(ERROR) << "sysctl KERN_PROC_PATHNAME failed";
+      return false;
+    }
+    // path_len counts the terminating NUL.
+    server_path_.assign(path, path_len > 0 ? path_len - 1 : 0);
+    server_pid_ = pid;
+  }
+#endif  // __FreeBSD__ || __DragonFly__
+
+#ifdef __NetBSD__
+  // NetBSD ships procfs as noauto, so /proc/<pid>/exe is absent on a stock
+  // install and this has to go through the kernel too.  The MIB is not the
+  // one FreeBSD uses: pid comes third and KERN_PROC_PATHNAME last.
+  {
+    int name[] = {CTL_KERN, KERN_PROC_ARGS, static_cast<int>(pid),
+                  KERN_PROC_PATHNAME};
+    char path[PATH_MAX];
+    size_t path_len = sizeof(path);
+    if (sysctl(name, std::size(name), path, &path_len, nullptr, 0) < 0) {
+      LOG(ERROR) << "sysctl KERN_PROC_PATHNAME failed";
+      return false;
+    }
+    // path_len counts the terminating NUL.
+    server_path_.assign(path, path_len > 0 ? path_len - 1 : 0);
+    server_pid_ = pid;
+  }
+#endif  // __NetBSD__
+
+#if defined(__linux__) || defined(__CYGWIN__) || defined(__sun)
+#ifdef __sun
+  // Solaris and illumos keep the link as /proc/<pid>/path/a.out.
+  std::string proc = absl::StrFormat("/proc/%u/path/a.out", pid);
+#else   // __sun
   // load from /proc/<pid>/exe
   std::string proc = absl::StrFormat("/proc/%u/exe", pid);
+#endif  // !__sun
   absl::StatusOr<std::string> filename = FileUtil::ReadSymlink(proc);
   if (!filename.ok()) {
     LOG(ERROR) << "readlink failed: " << filename.status();
@@ -400,8 +448,17 @@
 
   server_path_ = filename.value();
   server_pid_ = pid;
-#endif  // __linux__
+#endif  // __linux__ || __CYGWIN__ || __sun
 
+#if !defined(_WIN32) && !defined(__APPLE__) && !defined(__linux__) &&     \
+    !defined(__CYGWIN__) && !defined(__sun) && !defined(__FreeBSD__) && \
+    !defined(__DragonFly__) && !defined(__NetBSD__)
+  // There is no way to look up another process's executable here, so the
+  // path cannot be checked.  The peer's uid was checked in IsPeerValid().
+  server_path_ = std::string(server_path);
+  server_pid_ = pid;
+#endif
+
   MOZC_VLOG(1) << "server path: " << server_path << " " << server_path_;
 
   // `server_path` must not be a symbolic link.
