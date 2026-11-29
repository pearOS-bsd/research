/* fsids PATH: the fsid of PATH from statfs and getattrlist(ATTR_CMN_FSID), and every mount of getfsstat with its fsid and flags: CoreFoundation keys a volume by the fsid,
 * and the pair must agree (pearOS: _NSURLVolumeIDKey was nil).  clang -o fsids fsids.c */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/attr.h>
#include <unistd.h>
int main(int argc, char **argv)
{
	struct statfs s; if (statfs(argv[1], &s) == 0) printf("statfs %s: fsid %08x %08x on %s (%s) flags %#x\n", argv[1], s.f_fsid.val[0], s.f_fsid.val[1], s.f_mntonname, s.f_fstypename, s.f_flags);
	struct attrlist al = { ATTR_BIT_MAP_COUNT, 0, ATTR_CMN_FSID | ATTR_CMN_DEVID, 0, 0, 0, 0 }; struct { uint32_t len; dev_t dev; fsid_t fsid; } __attribute__((packed)) b;
	if (getattrlist(argv[1], &al, &b, sizeof b, 0) == 0) printf("getattrlist: dev %#x fsid %08x %08x\n", b.dev, b.fsid.val[0], b.fsid.val[1]); else perror("getattrlist");
	int n = getfsstat(NULL, 0, MNT_NOWAIT); struct statfs *m = calloc(n, sizeof *m); n = getfsstat(m, n * sizeof *m, MNT_NOWAIT);
	for (int i = 0; i < n; i++) printf("mount %-28s fsid %08x %08x %-6s flags %#x from %s\n", m[i].f_mntonname, m[i].f_fsid.val[0], m[i].f_fsid.val[1], m[i].f_fstypename, m[i].f_flags, m[i].f_mntfromname);
	return 0;
}
