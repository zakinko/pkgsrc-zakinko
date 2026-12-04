$NetBSD$

Big-endian support.  Write the header and the bitmap words as little-
endian and read them back with LittleToHost.  The reader split the header
out of one 32-bit load, which swapped the hash count and the type on
big-endian hosts.

--- storage/existence_filter.cc.orig
+++ storage/existence_filter.cc
@@ -97,6 +97,7 @@
 
 std::string::iterator BlockBitmapBuilder::SerializeTo(
     std::string::iterator it) {
+  // The words are already little-endian; see Set().
   for (absl::Span<const uint32_t> block : blocks_) {
     for (const uint32_t i : block) {
       it = StoreUnaligned<uint32_t>(i, it);
@@ -129,13 +130,12 @@
 
   auto it = buf.begin();
   ExistenceFilterParams params;
-  params.size = *it++;
-  params.expected_nelts = *it++;
+  params.size = LittleToHost(*it++);
+  params.expected_nelts = LittleToHost(*it++);
 
-  // Assumes little-endian.
   // num_hashes was originally stored as 32bit integer, so the old
   // binary stores the value in lower bits.
-  const uint32_t v = *it++;
+  const uint32_t v = LittleToHost(*it++);
   params.num_hashes = v & 0xFFFF;
   params.fp_type = v >> 16;
 
@@ -244,12 +244,12 @@
 
   auto it = buf.begin();
   // write header
-  it = StoreUnaligned<uint32_t>(params_.size, it);
-  it = StoreUnaligned<uint32_t>(params_.expected_nelts, it);
+  it = StoreUnaligned<uint32_t>(HostToLittle(params_.size), it);
+  it = StoreUnaligned<uint32_t>(HostToLittle(params_.expected_nelts), it);
   // Original num_hashes was 32 bit integer. Pushes the num_hases first so
   // it can evaluated properly even when loading them as single 32 bit integer.
-  it = StoreUnaligned<uint16_t>(params_.num_hashes, it);
-  it = StoreUnaligned<uint16_t>(params_.fp_type, it);
+  it = StoreUnaligned<uint16_t>(HostToLittle(params_.num_hashes), it);
+  it = StoreUnaligned<uint16_t>(HostToLittle(params_.fp_type), it);
   // This method is called on data generation and we can call LOG(INFO) here.
   LOG(INFO) << "Header written: " << params_;
 
