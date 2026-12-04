$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read keys, values and types with LittleToHost.

--- prediction/zero_query_dict.h.orig
+++ prediction/zero_query_dict.h
@@ -66,7 +66,7 @@
 // entries, where each entry can be looked up by equal_range() method.  The data
 // is serialized to two binary data: token array and string array.  Token array
 // encodes an array of zero query entries, where each entry is encoded in 16
-// bytes as follows:
+// bytes as follows (little endian):
 //
 // ZeroQueryEntry {
 //   uint32 key_index:          4 bytes
@@ -103,13 +103,18 @@
   }
 
   absl::string_view key(const ZeroQueryEntry& entry) const {
-    return string_array_[entry.key_index];
+    return string_array_[LittleToHost(entry.key_index)];
   }
 
   absl::string_view value(const ZeroQueryEntry& entry) const {
-    return string_array_[entry.value_index];
+    return string_array_[LittleToHost(entry.value_index)];
   }
 
+  static ZeroQueryType type(const ZeroQueryEntry& entry) {
+    return static_cast<ZeroQueryType>(
+        LittleToHost(static_cast<uint16_t>(entry.type)));
+  }
+
   absl::Span<const ZeroQueryEntry> GetZeroQueryEntreis() const {
     return MakeAlignedConstSpan<ZeroQueryEntry>(token_array_);
   }
@@ -127,7 +132,8 @@
             // following block
             if constexpr (std::is_same_v<std::decay_t<decltype(arg)>,
                                          ZeroQueryEntry>) {
-              return string_array_[arg.key_index];  // key in tokens.
+              // key in tokens.
+              return string_array_[LittleToHost(arg.key_index)];
             } else {
               return arg;  // key in query.
             }
