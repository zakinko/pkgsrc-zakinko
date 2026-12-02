$NetBSD$

3.35 removes the ActivatePane and DevConfirmPane installer plugins, so the
targets that build them, the actions that localize their strings and the
installer's references to them go too.

--- mac/mac.gyp.orig
+++ mac/mac.gyp
@@ -178,57 +178,6 @@
       ],
       'targets': [
         {
-          'target_name': 'ActivatePane',
-          'type': 'loadable_module',
-          'mac_bundle': 1,
-          'sources': [
-            'ActivatePane/ActivatePane.mm',
-          ],
-          'dependencies': [
-            'gen_client_info_plist',
-          ],
-          'mac_bundle_resources': [
-            'ActivatePane/ActivatePane.xib',
-            '<(gen_out_dir)/ActivatePane/English.lproj/Localizable.strings',
-            '<(gen_out_dir)/ActivatePane/Japanese.lproj/Localizable.strings',
-          ],
-          'xcode_settings': {
-            'CURRENT_PROJECT_VERSION': '<(version)',
-            'MARKETING_VERSION': '<(short_version)',
-            'PRODUCT_BUNDLE_IDENTIFIER': '<(domain_prefix).ActivatePane',
-            'INFOPLIST_FILE': 'ActivatePane/Info.plist',
-          },
-          'link_settings': {
-            'libraries': [
-              '$(SDKROOT)/System/Library/Frameworks/Carbon.framework',
-              '$(SDKROOT)/System/Library/Frameworks/InstallerPlugins.framework',
-            ],
-          },
-        },
-        {
-          'target_name': 'DevConfirmPane',
-          'type': 'loadable_module',
-          'mac_bundle': 1,
-          'sources': [
-            'DevConfirmPane/DevConfirmPane.mm',
-          ],
-          'mac_bundle_resources': [
-            'DevConfirmPane/DevConfirmPane.xib',
-            'DevConfirmPane/English.lproj/Localizable.strings',
-            'DevConfirmPane/Japanese.lproj/Localizable.strings',
-          ],
-          'xcode_settings': {
-            'PRODUCT_BUNDLE_IDENTIFIER': '<(domain_prefix).DevConfirmPane',
-            'INFOPLIST_FILE': 'DevConfirmPane/Info.plist',
-          },
-          'link_settings': {
-            'libraries': [
-              '$(SDKROOT)/System/Library/Frameworks/Carbon.framework',
-              '$(SDKROOT)/System/Library/Frameworks/InstallerPlugins.framework',
-            ],
-          },
-        },
-        {
           'target_name': 'UninstallGoogleJapaneseInput',
           'type': 'executable',
           'mac_bundle': 1,
@@ -357,40 +306,6 @@
                 '--output', '<(gen_out_dir)/Info.plist',
                 '--input', 'Info.plist',
                 '--version_file', '<(mozc_src_dir)/mozc_version.txt',
-                '--branding', '<(branding)',
-              ],
-            },
-            {
-              'action_name': 'generate_ActivatePane_english_strings',
-              'inputs': [
-                'ActivatePane/English.lproj/Localizable.strings',
-              ],
-              'outputs': [
-                '<(gen_out_dir)/ActivatePane/English.lproj/Localizable.strings',
-              ],
-              'action': [
-                '<(python)', '<(mozc_oss_src_dir)/build_tools/tweak_info_plist_strings.py',
-                '--output',
-                '<(gen_out_dir)/ActivatePane/English.lproj/Localizable.strings',
-                '--input',
-                'ActivatePane/English.lproj/Localizable.strings',
-                '--branding', '<(branding)',
-              ],
-            },
-            {
-              'action_name': 'generate_ActivatePane_japanese_strings',
-              'inputs': [
-                'ActivatePane/Japanese.lproj/Localizable.strings',
-              ],
-              'outputs': [
-                '<(gen_out_dir)/ActivatePane/Japanese.lproj/Localizable.strings',
-              ],
-              'action': [
-                '<(python)', '<(mozc_oss_src_dir)/build_tools/tweak_info_plist_strings.py',
-                '--output',
-                '<(gen_out_dir)/ActivatePane/Japanese.lproj/Localizable.strings',
-                '--input',
-                'ActivatePane/Japanese.lproj/Localizable.strings',
                 '--branding', '<(branding)',
               ],
             },
@@ -507,7 +422,6 @@
             {
               'action_name': 'generate',
               'inputs': [
-                '<(PRODUCT_DIR)/ActivatePane.bundle',
                 '<(PRODUCT_DIR)/<(branding).app',
                 '<(PRODUCT_DIR)/Uninstall<(branding).app',
                 '<(gen_out_dir)/<(branding).pkgproj',
@@ -524,9 +438,6 @@
               ],
               'conditions': [
                 ['branding=="GoogleJapaneseInput"', {
-                  'inputs': [
-                    '<(PRODUCT_DIR)/DevConfirmPane.bundle',
-                  ],
                   'action': [
                     '--signpkg', '<(PRODUCT_DIR)/<(branding).pkg',
                   ],
@@ -535,18 +446,10 @@
             },
           ],
           'dependencies': [
-            'ActivatePane',
             'GoogleJapaneseInput',
             'UninstallGoogleJapaneseInput',
             'gen_packproj_files',
           ],
-          'conditions': [
-            ['branding=="GoogleJapaneseInput"', {
-              'dependencies': [
-                'DevConfirmPane',
-              ],
-            }],
-          ],
         },
       ],
     }],
