$NetBSD$

Big-endian support.  Read the entry type through ZeroQueryDict::type(),
which converts from little-endian.

--- prediction/zero_query_decoder.cc.orig
+++ prediction/zero_query_decoder.cc
@@ -384,7 +384,7 @@
   };
 
   for (const ZeroQueryEntry& entry : entries) {
-    if (entry.type != ZERO_QUERY_EMOJI) {
+    if (ZeroQueryDict::type(entry) != ZERO_QUERY_EMOJI) {
       add_entry(entry);
       continue;
     }
