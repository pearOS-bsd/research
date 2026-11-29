/* mbdump: logs what an AppKit program hands SkyLight for its menu bar.
 * Interposes SLSTransactionSetMenuBars / SLSSetMenuBars / SLSTransactionSetMenuBarCompanionWindow and writes
 * CFCopyDescription of every argument to $TMPDIR/mbdump-<pid>.txt (TextEdit is sandboxed: $TMPDIR is inside its container).
 * Build on a Mac: clang -dynamiclib -o mbdump.dylib mbdump.c -framework CoreFoundation -F/System/Library/PrivateFrameworks -framework SkyLight
 * Run: DYLD_INSERT_LIBRARIES=$PWD/mbdump.dylib /System/Applications/TextEdit.app/Contents/MacOS/TextEdit */
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
#include <unistd.h>
#include <stdlib.h>

extern void SLSTransactionSetMenuBars(void *t, CFArrayRef bars, CFDictionaryRef settings);
extern int SLSSetMenuBars(int cid, CFArrayRef bars, CFDictionaryRef settings);
extern void SLSTransactionSetMenuBarCompanionWindow(void *t, long a, long b, long c);

static void out(const char *what, CFTypeRef v)
{
	char path[1024]; const char *td = getenv("TMPDIR"); snprintf(path, sizeof path, "%s/mbdump-%d.txt", td ? td : "/tmp", getpid());
	FILE *f = fopen(path, "a"); if (!f) return;
	fprintf(f, "== %s\n", what);
	if (v) { CFStringRef d = CFCopyDescription(v); char buf[1 << 16];
		if (CFStringGetCString(d, buf, sizeof buf, kCFStringEncodingUTF8)) fputs(buf, f); CFRelease(d); }
	else fputs("(null)", f);
	fputc('\n', f); fclose(f);
}

static void my_tset(void *t, CFArrayRef bars, CFDictionaryRef settings)
{ char s[64]; snprintf(s, sizeof s, "SLSTransactionSetMenuBars transaction %p", t); out(s, NULL); out("SLSTransactionSetMenuBars bars", bars); out("settings", settings); SLSTransactionSetMenuBars(t, bars, settings); }
static int my_set(int cid, CFArrayRef bars, CFDictionaryRef settings)
{ out("SLSSetMenuBars bars", bars); out("settings", settings); return SLSSetMenuBars(cid, bars, settings); }
static void my_comp(void *t, long a, long b, long c)
{ char s[128]; snprintf(s, sizeof s, "SLSTransactionSetMenuBarCompanionWindow %ld %ld %ld", a, b, c); out(s, NULL);
  SLSTransactionSetMenuBarCompanionWindow(t, a, b, c); }

extern int SLSTransactionCommit(void *t, int sync);
extern int SLSTransactionCommitUsingMethod(void *t, int method);
static int my_commit(void *t, int sync) { int r = SLSTransactionCommit(t, sync); char s[96]; snprintf(s, sizeof s, "SLSTransactionCommit %p %d -> %d", t, sync, r); out(s, NULL); return r; }
static int my_commitm(void *t, int m) { int r = SLSTransactionCommitUsingMethod(t, m); char s[96]; snprintf(s, sizeof s, "SLSTransactionCommitUsingMethod %p %d -> %d", t, m, r); out(s, NULL); return r; }

extern int SLSSetConnectionProperty(int cid, int target, CFStringRef key, CFTypeRef value);
extern int SLSSetWindowProperty(int cid, uint32_t wid, CFStringRef key, CFTypeRef value);
static int my_cprop(int cid, int target, CFStringRef key, CFTypeRef value) { char s[160]; snprintf(s, sizeof s, "SLSSetConnectionProperty cid %d target %d", cid, target); out(s, key); out("value", value); return SLSSetConnectionProperty(cid, target, key, value); }
static int my_wprop(int cid, uint32_t wid, CFStringRef key, CFTypeRef value) { char s[160]; snprintf(s, sizeof s, "SLSSetWindowProperty cid %d wid %u", cid, wid); out(s, key); out("value", value); return SLSSetWindowProperty(cid, wid, key, value); }

#define INTERPOSE(n, o) __attribute__((used)) static struct { const void *r, *p; } ip_##o __attribute__((section("__DATA,__interpose"))) = { (const void *)n, (const void *)o }
INTERPOSE(my_tset, SLSTransactionSetMenuBars);
INTERPOSE(my_set, SLSSetMenuBars);
INTERPOSE(my_comp, SLSTransactionSetMenuBarCompanionWindow);
INTERPOSE(my_commit, SLSTransactionCommit);
INTERPOSE(my_commitm, SLSTransactionCommitUsingMethod);
INTERPOSE(my_cprop, SLSSetConnectionProperty);
INTERPOSE(my_wprop, SLSSetWindowProperty);
