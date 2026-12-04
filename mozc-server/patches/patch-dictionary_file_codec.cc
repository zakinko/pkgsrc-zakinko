$NetBSD$

Big-endian support.  Write and read the dictionary file header as little-
endian, and build section names from the little-endian fingerprint, so a
file reads the same on any host.

--- dictionary/file/codec.cc.orig
+++ dictionary/file/codec.cc
@@ -54,6 +54,7 @@
 
 void WriteInt32(int32_t value, std::ostream* ofs) {
   DCHECK(ofs);
+  value = HostToLittle(value);
   ofs->write(reinterpret_cast<const char*>(&value), sizeof(value));
 }
 
@@ -120,7 +121,8 @@
 
 std::string DictionaryFileCodec::GetSectionName(absl::string_view name) const {
   MOZC_VLOG(1) << "seed\t" << seed_;
-  const uint64_t name_fp = LegacyFingerprintWithSeed(name, seed_);
+  // Stored little-endian, as the section names are compared byte by byte.
+  const uint64_t name_fp = HostToLittle(LegacyFingerprintWithSeed(name, seed_));
   const std::string fp_string(reinterpret_cast<const char*>(&name_fp),
                               sizeof(name_fp));
   if (MOZC_VLOG_IS_ON(1)) {
@@ -149,13 +151,13 @@
   const char* ptr = image.data();
   const char* const image_end = image.data() + image.size();
 
-  const int32_t filemagic = LoadUnalignedAdvance<int32_t>(ptr);
+  const int32_t filemagic = LittleToHost(LoadUnalignedAdvance<int32_t>(ptr));
   if (filemagic != filemagic_) {
     return absl::FailedPreconditionError(absl::StrCat(
         "codec.cc: Invalid dictionary file magic. Expected: ", filemagic_,
         " Actual: ", filemagic));
   }
-  seed_ = LoadUnalignedAdvance<int32_t>(ptr);
+  seed_ = LittleToHost(LoadUnalignedAdvance<int32_t>(ptr));
   for (int section_index = 0;; ++section_index) {
     // Each section has the following format:
     // +-----------+-------------+-----------------+---------------+
@@ -170,7 +172,7 @@
           ": Insufficient image to read data_size(4 bytes), available size = ",
           std::distance(ptr, image_end)));
     }
-    const int32_t data_size = LoadUnalignedAdvance<int32_t>(ptr);
+    const int32_t data_size = LittleToHost(LoadUnalignedAdvance<int32_t>(ptr));
     if (data_size == 0) {  // The end marker written in WriteSections().
       break;
     }
