$NetBSD$

provide stub of ffi_data_to_code_pointer to get aarch64 to link

Fall back to the separate RW and RX mappings when mmap refuses a W|X
mapping with ENOTSUP, as OpenBSD does, not only EPERM or EACCES.
Without it every closure allocation fails there, and Python reports
importing _ctypes as a MemoryError.

--- src/closures.c.orig
+++ src/closures.c
@@ -40,6 +40,7 @@
 
 #ifdef __NetBSD__
 #include <sys/param.h>
+#include <err.h>
 #endif
 
 #if __NetBSD_Version__ - 0 >= 799007200
@@ -126,7 +127,15 @@
 ffi_tramp_is_present (__attribute__((unused)) void *ptr)
 {
   return 0;
+}
+
+void *
+ffi_data_to_code_pointer (void *data)
+{
+  errx(1, "ffi_data_to_code_pointer: not implemented");
+  return NULL;
 }
+
 #else /* !NetBSD with PROT_MPROTECT */
 
 #if !FFI_MMAP_EXEC_WRIT && !FFI_EXEC_TRAMPOLINE_TABLE
@@ -958,7 +967,8 @@
     {
       ptr = mmap (start, length, prot | PROT_EXEC, flags, fd, offset);
 
-      if (ptr != MFAIL || (errno != EPERM && errno != EACCES))
+      if (ptr != MFAIL
+	  || (errno != EPERM && errno != EACCES && errno != ENOTSUP))
 	/* Cool, no need to mess with separate segments.  */
 	return ptr;
 
