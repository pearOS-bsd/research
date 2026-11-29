/* vid1 PATH KEY: one resource key of a file URL (for tracing which calls give it) */
#import <Foundation/Foundation.h>
int main(int argc, char **argv) { @autoreleasepool { NSURL *u = [NSURL fileURLWithPath: @(argv[1])]; id v = nil; NSError *e = nil; usleep(argc > 3 ? 500000 : 0); BOOL ok = [u getResourceValue: &v forKey: @(argv[2]) error: &e]; NSString *d = ok ? [v description] : [e description]; printf("%d %s\n", ok, d ? [d UTF8String] : "(nil)"); } return 0; }
