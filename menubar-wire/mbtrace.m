/* mbtrace: logs (stderr) the steps of AppKit's menu-bar path: -[NSMenuBarImpl viewDidLayout], +[NSMenuBarPresentationInstance update],
 * +[NSCGSSpace setMenuBarSettings:globalSettings:] (with its arguments), -[CAContext setLayer:], -[NSCGSWindow _createContextAsynchronously].  Used to compare a Mac with pearOS.
 * Build on a Mac: clang -fobjc-arc -dynamiclib -arch x86_64 -o mbtrace.dylib mbtrace.m -framework Cocoa */
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

extern int SLSMainConnectionID(void);
extern CFArrayRef SLSCopySpacesForWindows(int cid, int mask, CFArrayRef wids);
extern int SLSGetWindowTags(int cid, uint32_t wid, uint64_t *tags, int n);
static void spaces(uint32_t wid)
{
	int masks[] = { 7, 0x10007, 0x20007, 0x30007 };
	for (int i = 0; i < 4; i++) { CFArrayRef sp = SLSCopySpacesForWindows(SLSMainConnectionID(), masks[i], (__bridge CFArrayRef)@[@(wid)]);
		fprintf(stderr, "mbtrace:   spaces of %u, mask %#x: %ld\n", wid, masks[i], sp ? (long)CFArrayGetCount(sp) : -1L); if (sp) CFRelease(sp); }
}
static void tree(CALayer *l, int depth)
{
	if (!l || depth > 8) return;
	id c = l.contents;
	fprintf(stderr, "mbtrace:   %*s%s frame %s anchor %s flipped %d gravity %s contents %s scale %g opacity %g\n", depth * 2, "", object_getClassName(l), [NSStringFromRect(NSRectFromCGRect(l.frame)) UTF8String], [NSStringFromPoint(NSPointFromCGPoint(l.anchorPoint)) UTF8String], l.geometryFlipped, [l.contentsGravity UTF8String],
		c ? [[NSString stringWithFormat: @"%s %zux%zu", object_getClassName(c), CFGetTypeID((__bridge CFTypeRef)c) == CGImageGetTypeID() ? CGImageGetWidth((__bridge CGImageRef)c) : 0, CFGetTypeID((__bridge CFTypeRef)c) == CGImageGetTypeID() ? CGImageGetHeight((__bridge CGImageRef)c) : 0] UTF8String] : "-", l.contentsScale, l.opacity);
	for (CALayer *s in l.sublayers) tree(s, depth + 1);
}
static IMP o_layout, o_update, o_set, o_setlayer, o_async, o_send, o_vap, o_mloc;
static void t_layout(id s, SEL c) { fprintf(stderr, "mbtrace: -[%s viewDidLayout]\n", object_getClassName(s)); ((void (*)(id, SEL))o_layout)(s, c); }
static void t_update(id s, SEL c) { fprintf(stderr, "mbtrace: +[NSMenuBarPresentationInstance update] in\n"); ((void (*)(id, SEL))o_update)(s, c); fprintf(stderr, "mbtrace: update out\n"); }
static void t_set(id s, SEL c, id a, id g)
{
	fprintf(stderr, "mbtrace: setMenuBarSettings %s global %s\n", [[a description] UTF8String], [[g description] UTF8String]);
	for (NSDictionary *d in a) for (NSString *k in @[@"kSLMenuBarImageWindowLight", @"kSLMenuBarImageWindowDark"]) {
		NSWindow *w = [NSApp windowWithWindowNumber: [d[k] integerValue]];
		CALayer *root = [[w contentView] layer];
		spaces((uint32_t)[d[k] integerValue]);
		{ uint64_t tg[2] = { 0, 0 }; SLSGetWindowTags(SLSMainConnectionID(), (uint32_t)[d[k] integerValue], tg, 64); CFArrayRef sp = SLSCopySpacesForWindows(SLSMainConnectionID(), 7, (__bridge CFArrayRef)@[d[k]]);
		  fprintf(stderr, "mbtrace:   tags %#llx spaces(7) %s\n", (unsigned long long)tg[0], [[(__bridge NSArray *)sp description] UTF8String]); if (sp) CFRelease(sp); }
		if (getenv("MBTRACE_TREE") && [k isEqual: @"kSLMenuBarImageWindowLight"]) { static int tw; if (!tw++) { CALayer *r = [[w contentView] layer]; while (r.superlayer) r = r.superlayer; tree(r, 0); } }
		fprintf(stderr, "mbtrace:   %s %ld: %s visible %d occlusion %lu onActiveSpace %d content layer %s sublayers %lu\n", [k UTF8String], (long)[d[k] integerValue], object_getClassName(w), [w isVisible], (unsigned long)[w occlusionState], [w isOnActiveSpace], [[root description] UTF8String], (unsigned long)[[root sublayers] count]);
	}
	for (NSWindow *w in [NSApp windows]) spaces((uint32_t)[w windowNumber]);
	{ static int once; if (!once++) for (id ctx in [NSClassFromString(@"CAContext") performSelector: @selector(allContexts)]) {
		NSString *opts = [ctx respondsToSelector: @selector(options)] ? [[ctx performSelector: @selector(options)] description] : @"-";
		fprintf(stderr, "mbtrace:   context %s options %s\n", [[ctx description] UTF8String], [[opts stringByReplacingOccurrencesOfString: @"\n" withString: @" "] UTF8String]);
	} }
	((void (*)(id, SEL, id, id))o_set)(s, c, a, g);
}

