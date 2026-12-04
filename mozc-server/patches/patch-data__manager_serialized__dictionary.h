$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read every token field with LittleToHost.

--- data_manager/serialized_dictionary.h.orig
+++ data_manager/serialized_dictionary.h
@@ -61,9 +61,6 @@
 //   int16_t cost;
 // }
 //
-// * Prerequisite
-// Little endian is assumed.
-//
 // * Creating serialized data
 // The binary data consists of two data, token array and string array.  Use
 // SerializedDictionary::Compile() to create the images.
@@ -83,7 +80,8 @@
 // stored as an index to this array.
 //
 // ** Token array
-// A key value pair of map entry is encoded as data block of fixed byte length:
+// A key value pair of map entry is encoded as data block of fixed byte length
+// (little endian):
 //
 // Token layout (24 bytes)
 // +---------------------------------------+
@@ -138,16 +136,18 @@
         : token_ptr_(token_ptr), string_array_(string_array) {}
     iterator(const iterator& x) = default;
 
-    uint32_t key_index() const { return LoadUnaligned<uint32_t>(token_ptr_); }
+    uint32_t key_index() const {
+      return LittleToHost(LoadUnaligned<uint32_t>(token_ptr_));
+    }
     absl::string_view key() const { return (*string_array_)[key_index()]; }
 
     uint32_t value_index() const {
-      return LoadUnaligned<uint32_t>(token_ptr_ + 4);
+      return LittleToHost(LoadUnaligned<uint32_t>(token_ptr_ + 4));
     }
     absl::string_view value() const { return (*string_array_)[value_index()]; }
 
     uint32_t description_index() const {
-      return LoadUnaligned<uint32_t>(token_ptr_ + 8);
+      return LittleToHost(LoadUnaligned<uint32_t>(token_ptr_ + 8));
     }
 
     absl::string_view description() const {
@@ -155,18 +155,24 @@
     }
 
     uint32_t additional_description_index() const {
-      return LoadUnaligned<uint32_t>(token_ptr_ + 12);
+      return LittleToHost(LoadUnaligned<uint32_t>(token_ptr_ + 12));
     }
 
     absl::string_view additional_description() const {
       return (*string_array_)[additional_description_index()];
     }
 
-    uint16_t lid() const { return LoadUnaligned<uint16_t>(token_ptr_ + 16); }
+    uint16_t lid() const {
+      return LittleToHost(LoadUnaligned<uint16_t>(token_ptr_ + 16));
+    }
 
-    uint16_t rid() const { return LoadUnaligned<uint16_t>(token_ptr_ + 18); }
+    uint16_t rid() const {
+      return LittleToHost(LoadUnaligned<uint16_t>(token_ptr_ + 18));
+    }
 
-    int16_t cost() const { return LoadUnaligned<int16_t>(token_ptr_ + 20); }
+    int16_t cost() const {
+      return LittleToHost(LoadUnaligned<int16_t>(token_ptr_ + 20));
+    }
 
     absl::string_view operator*() { return key(); }
     absl::string_view operator*() const { return key(); }
