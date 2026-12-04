$NetBSD$

Big-endian support.  Drop the static_assert that refused big-endian hosts;
the data formats are read and written as little-endian everywhere.

--- server/mozc_server.cc.orig
+++ server/mozc_server.cc
@@ -29,7 +29,6 @@
 
 #include "server/mozc_server.h"
 
-#include <bit>
 #include <memory>
 #include <string>
 
@@ -61,11 +60,6 @@
                            bool remove_flags) {
   mozc::SystemUtil::DisableIME();
 
-  // Big endian is not supported. The storage for user history is endian
-  // dependent. If we want to sync the data via network sync feature, we
-  // will see some problems.
-  static_assert(std::endian::native == std::endian::little,
-                "Big endian is not supported.");
 #ifdef _WIN32
   // http://msdn.microsoft.com/en-us/library/ms686227.aspx
   // Make sure that mozc_server exits all after other processes.
