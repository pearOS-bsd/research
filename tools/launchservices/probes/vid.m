/* vid PATH: the volume keys of a file URL (what LaunchServices' FSNode asks for: _NSURLVolumeIDKey, NSURLVolumeURLKey ...), to compare a Mac with pearOS.
 * clang -fobjc-arc -o vid vid.m -framework Foundation */
#import <Foundation/Foundation.h>
int main(int argc, char **argv)
{
	@autoreleasepool {
		NSURL *u = [NSURL fileURLWithPath: @(argv[1])];
		for (NSString *k in @[ @"_NSURLVolumeIDKey", NSURLVolumeIdentifierKey, NSURLVolumeURLKey, NSURLFileResourceIdentifierKey, @"_NSURLFileIDKey", NSURLVolumeUUIDStringKey, NSURLVolumeIsRootFileSystemKey ]) {
			id v = nil; NSError *e = nil; BOOL ok = [u getResourceValue: &v forKey: k error: &e];
			NSString *d = ok ? [v description] : [e description]; printf("%-34s %d %s\n", [k UTF8String], ok, d ? [d UTF8String] : "(nil)");
			[u removeAllCachedResourceValues];
		}
	}
	return 0;
}
