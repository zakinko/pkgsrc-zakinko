$NetBSD$

Recognize the Unix systems other than Linux and macOS.

--- build_tools/util.py.orig
+++ build_tools/util.py
@@ -101,6 +101,14 @@
       real_path,
   )
   return abs_path
+
+
+def IsOtherUnix():
+  """Returns true on a Unix other than Linux and macOS.
+
+  The BSDs, Solaris, HP-UX and Cygwin, among others.
+  """
+  return os.name == 'posix' and os.uname()[0] not in ('Linux', 'Darwin')
 
 
 def GetNumberOfProcessors():
