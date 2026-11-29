/* evtap: a listen-only session event tap for N seconds: logs mouse downs/ups with the window under the pointer (fields 91 and 92), the target pid (field 40)
 * and the location.  Build on a Mac: clang -o evtap evtap.c -framework ApplicationServices */
#include <ApplicationServices/ApplicationServices.h>
#include <stdio.h>
#include <stdlib.h>
static CGEventRef cb(CGEventTapProxy p, CGEventType t, CGEventRef e, void *r)
{
	(void)p; (void)r;
	CGPoint l = CGEventGetLocation(e);
	printf("type %d at %.0f,%.0f window-under %lld window-under-for-app %lld target pid %lld\n", t, l.x, l.y, CGEventGetIntegerValueField(e, 91), CGEventGetIntegerValueField(e, 92), CGEventGetIntegerValueField(e, kCGEventTargetUnixProcessID));
	fflush(stdout);
	return e;
}
int main(int argc, char **argv)
{
	CFMachPortRef t = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap, kCGEventTapOptionListenOnly, CGEventMaskBit(kCGEventLeftMouseDown) | CGEventMaskBit(kCGEventLeftMouseUp), cb, NULL);
	if (!t) { printf("no tap\n"); return 1; }
	CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(NULL, t, 0), kCFRunLoopCommonModes);
	CFRunLoopRunInMode(kCFRunLoopDefaultMode, argc > 1 ? atof(argv[1]) : 5, false);
	return 0;
}
