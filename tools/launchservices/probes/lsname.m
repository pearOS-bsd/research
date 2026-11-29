/* lsname BUNDLEID: LSApplicationRecord's localizedName / localizedShortName in the process's languages (run with -AppleLanguages "(fr)" to pick one) */
#import <Foundation/Foundation.h>
#import <CoreServices/CoreServices.h>
@interface LSApplicationRecord : NSObject
- (instancetype)initWithBundleIdentifier:(NSString *)b allowPlaceholder:(BOOL)p error:(NSError **)e;
@property (readonly) NSString *localizedName, *localizedShortName;
@end
int main(int c, char **v) { @autoreleasepool {
	NSError *e = nil; LSApplicationRecord *r = [[LSApplicationRecord alloc] initWithBundleIdentifier: [NSString stringWithUTF8String: v[1]] allowPlaceholder: NO error: &e];
	for (NSString *l in @[@"fr", @"de", @"ja"]) { SEL sel = NSSelectorFromString(@"localizedNameWithPreferredLocalizations:"); if ([r respondsToSelector: sel]) { NSString *n = [r performSelector: sel withObject: @[l]]; printf("  %s: %s\n", l.UTF8String, n.UTF8String ?: "(nil)"); } }
	printf("%s: localizedName \"%s\" localizedShortName \"%s\" %s\n", v[1], r.localizedName.UTF8String ?: "", r.localizedShortName.UTF8String ?: "", e ? e.description.UTF8String : "");
} return 0; }
