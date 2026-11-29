/* sfs: statfs of each path (fsid, f_type, flags, subtype, type name, mount point, device) to compare a Mac with pearOS.  Build on a Mac: clang -o sfs sfs.c */
#include <stdio.h>
#include <sys/mount.h>
int main(int argc, char **argv)
{
	for (int i = 1; i < argc; i++) {
		struct statfs s;
		if (statfs(argv[i], &s) != 0) { perror(argv[i]); continue; }
		printf("%-24s fsid %08x %08x type %#x flags %#x sub %u bsize %u iosize %d owner %u %s on %s from %s\n", argv[i], s.f_fsid.val[0], s.f_fsid.val[1], s.f_type, s.f_flags, s.f_fssubtype, s.f_bsize, s.f_iosize, s.f_owner, s.f_fstypename, s.f_mntonname, s.f_mntfromname);
	}
	struct statfs *m; int n = getmntinfo(&m, MNT_NOWAIT);
	for (int i = 0; i < n; i++)
		printf("mnt %-22s fsid %08x %08x type %#x flags %#x sub %u bsize %u iosize %d owner %u %s from %s\n", m[i].f_mntonname, m[i].f_fsid.val[0], m[i].f_fsid.val[1], m[i].f_type, m[i].f_flags, m[i].f_fssubtype, m[i].f_bsize, m[i].f_iosize, m[i].f_owner, m[i].f_fstypename, m[i].f_mntfromname);
	return 0;
}
