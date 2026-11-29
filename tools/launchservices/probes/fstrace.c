/* fstrace: injected, logs the file-system queries of a process (getattrlist with its attribute groups and result, statfs/fstatfs fsid, getfsstat count,
 * fsgetpath, getattrlistbulk) to stderr, to compare the path a Mac takes with pearOS's for one CFURL resource key.  clang -dynamiclib -o fstrace.dylib fstrace.c */
#include <stdio.h>
#include <string.h>
#include <sys/attr.h>
#include <sys/mount.h>
#include <sys/param.h>
#include <unistd.h>
extern ssize_t fsgetpath(char *, size_t, fsid_t *, uint64_t);
static int my_getattrlist(const char *p, struct attrlist *a, void *b, size_t n, unsigned int o)
{
	int r = getattrlist(p, a, b, n, o); unsigned char *q = b;
	fprintf(stderr, "fstrace: getattrlist(%s, cmn %#x vol %#x dir %#x file %#x fork %#x, %zu, %#x) = %d len %u:", p, a->commonattr, a->volattr, a->dirattr, a->fileattr, a->forkattr, n, o, r, r == 0 ? *(uint32_t *)b : 0);
	if (r == 0) for (int i = 4; i < 40 && i < (int)*(uint32_t *)b; i++) fprintf(stderr, " %02x", q[i]); fprintf(stderr, "\n"); return r;
}
static int my_fgetattrlist(int fd, struct attrlist *a, void *b, size_t n, unsigned int o)
{ int r = fgetattrlist(fd, a, b, n, o); fprintf(stderr, "fstrace: fgetattrlist(%d, cmn %#x vol %#x, %#x) = %d\n", fd, a->commonattr, a->volattr, o, r); return r; }
static int my_statfs(const char *p, struct statfs *s) { int r = statfs(p, s); fprintf(stderr, "fstrace: statfs(%s) = %d fsid %08x %08x on %s\n", p, r, r ? 0 : s->f_fsid.val[0], r ? 0 : s->f_fsid.val[1], r ? "-" : s->f_mntonname); return r; }
static int my_fstatfs(int fd, struct statfs *s) { int r = fstatfs(fd, s); fprintf(stderr, "fstrace: fstatfs(%d) = %d fsid %08x %08x on %s\n", fd, r, r ? 0 : s->f_fsid.val[0], r ? 0 : s->f_fsid.val[1], r ? "-" : s->f_mntonname); return r; }
static int my_getfsstat(struct statfs *b, int n, int f) { int r = getfsstat(b, n, f); fprintf(stderr, "fstrace: getfsstat(%p, %d, %d) = %d\n", (void *)b, n, f, r); return r; }
static ssize_t my_fsgetpath(char *b, size_t n, fsid_t *id, uint64_t obj) { ssize_t r = fsgetpath(b, n, id, obj); fprintf(stderr, "fstrace: fsgetpath(fsid %08x %08x, obj %llu) = %zd %s\n", id->val[0], id->val[1], (unsigned long long)obj, r, r > 0 ? b : "-"); return r; }
#define IP(n, o) __attribute__((used)) static struct { const void *r, *p; } ip_##o __attribute__((section("__DATA,__interpose"))) = { (const void *)n, (const void *)o }
IP(my_getattrlist, getattrlist); IP(my_fgetattrlist, fgetattrlist); IP(my_statfs, statfs); IP(my_fstatfs, fstatfs); IP(my_getfsstat, getfsstat); IP(my_fsgetpath, fsgetpath);