static void t_setlayer(id s, SEL c, id l)
{
	fprintf(stderr, "mbtrace: -[CAContext setLayer:] context %u layer %s\n", ((unsigned (*)(id, SEL))objc_msgSend)(s, sel_registerName("contextId")), [[l description] UTF8String]);
	((void (*)(id, SEL, id))o_setlayer)(s, c, l);
	if (getenv("MBTRACE_KICK")) {		/* commit the root again a second later (does CA then send the tree of the context?) */
		id ctx = s, lay = l;
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
			[CATransaction begin]; [lay setNeedsDisplay]; [lay setOpacity: 0.999f]; [lay setOpacity: 1.0f]; [CATransaction commit]; [CATransaction flush];
			fprintf(stderr, "mbtrace: kicked context %u\n", ((unsigned (*)(id, SEL))objc_msgSend)(ctx, sel_registerName("contextId")));
		});
	}
}
static void t_async(id s, SEL c) { fprintf(stderr, "mbtrace: -[NSCGSWindow _createContextAsynchronously] %s\n", [[s description] UTF8String]); ((void (*)(id, SEL))o_async)(s, c); }
static void t_send(id s, SEL c, NSEvent *e)
{
	if (e.type == NSEventTypeLeftMouseDown || e.type == NSEventTypeLeftMouseUp || e.type == NSEventTypeAppKitDefined || e.type == NSEventTypeSystemDefined)
		fprintf(stderr, "mbtrace: sendEvent type %ld window %ld (%s) location %s subtype %d data1 %ld data2 %ld\n", (long)e.type, (long)e.windowNumber, e.window ? object_getClassName(e.window) : "-", [NSStringFromPoint(e.locationInWindow) UTF8String],
			(e.type == NSEventTypeAppKitDefined || e.type == NSEventTypeSystemDefined) ? (int)e.subtype : -1, (e.type == NSEventTypeAppKitDefined || e.type == NSEventTypeSystemDefined) ? (long)e.data1 : 0, (e.type == NSEventTypeAppKitDefined || e.type == NSEventTypeSystemDefined) ? (long)e.data2 : 0);
	((void (*)(id, SEL, id))o_send)(s, c, e);
}
static id t_vap(id s, SEL c, NSPoint p) { id v = ((id (*)(id, SEL, NSPoint))o_vap)(s, c, p); fprintf(stderr, "mbtrace: -[NSMenuBarImpl _viewAtPoint:%s] -> %s; +[NSEvent mouseLocation] %s\n", [NSStringFromPoint(p) UTF8String], v ? object_getClassName(v) : "nil", [NSStringFromPoint([NSEvent mouseLocation]) UTF8String]); return v; }
static void hook(const char *cls, const char *sel, BOOL meta, IMP n, IMP *o)
{
	Class k = objc_getClass(cls); if (!k) { fprintf(stderr, "mbtrace: no class %s\n", cls); return; }
	if (meta) k = object_getClass(k);
	SEL sl = sel_registerName(sel); Method m = class_getInstanceMethod(k, sl); if (!m) { fprintf(stderr, "mbtrace: no method %s %s\n", cls, sel); return; }
	*o = method_getImplementation(m);
	if (!class_addMethod(k, sl, n, method_getTypeEncoding(m))) method_setImplementation(m, n);   /* own method on this class, not the inherited one */
}
__attribute__((constructor)) static void init(void)
{
	hook("NSMenuBarImpl", "viewDidLayout", NO, (IMP)t_layout, &o_layout);
	hook("NSMenuBarPresentationInstance", "update", YES, (IMP)t_update, &o_update);
	hook("NSCGSSpace", "setMenuBarSettings:globalSettings:", YES, (IMP)t_set, &o_set);
	hook("CAContext", "setLayer:", NO, (IMP)t_setlayer, &o_setlayer);
	hook("NSCGSWindow", "_createContextAsynchronously", NO, (IMP)t_async, &o_async);
	hook("NSApplication", "sendEvent:", NO, (IMP)t_send, &o_send);
	hook("NSMenuBarImpl", "_viewAtPoint:", NO, (IMP)t_vap, &o_vap);
	fprintf(stderr, "mbtrace: hooked\n");
}
