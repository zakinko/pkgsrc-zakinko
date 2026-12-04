$NetBSD$

Big-endian support.  Read and write the file header, fingerprints and
timestamps as little-endian.

--- storage/lru_storage.cc.orig
+++ storage/lru_storage.cc
@@ -70,12 +70,15 @@
 // * 4 bytes for user specified value size
 // * 4 bytes for LRU capacity
 // * 4 bytes for fingerprint seed
+// The integers in the file are stored little-endian.
 constexpr size_t kFileHeaderSize = 12;
 
-uint64_t GetFP(const char* ptr) { return LoadUnaligned<uint64_t>(ptr); }
+uint64_t GetFP(const char* ptr) {
+  return LittleToHost(LoadUnaligned<uint64_t>(ptr));
+}
 
 uint32_t GetTimeStamp(const char* ptr) {
-  return LoadUnaligned<uint32_t>(ptr + 8);
+  return LittleToHost(LoadUnaligned<uint32_t>(ptr + 8));
 }
 
 const char* GetValue(const char* ptr) {
@@ -83,15 +86,17 @@
 }
 
 void Update(char* ptr) {
-  StoreUnaligned<uint32_t>(
-      static_cast<uint32_t>(absl::ToUnixSeconds(Clock::GetAbslTime())),
-      ptr + 8);
+  StoreUnaligned<uint32_t>(HostToLittle(static_cast<uint32_t>(
+                               absl::ToUnixSeconds(Clock::GetAbslTime()))),
+                           ptr + 8);
 }
 
 void Update(char* ptr, uint64_t fp, const char* value, size_t value_size) {
-  ptr = StoreUnaligned<uint64_t>(fp, ptr);
+  ptr = StoreUnaligned<uint64_t>(HostToLittle(fp), ptr);
   ptr = StoreUnaligned<uint32_t>(
-      static_cast<uint32_t>(absl::ToUnixSeconds(Clock::GetAbslTime())), ptr);
+      HostToLittle(
+          static_cast<uint32_t>(absl::ToUnixSeconds(Clock::GetAbslTime()))),
+      ptr);
   std::copy_n(value, value_size, ptr);
 }
 
@@ -147,13 +152,15 @@
     return false;
   }
 
-  const uint32_t value_size_uint32 = static_cast<uint32_t>(value_size);
-  const uint32_t size_uint32 = static_cast<uint32_t>(size);
+  const uint32_t value_size_uint32 =
+      HostToLittle(static_cast<uint32_t>(value_size));
+  const uint32_t size_uint32 = HostToLittle(static_cast<uint32_t>(size));
+  const uint32_t seed_uint32 = HostToLittle(seed);
 
   ofs.write(reinterpret_cast<const char*>(&value_size_uint32),
             sizeof(value_size_uint32));
   ofs.write(reinterpret_cast<const char*>(&size_uint32), sizeof(size_uint32));
-  ofs.write(reinterpret_cast<const char*>(&seed), sizeof(seed));
+  ofs.write(reinterpret_cast<const char*>(&seed_uint32), sizeof(seed_uint32));
   std::vector<char> ary(value_size, '\0');
   const uint32_t last_access_time = 0;
   const uint64_t fp = 0;
@@ -331,9 +338,9 @@
   begin_ = ptr;
   end_ = ptr + ptr_size;
 
-  value_size_ = LoadUnalignedAdvance<uint32_t>(begin_);
-  size_ = LoadUnalignedAdvance<uint32_t>(begin_);
-  seed_ = LoadUnalignedAdvance<uint32_t>(begin_);
+  value_size_ = LittleToHost(LoadUnalignedAdvance<uint32_t>(begin_));
+  size_ = LittleToHost(LoadUnalignedAdvance<uint32_t>(begin_));
+  seed_ = LittleToHost(LoadUnalignedAdvance<uint32_t>(begin_));
 
   if (value_size_ % 4 != 0) {
     LOG(ERROR) << "value_size_ must be 4 byte alignment";
@@ -546,8 +553,8 @@
                        uint32_t last_access_time) {
   DCHECK_LT(i, size_);
   char* ptr = begin_ + (i * item_size());
-  ptr = StoreUnaligned<uint64_t>(fp, ptr);
-  ptr = StoreUnaligned<uint32_t>(last_access_time, ptr);
+  ptr = StoreUnaligned<uint64_t>(HostToLittle(fp), ptr);
+  ptr = StoreUnaligned<uint32_t>(HostToLittle(last_access_time), ptr);
   if (value.size() == value_size_) {
     absl::c_copy(value, ptr);
   } else {
