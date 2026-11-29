/* fsvol: lists the volumes CarbonCore knows (FSGetVolumeInfo by index) and the volume of a path (FSPathMakeRef + FSGetCatalogInfo), to compare
 * CarbonCore's FileIDTree on pearOS with a Mac.  Build on a Mac: clang -Wno-deprecated-declarations -o fsvol fsvol.c -framework CoreServices */
#include <CoreServices/CoreServices.h>
#include <stdio.h>
#include <stdlib.h>
extern void *os_log_set_hook(unsigned char level, void (^hook)(unsigned char type, void *msg));
extern char *os_log_copy_message_string(void *msg);
int main(int argc, char **argv)
{
	if (getenv("FSVOL_OSLOG")) os_log_set_hook(2, ^(unsigned char t, void *m) { char *x = os_log_copy_message_string(m); if (x) { fprintf(stderr, "oslog[%u]: %s\n", t, x); free(x); } });
	if (getenv("FSVOL_PATH_FIRST")) { FSRef r; OSStatus st = FSPathMakeRef((const UInt8 *)"/", &r, NULL); printf("warm-up FSPathMakeRef / %d\n", (int)st); }
	for (ItemCount i = 1; i < 20; i++) {
		FSVolumeRefNum v = 0; FSVolumeInfo info; HFSUniStr255 name; FSRef root;
		OSErr e = FSGetVolumeInfo(kFSInvalidVolumeRefNum, i, &v, kFSVolInfoGettableInfo, &info, &name, &root);
		if (e != noErr) { printf("index %lu: error %d\n", (unsigned long)i, e); break; }
		char n[256] = ""; CFStringRef s = CFStringCreateWithCharacters(NULL, name.unicode, name.length); CFStringGetCString(s, n, sizeof n, kCFStringEncodingUTF8); CFRelease(s);
		UInt8 p[1024] = ""; FSRefMakePath(&root, p, sizeof p);
		printf("index %lu: vref %d name \"%s\" root %s signature %#x fsid %#x\n", (unsigned long)i, v, n, p, info.signature, info.filesystemID);
	}
	for (int a = 1; a < argc; a++) {
		FSRef r; OSStatus st = FSPathMakeRef((const UInt8 *)argv[a], &r, NULL);
		FSCatalogInfo ci; OSErr e = st == noErr ? FSGetCatalogInfo(&r, kFSCatInfoVolume | kFSCatInfoNodeID, &ci, NULL, NULL, NULL) : 0;
		printf("%s: FSPathMakeRef %d, FSGetCatalogInfo %d, volume %d node %u\n", argv[a], (int)st, e, st == noErr ? ci.volume : 0, st == noErr ? (unsigned)ci.nodeID : 0);
	}
	return 0;
}
