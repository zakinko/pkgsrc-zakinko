$NetBSD$

Big-endian support.  The data formats are little-endian (the Python
generators pack with '<' and build_tools/embed_file.py embeds as little-
endian); read the connection matrix metadata, row sizes, costs and the
bit-vector words with LittleToHost.

--- converter/connector.cc.orig
+++ converter/connector.cc
@@ -115,10 +115,10 @@
   }
   const uint16_t* data = reinterpret_cast<const uint16_t*>(connection_data);
   Metadata metadata;
-  metadata.magic = data[0];
-  metadata.resolution = data[1];
-  metadata.rsize = data[2];
-  metadata.lsize = data[3];
+  metadata.magic = LittleToHost(data[0]);
+  metadata.resolution = LittleToHost(data[1]);
+  metadata.rsize = LittleToHost(data[2]);
+  metadata.lsize = LittleToHost(data[3]);
 
   if (metadata.magic != kConnectorMagicNumber) {
     return absl::FailedPreconditionError(absl::StrCat(
@@ -179,8 +179,8 @@
       value = kInvalidCost;
     }
   } else {
-    value =
-        LoadUnaligned<uint16_t>(&values_[sizeof(uint16_t) * value_position]);
+    value = LittleToHost(
+        LoadUnaligned<uint16_t>(&values_[sizeof(uint16_t) * value_position]));
   }
   return value;
 }
@@ -265,11 +265,12 @@
     // |ptr| points to here now.  Every uint8_t[] block needs to be aligned at
     // 32-bit boundary.
     VALIDATE_SIZE(ptr, 2, "Compact bits size of row ", i, "/", rsize);
-    const uint16_t compact_bits_size = LoadUnaligned<uint16_t>(ptr);
+    const uint16_t compact_bits_size =
+        LittleToHost(LoadUnaligned<uint16_t>(ptr));
     ptr += 2;
 
     VALIDATE_SIZE(ptr, 2, "Values size of row ", i, "/", rsize);
-    const uint16_t values_size = LoadUnaligned<uint16_t>(ptr);
+    const uint16_t values_size = LittleToHost(LoadUnaligned<uint16_t>(ptr));
     ptr += 2;
 
     VALIDATE_SIZE(ptr, chunk_bits_size, "Chunk bits of row ", i, "/", rsize);
@@ -342,7 +343,7 @@
 int Connector::LookupCost(uint16_t rid, uint16_t lid) const {
   std::optional<uint16_t> value = rows_[rid].GetValue(lid, use_1byte_value_);
   if (!value.has_value()) {
-    return default_cost_[rid];
+    return LittleToHost(default_cost_[rid]);
   }
   // kInvalidCost is stored as is regardless of the resolution, so it must not
   // be scaled.
