/* fmtlog: injected into the real ControlCenter (Mac VM, SIP off): logs every date format template and format that NSDateFormatter gets, the string it makes for the
 * menu-bar clock, and the preference reads of com.apple.menuextra.clock, to /tmp/fmtlog.txt.  Build: clang -fobjc-arc -dynamiclib -o fmtlog.dylib fmtlog.m -framework Foundation */
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static IMP o_tpl, o_fmt, o_str;
static void L(NSString *s) { FILE *f = fopen("/tmp/fmtlog.txt", "a"); if (f) { fprintf(f, "%s\n", [s UTF8String]); fclose(f); } }
static void t_tpl(NSDateFormatter *s, SEL c, NSString *t) { ((void (*)(id, SEL, id))o_tpl)(s, c, t); L([NSString stringWithFormat: @"template %@ -> format %@ (locale %@)", t, s.dateFormat, s.locale.localeIdentifier]); }
static void t_fmt(NSDateFormatter *s, SEL c, NSString *t) { ((void (*)(id, SEL, id))o_fmt)(s, c, t); L([NSString stringWithFormat: @"format %@", t]); }
static NSString *t_str(NSDateFormatter *s, SEL c, NSDate *d) { NSString *r = ((id (*)(id, SEL, id))o_str)(s, c, d); static NSString *last; if (![r isEqual: last]) { last = r; L([NSString stringWithFormat: @"string [%@] format %@", r, s.dateFormat]); } return r; }
__attribute__((constructor)) static void init(void)
{
	Class k = [NSDateFormatter class];
	o_tpl = method_setImplementation(class_getInstanceMethod(k, @selector(setLocalizedDateFormatFromTemplate:)), (IMP)t_tpl);
	o_fmt = method_setImplementation(class_getInstanceMethod(k, @selector(setDateFormat:)), (IMP)t_fmt);
	o_str = method_setImplementation(class_getInstanceMethod(k, @selector(stringFromDate:)), (IMP)t_str);
	L(@"fmtlog loaded");
}
