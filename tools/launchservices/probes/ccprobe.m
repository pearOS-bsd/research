/* ccprobe: calls CarbonCore's FileIDTree internals (addresses relative to the exported FSGetVolumeInfo, CarbonCore of macOS 26.7.2) to see where
 * the volume lookup of a path fails.  Build on a Mac: clang -fobjc-arc -o ccprobe ccprobe.m -framework Foundation -framework CoreServices */
#import <Foundation/Foundation.h>
#include <dlfcn.h>
#include <sys/stat.h>
#define A_FSGETVOLUMEINFO 0x7ff806907a90ULL
#define F(a) ((void *)(base + ((a) - A_FSGETVOLUMEINFO)))
int main(int argc, char **argv)
{
	struct stat st; stat(argc > 1 ? argv[1] : "/", &st);
	NSURL *u = [NSURL fileURLWithPath: @(argc > 1 ? argv[1] : "/")]; id v = nil;
	[u getResourceValue: &v forKey: NSURLNameKey error: NULL];
	uintptr_t base = (uintptr_t)dlsym(RTLD_DEFAULT, "FSGetVolumeInfo");
	void *(*getuni)(void **, void *) = F(0x7ff8068ec014ULL);
	void *(*findvol)(void *, int, int, int *) = F(0x7ff8068ed022ULL);
	void *(*root)(void *) = F(0x7ff8068ed16eULL);
	void *(*rooti)(void *) = F(0x7ff806900d29ULL);
	void (*unlock)(void *) = F(0x7ff8068ed8daULL);
	int (*lockdev)(int, void *, void **, void **, void *) = F(0x7ff8068ebddcULL);
	void *shared = NULL, *uni = getuni(&shared, NULL);
	printf("dev %#x universe %p shared %p\n", (unsigned)st.st_dev, uni, shared);
	if (uni) {
		unsigned char *r = root(uni), *ri = rooti(uni);
		printf("root entry %p (internal %p)\n", r, ri);
		if (r) { printf("root:"); for (int i = 0; i < 0x60; i += 4) printf(" %08x", *(unsigned *)(r + i)); printf("\n"); }
		int ref = 0; unsigned char *rec = findvol(uni, (int)st.st_dev, 0, &ref);
		printf("volume record %p ref %#x", rec, ref);
		if (rec) printf(" dev %#x 0x4c %#x 0x12 %#x", *(unsigned *)(rec + 0x88), *(unsigned *)(rec + 0x4c), rec[0x12]);
		printf("\n");
		unlock(uni);
	}
	void *u2 = NULL, *ent = NULL;
	int e = lockdev((int)st.st_dev, NULL, &u2, &ent, NULL);
	printf("FileIDTreeGetAndLockVolumeEntryForDeviceID -> %d entry %p\n", e, ent);
	return 0;
}
