/* errtrace: injected into a program, prints the call stack wherever an NSError / CFError with the code ERRTRACE_CODE (default -50) is made: finds the step of a
 * LaunchServices call that fails.  Build on a Mac: clang -fobjc-arc -dynamiclib -arch x86_64 -o errtrace.dylib errtrace.m -framework Foundation -framework Security */
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <execinfo.h>
static long want(void) { const char *e = getenv("ERRTRACE_CODE"); return e ? atol(e) : -50; }
static void stack(const char *what, long code)
{
	void *b[48]; int n = backtrace(b, 48); char **s = backtrace_symbols(b, n);
	fprintf(stderr, "errtrace: %s %ld\n", what, code); for (int i = 1; i < n; i++) fprintf(stderr, "  %s\n", s[i]); free(s);
}
static IMP o_init, o_grv;
static BOOL t_grv(id self, SEL c, id *v, NSString *k, unsigned long o, NSError **e) { BOOL r = ((BOOL (*)(id, SEL, id *, id, unsigned long, NSError **))o_grv)(self, c, v, k, o, e); if (getenv("ERRTRACE_GRV")) fprintf(stderr, "errtrace: getResourceValue %s -> %d %s\n", [k UTF8String], r, r && v && *v ? [[*v description] UTF8String] : (e && *e ? [[*e description] UTF8String] : "-")); return r; }
static id t_init(id self, SEL c, NSString *d, NSInteger code, NSDictionary *u) { if (code == want()) stack([[NSString stringWithFormat: @"NSError %@", d] UTF8String], code); return ((id (*)(id, SEL, id, NSInteger, id))o_init)(self, c, d, code, u); }
CFErrorRef my_CFErrorCreate(CFAllocatorRef a, CFErrorDomain d, CFIndex code, CFDictionaryRef u) { if (code == want()) stack("CFErrorCreate", code); return CFErrorCreate(a, d, code, u); }
extern Boolean SecTranslocateIsTranslocatedURL(CFURLRef path, bool *isTranslocated, CFErrorRef *error);
static Boolean my_IsTrans(CFURLRef path, bool *t, CFErrorRef *e) { Boolean r = SecTranslocateIsTranslocatedURL(path, t, e); fprintf(stderr, "errtrace: SecTranslocateIsTranslocatedURL(%s) -> %d translocated %d error %s\n", [[(__bridge NSURL *)path path] UTF8String], r, t ? *t : -1, e && *e ? [[(__bridge NSError *)*e description] UTF8String] : "-"); return r; }
__attribute__((used)) static struct { const void *r, *p; } ip[] __attribute__((section("__DATA,__interpose"))) = { { (const void *)my_CFErrorCreate, (const void *)CFErrorCreate }, { (const void *)my_IsTrans, (const void *)SecTranslocateIsTranslocatedURL } };
__attribute__((constructor)) static void init(void)
{
	Method m = class_getInstanceMethod([NSError class], @selector(initWithDomain:code:userInfo:)); o_init = method_setImplementation(m, (IMP)t_init);
	Class fs = NSClassFromString(@"FSNode"); Method g = fs ? class_getInstanceMethod(fs, sel_registerName("getResourceValue:forKey:options:error:")) : NULL; if (g) o_grv = method_setImplementation(g, (IMP)t_grv);
}
