$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read lid, rid and cost with LittleToHost.

--- dictionary/suffix_dictionary.cc.orig
+++ dictionary/suffix_dictionary.cc
@@ -117,9 +117,9 @@
     }
 
     const TokenArrayData& data = token_array_[index];
-    token.lid = data.lid;
-    token.rid = data.rid;
-    token.cost = data.cost;
+    token.lid = LittleToHost(data.lid);
+    token.rid = LittleToHost(data.rid);
+    token.cost = LittleToHost(data.cost);
     if (callback->OnToken(entry_key, entry_key, std::move(token)) !=
         Callback::TRAVERSE_CONTINUE) {
       break;
