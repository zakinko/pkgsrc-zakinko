$NetBSD$

Keep int8_t signed on illumos and Solaris under -funsigned-char, which
mozc is built with.  <sys/int_types.h> makes int8_t a plain char when
<sys/isa_defs.h> says the ISA char is signed, and abseil then fails with
"enumerator value -128 is outside the range of underlying type int8_t".

--- gyp/sunos_unsigned_char.h.orig	1970-01-01 00:00:00.000000000 +0000
+++ gyp/sunos_unsigned_char.h
@@ -0,0 +1,20 @@
+// Mozc is built with -funsigned-char.  On illumos and Solaris,
+// <sys/isa_defs.h> defines _CHAR_IS_SIGNED from the ISA alone, and
+// <sys/int_types.h> then makes int8_t a plain char, which -funsigned-char
+// turns unsigned.  Abseil needs int8_t to hold -128 and to compare below
+// zero.  Read <sys/isa_defs.h> first and say what the compiler was told, so
+// that int8_t is signed char and the char limits are those of an unsigned
+// char.  This header is included before every source file (common.gypi).
+
+#ifndef MOZC_GYP_SUNOS_UNSIGNED_CHAR_H_
+#define MOZC_GYP_SUNOS_UNSIGNED_CHAR_H_
+
+#if defined(__sun) && defined(__CHAR_UNSIGNED__)
+#include <sys/isa_defs.h>
+#undef _CHAR_IS_SIGNED
+#ifndef _CHAR_IS_UNSIGNED
+#define _CHAR_IS_UNSIGNED
+#endif
+#endif
+
+#endif  // MOZC_GYP_SUNOS_UNSIGNED_CHAR_H_
