$NetBSD$

Find /vicepXX in the mount table with getmntinfo(3) rather than in
/etc/fstab, so a vice partition mounted without an fstab line (a ZFS
dataset) is attached without an AlwaysAttach file, as on Linux.

--- src/vol/partition.c.orig
+++ src/vol/partition.c
@@ -664,33 +664,49 @@
 }
 #endif
 #if defined(AFS_DARWIN_ENV) || defined(AFS_XBSD_ENV)
+/*
+ * Walk the mounted file systems, as the Linux code does with /proc/mounts.
+ * This used to walk /etc/fstab instead, so a /vicepXX mounted by other
+ * means than fstab, such as a ZFS dataset, was passed over as "not a
+ * separate partition" unless it carried an AlwaysAttach file.
+ */
 int
 VAttachPartitions(void)
 {
     int errors = 0;
-    struct fstab *fsent;
+    int i, nmounts;
+#ifdef afs_statvfs
+    struct statvfs *mounts;
+#define MOUNT_IS_RDONLY(m) (((m)->f_flag & ST_RDONLY) != 0)
+#else
+    struct statfs *mounts;
+#define MOUNT_IS_RDONLY(m) (((m)->f_flags & MNT_RDONLY) != 0)
+#endif
 
-    if (setfsent() < 0) {
+    nmounts = getmntinfo(&mounts, MNT_NOWAIT);
+    if (nmounts <= 0) {
 	Log("Error listing filesystems.\n");
 	exit(-1);
     }
 
-    while ((fsent = getfsent())) {
-	if (strcmp(fsent->fs_type, "rw") != 0)
+    for (i = 0; i < nmounts; i++) {
+	char *part = mounts[i].f_mntonname;
+
+	if (MOUNT_IS_RDONLY(&mounts[i]))
 	    continue;
 
 	/* Skip this Partition? */
-	if (VIsNeverAttach(fsent->fs_file))
+	if (VIsNeverAttach(part))
 	    continue;
 
 	/* If we're going to always attach this partition, do it later. */
-	if (VIsAlwaysAttach(fsent->fs_file, NULL))
+	if (VIsAlwaysAttach(part, NULL))
 	    continue;
 
-	if (VCheckPartition(fsent->fs_file, fsent->fs_spec, 0) < 0)
+	if (VCheckPartition(part, mounts[i].f_mntfromname, 0) < 0)
 	    errors++;
     }
-    endfsent();
+#undef MOUNT_IS_RDONLY
 
     /* Process the always-attach partitions, if any. */
     VAttachPartitions2();
