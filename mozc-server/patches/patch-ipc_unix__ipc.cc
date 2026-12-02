$NetBSD$

Check the peer of a unix domain socket on the other Unix systems.

SO_PEERCRED is Linux's.  NetBSD has LOCAL_PEEREID, FreeBSD LOCAL_PEERCRED,
OpenBSD SO_PEERCRED with a struct of another name, and Solaris
getpeerucred().  Elsewhere getpeereid() gives the uid; the pid stays 0,
which IPCPathManager::IsValidServer() takes as "do not check the path".

The length of the sockaddr_un is counted with offsetof at the same time:
sizeof(sun_family) is not the offset of sun_path.  The BSDs' sun_family is
one byte with sun_len in front of it, so the old arithmetic binds a path
one character short.

--- ipc/unix_ipc.cc.orig
+++ ipc/unix_ipc.cc
@@ -27,8 +27,9 @@
 // (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 // OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 
-// __linux__ only. Note that __ANDROID__/__wasm__ don't reach here.
-#if defined(__linux__)
+// Linux and the other Unix systems. Note that __ANDROID__/__wasm__ don't
+// reach here, and macOS uses mach_ipc.cc.
+#if defined(__linux__) || defined(__unix__) || defined(__unix)
 
 #include <fcntl.h>
 #include <sys/select.h>
@@ -38,6 +39,13 @@
 #include <sys/un.h>
 #include <unistd.h>
 
+#ifdef __FreeBSD__
+#include <sys/ucred.h>
+#endif  // __FreeBSD__
+#ifdef __sun
+#include <ucred.h>
+#endif  // __sun
+
 #include <cerrno>
 #include <cstddef>
 #include <cstdint>
@@ -121,21 +129,77 @@
 bool IsPeerValid(int socket, pid_t *pid) {
   *pid = 0;
 
-  struct ucred peer_cred;
-  int peer_cred_len = sizeof(peer_cred);
+  // How to learn who is on the other end of a unix domain socket differs on
+  // every system.  Where the pid cannot be had it stays 0, which
+  // IPCPathManager::IsValidServer() takes as "do not check the server path";
+  // the uid is checked everywhere.
+#if defined(__NetBSD__)
+  // NetBSD has no SO_PEERCRED.  The equivalent is LOCAL_PEEREID on the
+  // unix domain protocol level, which fills in struct unpcbid.
+  struct unpcbid peer_cred;
+  socklen_t peer_cred_len = sizeof(peer_cred);
+  if (getsockopt(socket, 0, LOCAL_PEEREID, &peer_cred, &peer_cred_len) < 0) {
+    LOG(ERROR) << "cannot get peer credential. Not a Unix socket?";
+    return false;
+  }
+  const uid_t peer_uid = peer_cred.unp_euid;
+  const pid_t peer_pid = peer_cred.unp_pid;
+#elif defined(__FreeBSD__)
+  // FreeBSD has no SO_PEERCRED either.  LOCAL_PEERCRED fills in struct
+  // xucred, which carries the peer's pid.
+  struct xucred peer_cred;
+  socklen_t peer_cred_len = sizeof(peer_cred);
+  if (getsockopt(socket, 0, LOCAL_PEERCRED, &peer_cred, &peer_cred_len) < 0) {
+    LOG(ERROR) << "cannot get peer credential. Not a Unix socket?";
+    return false;
+  }
+  if (peer_cred.cr_version != XUCRED_VERSION) {
+    LOG(ERROR) << "unexpected xucred version " << peer_cred.cr_version;
+    return false;
+  }
+  const uid_t peer_uid = peer_cred.cr_uid;
+  const pid_t peer_pid = peer_cred.cr_pid;
+#elif defined(__sun)
+  // Solaris and illumos have getpeerucred() instead of a socket option.
+  ucred_t *peer_cred = nullptr;
+  if (getpeerucred(socket, &peer_cred) < 0) {
+    LOG(ERROR) << "cannot get peer credential. Not a Unix socket?";
+    return false;
+  }
+  const uid_t peer_uid = ucred_geteuid(peer_cred);
+  const pid_t peer_pid = ucred_getpid(peer_cred);
+  ucred_free(peer_cred);
+#elif defined(__linux__) || defined(__CYGWIN__) || defined(__OpenBSD__)
+#ifdef __OpenBSD__
+  struct sockpeercred peer_cred;
+#else   // __OpenBSD__
+  struct ucred peer_cred;
+#endif  // !__OpenBSD__
+  socklen_t peer_cred_len = sizeof(peer_cred);
   if (getsockopt(socket, SOL_SOCKET, SO_PEERCRED, &peer_cred,
-                 reinterpret_cast<socklen_t *>(&peer_cred_len)) < 0) {
+                 &peer_cred_len) < 0) {
     LOG(ERROR) << "cannot get peer credential. Not a Unix socket?";
     return false;
   }
-
-  if (peer_cred.uid != ::geteuid()) {
-    LOG(WARNING) << "uid mismatch." << peer_cred.uid << "!=" << ::geteuid();
+  const uid_t peer_uid = peer_cred.uid;
+  const pid_t peer_pid = peer_cred.pid;
+#else   // __linux__ || __CYGWIN__ || __OpenBSD__
+  // getpeereid() gives the uid but not the pid.
+  uid_t peer_uid;
+  gid_t peer_gid;
+  if (getpeereid(socket, &peer_uid, &peer_gid) < 0) {
+    LOG(ERROR) << "cannot get peer credential. Not a Unix socket?";
     return false;
   }
+  const pid_t peer_pid = 0;
+#endif  // !__linux__ && !__CYGWIN__ && !__OpenBSD__
 
-  *pid = peer_cred.pid;
+  if (peer_uid != ::geteuid()) {
+    LOG(WARNING) << "uid mismatch." << peer_uid << "!=" << ::geteuid();
+    return false;
+  }
 
+  *pid = peer_pid;
   return true;
 }
 
@@ -265,7 +329,12 @@
     address.sun_family = AF_UNIX;
     absl::SNPrintF(address.sun_path, sizeof(address.sun_path), "%s",
                    server_address);
-    const size_t sun_len = sizeof(address.sun_family) + server_address_length;
+    // sizeof(sun_family) is not the offset of sun_path.  NetBSD's
+    // sockaddr_un leads with a one byte sun_len and has a one byte
+    // sa_family_t, so adding sizeof(sun_family) is one short there and the
+    // last character of the path is cut off.
+    const size_t sun_len =
+        offsetof(struct sockaddr_un, sun_path) + server_address_length;
     pid_t pid = 0;
     if (::connect(socket_, reinterpret_cast<const sockaddr *>(&address),
                   sun_len) != 0 ||
@@ -381,7 +450,8 @@
   int on = 1;
   ::setsockopt(socket_, SOL_SOCKET, SO_REUSEADDR, reinterpret_cast<char *>(&on),
                sizeof(on));
-  const size_t sun_len = sizeof(addr.sun_family) + server_address_.size();
+  const size_t sun_len =
+      offsetof(struct sockaddr_un, sun_path) + server_address_.size();
   if (is_file_socket) {
     // Linux does not use files for IPC.
     ::chmod(server_address_.c_str(), 0600);
