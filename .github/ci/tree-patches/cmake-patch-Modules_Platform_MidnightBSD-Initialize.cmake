$NetBSD$

Tell cmake about MidnightBSD, as it knows DragonFly: both derive from
FreeBSD and read its platform files.  Without them cmake reports the
system as unknown and finds no libraries.

--- Modules/Platform/MidnightBSD-Initialize.cmake.orig	1970-01-01 00:00:00.000000000 +0000
+++ Modules/Platform/MidnightBSD-Initialize.cmake
@@ -0,0 +1,2 @@
+include(Platform/FreeBSD-Initialize)
+set(BSD "MidnightBSD")
