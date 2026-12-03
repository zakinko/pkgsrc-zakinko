$NetBSD$

Build on the Unix systems other than Linux and macOS, as target platform
"Unix".  They get what Linux gets.

Also fix where the version definition is read from.  3.34 replaced
data/version/mozc_version_template.bzl with version.bzl.  The contents have
the same shape, so only the reference changes; no copy is kept here.

GYP takes sys.platform 'cygwin' for Windows and writes rules for cl.exe,
so ask for the ninja generator with the flavor named.

--- build_mozc.py.orig
+++ build_mozc.py
@@ -55,6 +55,7 @@
 from build_tools.util import ColoredText
 from build_tools.util import CopyFile
 from build_tools.util import IsLinux
+from build_tools.util import IsOtherUnix
 from build_tools.util import IsMac
 from build_tools.util import IsWindows
 from build_tools.util import PrintErrorAndExit
@@ -100,6 +101,7 @@
       'Windows': 'out_win',
       'Mac': 'out_mac',
       'Linux': 'out_linux',
+      'Unix': 'out_unix',
   }
 
   if target_platform not in platform_dict:
@@ -162,7 +164,7 @@
   # Include subdirectory of win32 and breakpad for Windows
   if options.target_platform == 'Windows':
     gyp_file_names.extend(glob.glob('%s/win32/*/*.gyp' % OSS_SRC_DIR))
-  elif options.target_platform == 'Linux':
+  elif options.target_platform in ('Linux', 'Unix'):
     gyp_file_names.extend(glob.glob('%s/unix/emacs/*.gyp' % OSS_SRC_DIR))
   gyp_file_names.sort()
   return gyp_file_names
@@ -183,7 +185,9 @@
 
 # TODO(b/68382821): Remove this method. We no longer need --target_platform.
 def AddTargetPlatformOption(parser):
-  if IsLinux():
+  if IsOtherUnix():
+    default_target = 'Unix'
+  elif IsLinux():
     default_target = 'Linux'
   elif IsWindows():
     default_target = 'Windows'
@@ -200,7 +204,7 @@
   qtdir_env = os.getenv('QTDIR', None)
   if qtdir_env and pathlib.Path(qtdir_env).exists():
     return qtdir_env
-  if IsLinux():
+  if IsLinux() or IsOtherUnix():
     return None
   possible_qt_path = pathlib.Path(ABS_SCRIPT_DIR).joinpath(
       'third_party', 'qt')
@@ -240,7 +244,7 @@
   parser.add_option('--noqt', action='store_true', dest='noqt', default=False)
   parser.add_option('--version_file', dest='version_file',
                     help='use the specified version template file',
-                    default='data/version/mozc_version_template.bzl')
+                    default='version.bzl')
   AddTargetPlatformOption(parser)
 
   # Linux
@@ -287,7 +291,7 @@
   if meta_target_name != 'package':
     return dependencies + [meta_target_name]
 
-  if target_platform == 'Linux':
+  if target_platform in ('Linux', 'Unix'):
     targets = [
         OSS_SRC_DIR + '/server/server.gyp:mozc_server',
         OSS_SRC_DIR + '/gui/gui.gyp:mozc_tool',
@@ -313,6 +317,8 @@
   AddCommonOptions(parser)
   parser.add_option('--configuration', '-c', dest='configuration',
                     default='Debug', help='specify the build configuration.')
+  parser.add_option('--jobs', '-j', dest='jobs', type='int', default=None,
+                    metavar='N', help='run N compile jobs in parallel.')
 
   (options, args) = parser.parse_args(args)
 
@@ -454,7 +460,12 @@
               '--expected=%s' % expected_gyp_module_path])
 
   # Set the generator name.
-  os.environ['GYP_GENERATORS'] = 'ninja'
+  # GYP takes sys.platform 'cygwin' for Windows and writes rules for cl.exe.
+  # Name the flavor so that Cygwin is built as the Unix it is.
+  if sys.platform == 'cygwin':
+    os.environ['GYP_GENERATORS'] = 'ninja-cygwin'
+  else:
+    os.environ['GYP_GENERATORS'] = 'ninja'
   # Disable path normalization that breaks arguments like --name=../../path
   os.environ['GYP_MSVS_DISABLE_PATH_NORMALIZATION'] = '1'
 
@@ -495,7 +506,7 @@
     gyp_options.extend(['-D', 'use_qt=NO'])
   else:
     gyp_options.extend(['-D', 'use_qt=YES'])
-    if target_platform == 'Linux':
+    if target_platform in ('Linux', 'Unix'):
       if PkgExists('Qt6Core', 'Qt6Gui', 'Qt6Widgets'):
         qt_ver = 6
       elif PkgExists('Qt5Core', 'Qt5Gui', 'Qt5Widgets'):
@@ -634,7 +645,11 @@
 
   for target in targets:
     (_, target_name) = target.split(':')
-    RunOrDie([ninja, '-C', build_arg, target_name])
+    ninja_args = [ninja, '-C', build_arg]
+    if options.jobs:
+      ninja_args.extend(['-j', str(options.jobs)])
+    ninja_args.append(target_name)
+    RunOrDie(ninja_args)
 
 
 def BuildOnWindows(targets):
