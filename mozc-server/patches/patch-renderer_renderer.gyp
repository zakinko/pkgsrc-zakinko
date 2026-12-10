$NetBSD$

The renderer on NetBSD gets X11 from under pkgsrc.

It also wires protobuf_util into renderer_style_handler, which started
including base/protobuf_util.h in 3.34.

renderer_style_handler.cc includes renderer_style.inc and
renderer_style_dark.inc, which BUILD.bazel generates from the textproto
files with mozc_embed_file.  Generate them here with embed_file.py the
same way; without them the build stops at

	renderer/renderer_style_handler.cc:44:10: fatal error:
	renderer/renderer_style.inc: No such file or directory

--- renderer/renderer.gyp.orig
+++ renderer/renderer.gyp
@@ -173,13 +173,59 @@
         'renderer_style_handler.cc',
       ],
       'dependencies': [
+        '<(mozc_oss_src_dir)/base/base.gyp:protobuf_util',
         '<(mozc_oss_src_dir)/protocol/protocol.gyp:renderer_proto',
+        'gen_renderer_style_data',
       ],
       'variables': {
         'test_size': 'small',
       },
     },
     {
+      # renderer_style.inc and renderer_style_dark.inc, as the two
+      # mozc_embed_file rules in BUILD.bazel make them.
+      'target_name': 'gen_renderer_style_data',
+      'type': 'none',
+      'actions': [
+        {
+          'action_name': 'gen_renderer_style',
+          'inputs': [
+            'renderer_style.textproto',
+            '<(mozc_oss_src_dir)/build_tools/embed_file.py',
+          ],
+          'outputs': [
+            '<(gen_out_dir)/renderer_style.inc',
+          ],
+          'action': [
+            '<(python)', '<(mozc_oss_src_dir)/build_tools/embed_file.py',
+            '--input=renderer_style.textproto',
+            '--name=kStyleTextProto',
+            '--as_string_view',
+            '--skip_until=# proto-file:',
+            '--output=<(gen_out_dir)/renderer_style.inc',
+          ],
+        },
+        {
+          'action_name': 'gen_renderer_style_dark',
+          'inputs': [
+            'renderer_style_dark.textproto',
+            '<(mozc_oss_src_dir)/build_tools/embed_file.py',
+          ],
+          'outputs': [
+            '<(gen_out_dir)/renderer_style_dark.inc',
+          ],
+          'action': [
+            '<(python)', '<(mozc_oss_src_dir)/build_tools/embed_file.py',
+            '--input=renderer_style_dark.textproto',
+            '--name=kStyleDarkTextProto',
+            '--as_string_view',
+            '--skip_until=# proto-file:',
+            '--output=<(gen_out_dir)/renderer_style_dark.inc',
+          ],
+        },
+      ],
+    },
+    {
       'target_name': 'renderer_style_handler_test',
       'type': 'executable',
       'sources': [
@@ -215,6 +261,71 @@
     },
   ],
   'conditions': [
+    ['use_qt=="YES" and (target_platform=="Linux" or target_platform=="Unix")', {
+      'targets': [
+        {
+          'target_name': 'gen_qt_renderer_files',
+          'type': 'none',
+          'variables': {
+            'subdir': 'qt',
+          },
+          'sources': [
+            'qt/qt_ipc_thread.h',
+            'qt/qt_server.h',
+          ],
+          'includes': [
+            '../gui/qt_moc.gypi',
+          ],
+        },
+        {
+          'target_name': 'qt_renderer_lib',
+          'type': 'static_library',
+          'sources': [
+            'qt/qt_ipc_server.cc',
+            'qt/qt_ipc_thread.cc',
+            'qt/qt_server.cc',
+            'qt/qt_window_manager.cc',
+            '<(gen_out_dir)/qt/moc_qt_ipc_thread.cc',
+            '<(gen_out_dir)/qt/moc_qt_server.cc',
+          ],
+          'dependencies': [
+            '<(mozc_oss_src_dir)/base/absl.gyp:absl_strings',
+            '<(mozc_oss_src_dir)/base/absl.gyp:absl_time',
+            '<(mozc_oss_src_dir)/base/base.gyp:base',
+            '<(mozc_oss_src_dir)/client/client.gyp:client',
+            '<(mozc_oss_src_dir)/config/config.gyp:config_handler',
+            '<(mozc_oss_src_dir)/ipc/ipc.gyp:ipc',
+            '<(mozc_oss_src_dir)/protocol/protocol.gyp:candidate_window_proto',
+            '<(mozc_oss_src_dir)/protocol/protocol.gyp:commands_proto',
+            '<(mozc_oss_src_dir)/protocol/protocol.gyp:config_proto',
+            '<(mozc_oss_src_dir)/protocol/protocol.gyp:renderer_proto',
+            'gen_qt_renderer_files',
+            'renderer_style_handler',
+            'window_util',
+          ],
+          'includes': [
+            '../gui/qt_libraries.gypi',
+          ],
+        },
+        {
+          'target_name': 'mozc_renderer',
+          'type': 'executable',
+          'sources': [
+            'qt/qt_renderer_main.cc',
+          ],
+          'defines': [
+            'ENABLE_QT_RENDERER',
+          ],
+          'dependencies': [
+            'init_mozc_renderer',
+            'qt_renderer_lib',
+          ],
+          'includes': [
+            '../gui/qt_libraries.gypi',
+          ],
+        },
+      ],
+    }],
     ['OS=="win"', {
       'targets': [
         {
