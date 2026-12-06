$NetBSD$

provide stub of ffi_data_to_code_pointer to get aarch64 to link

Fall back to the separate RW and RX mappings when mmap refuses a W|X
mapping with ENOTSUP, as OpenBSD does, not only EPERM or EACCES.
Without it every closure allocation fails there, and Python reports
importing _ctypes as a MemoryError.

--- src/closures.c.orig	2021-06-27 18:03:12.000000000 +0000
+++ src/closures.c
@@ -38,6 +38,7 @@
 
 #ifdef __NetBSD__
 #include <sys/param.h>
+#include <err.h>
 #endif
 
 #if __NetBSD_Version__ - 0 >= 799007200
@@ -119,6 +120,14 @@ ffi_tramp_is_present (__attribute__((unu
 {
   return 0;
 }
+
+void *
+ffi_data_to_code_pointer (void *data)
+{
+  errx(1, "ffi_data_to_code_pointer: not implemented");
+  return NULL;
+}
+
 #else /* !NetBSD with PROT_MPROTECT */
 
 #if !FFI_MMAP_EXEC_WRIT && !FFI_EXEC_TRAMPOLINE_TABLE
@@ -1245,7 +1254,8 @@ dlmmap (void *start, size_t length, int
     {
       ptr = mmap (start, length, prot | PROT_EXEC, flags, fd, offset);
 
-      if (ptr != MFAIL || (errno != EPERM && errno != EACCES))
+      if (ptr != MFAIL
+	  || (errno != EPERM && errno != EACCES && errno != ENOTSUP))
 	/* Cool, no need to mess with separate segments.  */
 	return ptr;
 
