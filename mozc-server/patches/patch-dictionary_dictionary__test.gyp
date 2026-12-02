$NetBSD$

3.35 moves the user_dictionary_importer and user_dictionary_storage tests
to client/user_dictionary/ along with the code.

--- dictionary/dictionary_test.gyp.orig
+++ dictionary/dictionary_test.gyp
@@ -40,8 +40,8 @@
         'dictionary_impl_test.cc',
         'single_kanji_dictionary_test.cc',
         'suffix_dictionary_test.cc',
-        'user_dictionary_importer_test.cc',
-        'user_dictionary_storage_test.cc',
+        '../client/user_dictionary/user_dictionary_importer_test.cc',
+        '../client/user_dictionary/user_dictionary_storage_test.cc',
         'user_dictionary_test.cc',
         'user_dictionary_util_test.cc',
         'user_pos_test.cc',
