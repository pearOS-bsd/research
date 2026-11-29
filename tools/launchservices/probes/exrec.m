/* exrec: what Apple's LaunchServices client finds for an extension: LSApplicationExtensionRecord by bundle identifier (its point, UUID, containing app),
 * the plug-ins of an application record, and LSPlugInKitProxy by identifier.  Build on a Mac: clang -fobjc-arc -o exrec exrec.m -framework Foundation -framework CoreServices */
#import <Foundation/Foundation.h>
#import <objc/message.h>
int main(int argc, char **argv)
{
	setvbuf(stdout, NULL, _IONBF, 0);
	for (int i = 1; i < argc; i++) {
		NSString *bid = @(argv[i]); NSError *e = nil;
		if ([bid hasPrefix: @"app:"]) {
			id a = ((id (*)(id, SEL, id, BOOL, NSError **))objc_msgSend)([NSClassFromString(@"LSApplicationRecord") alloc], sel_registerName("initWithBundleIdentifier:allowPlaceholder:error:"), [bid substringFromIndex: 4], NO, &e);
			printf("%s: app record %s error %s\n", argv[i], a ? "yes" : "no", e ? [[e description] UTF8String] : "-");
			if (a) { printf("  extensions:"); for (id x in [a valueForKey: @"applicationExtensionRecords"]) printf(" %s [uuid %s point %s parent %s]", [[x valueForKey: @"bundleIdentifier"] UTF8String], [[[x valueForKey: @"uniqueIdentifier"] description] UTF8String], [[[x valueForKey: @"extensionPointRecord"] valueForKey: @"identifier"] UTF8String] ?: "-", [[[x valueForKey: @"containingBundleRecord"] valueForKey: @"bundleIdentifier"] UTF8String] ?: "-"); printf("\n"); }
			continue;
		}
		fprintf(stderr, "ask %s\n", argv[i]);
		id r = ((id (*)(id, SEL, id, NSError **))objc_msgSend)([NSClassFromString(@"LSApplicationExtensionRecord") alloc], sel_registerName("initWithBundleIdentifier:error:"), bid, &e);
		printf("%s: record %s error %s\n", argv[i], r ? "yes" : "no", e ? [[e description] UTF8String] : "-");
		if (r) {
			id pt = [r valueForKey: @"extensionPointRecord"], app = [r valueForKey: @"containingBundleRecord"];
			printf("  uuid %s point %s (%s) app %s\n", [[[r valueForKey: @"uniqueIdentifier"] description] UTF8String], [[pt valueForKey: @"identifier"] UTF8String] ?: "-", [[[r valueForKey: @"extensionPointRecord"] description] UTF8String] ?: "nil", [[app valueForKey: @"bundleIdentifier"] UTF8String] ?: "-");
		}
		id px = ((id (*)(id, SEL, id))objc_msgSend)(NSClassFromString(@"LSPlugInKitProxy"), sel_registerName("pluginKitProxyForIdentifier:"), bid);
		printf("  proxy %s protocol %s uuid %s\n", px ? "yes" : "no", [[px valueForKey: @"protocol"] UTF8String] ?: "-", [[[px valueForKey: @"pluginUUID"] description] UTF8String] ?: "-");
	}
	return 0;
}
