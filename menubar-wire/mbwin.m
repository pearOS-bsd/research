/* mbwin: prints the CGWindowList entry of each window id given and saves its image as /tmp/mbwin-<id>.png.
 * Build on a Mac: clang -fobjc-arc -o mbwin mbwin.m -framework Cocoa
 * Run: ./mbwin 678 679 680 681 */
#import <Cocoa/Cocoa.h>
#include <dlfcn.h>
/* CGWindowListCreateImage is marked obsoleted in the macOS 15 SDK but still exported: look it up at run time */
static CGImageRef (*createImage)(CGRect, CGWindowListOption, CGWindowID, CGWindowImageOption);
int main(int argc, char **argv)
{
	@autoreleasepool {
		createImage = dlsym(RTLD_DEFAULT, "CGWindowListCreateImage");
		for (int i = 1; i < argc; i++) {
			CGWindowID w = (CGWindowID)atoi(argv[i]);
			CFArrayRef ids = CFArrayCreate(NULL, (const void **)&w, 1, NULL);
			NSArray *d = CFBridgingRelease(CGWindowListCreateDescriptionFromArray(ids));
			printf("%u: %s\n", w, [[d description] UTF8String]);
			CGImageRef im = createImage(CGRectNull, kCGWindowListOptionIncludingWindow, w, kCGWindowImageBoundsIgnoreFraming | kCGWindowImageBestResolution);
			if (im) {
				NSString *p = [NSString stringWithFormat: @"/tmp/mbwin-%u.png", w];
				NSBitmapImageRep *r = [[NSBitmapImageRep alloc] initWithCGImage: im];
				[[r representationUsingType: NSBitmapImageFileTypePNG properties: @{}] writeToFile: p atomically: YES];
				printf("  image %zux%zu -> %s\n", CGImageGetWidth(im), CGImageGetHeight(im), [p UTF8String]);
				CGImageRelease(im);
			} else printf("  no image\n");
			CFRelease(ids);
		}
	}
	return 0;
}
