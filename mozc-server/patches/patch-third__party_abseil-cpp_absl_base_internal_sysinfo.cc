$NetBSD$

Use lwp_gettid() on DragonFly, as FreeBSD, OpenBSD and NetBSD use their own
calls.  The fallback casts pthread_self(), a pointer on DragonFly, to
pid_t, which does not compile.

--- third_party/abseil-cpp/absl/base/internal/sysinfo.cc.orig
+++ third_party/abseil-cpp/absl/base/internal/sysinfo.cc
@@ -455,6 +455,10 @@
 #elif defined(__NetBSD__)
 
 pid_t GetTID() { return static_cast<pid_t>(_lwp_self()); }
+
+#elif defined(__DragonFly__)
+
+pid_t GetTID() { return static_cast<pid_t>(lwp_gettid()); }
 
 #elif defined(__Fuchsia__)
 
