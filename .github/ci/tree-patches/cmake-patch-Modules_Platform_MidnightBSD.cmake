$NetBSD$

Tell cmake about MidnightBSD, as it knows DragonFly: both derive from
FreeBSD and read its platform files.  Without them cmake reports the
system as unknown and finds no libraries.

--- Modules/Platform/MidnightBSD.cmake.orig	1970-01-01 00:00:00.000000000 +0000
+++ Modules/Platform/MidnightBSD.cmake
@@ -0,0 +1,3 @@
+# MidnightBSD was forked from FreeBSD and is still very close to it.
+
+include(Platform/FreeBSD)
