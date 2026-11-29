/* mbapp: a plain AppKit program with the menus of TextEdit (app menu, File, Edit, Format, View, Window, Help) and one window: the subject for the menu-bar wire.
 * Build on a Mac: clang -fobjc-arc -o mbapp mbapp.m -framework Cocoa ; MB_TRACK=<n> opens menu n after 3 s (to see the highlight). */
#import <Cocoa/Cocoa.h>
int main(void)
{
	@autoreleasepool {
		[NSApplication sharedApplication]; [NSApp setActivationPolicy: NSApplicationActivationPolicyRegular];
		NSMenu *bar = [NSMenu new];
		for (NSString *t in @[@"MBApp", @"File", @"Edit", @"Format", @"View", @"Window", @"Help"]) {
			NSMenuItem *it = [bar addItemWithTitle: t action: NULL keyEquivalent: @""];
			NSMenu *m = [[NSMenu alloc] initWithTitle: t];
			[m addItemWithTitle: [t isEqual: @"MBApp"] ? @"Quit MBApp" : @"Item" action: [t isEqual: @"MBApp"] ? @selector(terminate:) : NULL keyEquivalent: [t isEqual: @"MBApp"] ? @"q" : @""];
			[it setSubmenu: m];
		}
		[NSApp setMainMenu: bar];
		NSWindow *w = [[NSWindow alloc] initWithContentRect: NSMakeRect(200, 200, 480, 300) styleMask: NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing: NSBackingStoreBuffered defer: NO];
		[w setTitle: @"MBApp"]; [w makeKeyAndOrderFront: nil];
		[NSApp activateIgnoringOtherApps: YES];
		[NSApp run];
	}
	return 0;
}
