$NetBSD$

Big-endian support.  Each 8 bytes are written as the value they have when
read little-endian, which on a big-endian target puts them in the array
reversed, so every embedded data set (mozc.data among them) was garbled.
Wrap the values in MOZC_EMBEDDED_LE64 from base/embedded_file.h.

--- build_tools/embed_file.py.orig
+++ build_tools/embed_file.py
@@ -137,7 +137,9 @@
         chunk_bytes = line_chunk[i : i + 8]
         chunk_int = int.from_bytes(chunk_bytes, byteorder='little')
         # Format C++ hexadecimal string literals for each chunk
-        hex_strings.append(f'0x{chunk_int:016x}')
+        # MOZC_EMBEDDED_LE64 (base/embedded_file.h) swaps it on big-endian
+        # targets, so the array holds the bytes of the file in order.
+        hex_strings.append(f'MOZC_EMBEDDED_LE64(0x{chunk_int:016x})')
       # Write the entire row to the output file (indenting with 2 spaces)
       output_file.write('  ' + ', '.join(hex_strings) + ',\n')
 
