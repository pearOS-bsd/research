/* uvdump: asks a URL for _NSURLVolumeIDKey (which connects CarbonCore to coreservicesd and maps the shared "universe"), then writes every VM region
 * that is not an image or malloc zone and lies at or above 0x100000000 to <out>.<address>, to see the universe coreservicesd shares.
 * Build on a Mac: clang -fobjc-arc -o uvdump uvdump.m -framework Foundation */
#import <Foundation/Foundation.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>
int main(int argc, char **argv)
{
	if (argc < 3) { fprintf(stderr, "usage: uvdump path out\n"); return 2; }
	NSURL *u = [NSURL fileURLWithPath: @(argv[1])]; id v = nil; NSError *e = nil;
	BOOL ok = [u getResourceValue: &v forKey: @"_NSURLVolumeIDKey" error: &e];
	printf("%d %s\n", ok, [[v description] UTF8String]);
	mach_vm_address_t a = 0x100000000ULL; mach_vm_size_t sz; vm_region_basic_info_data_64_t bi; mach_msg_type_number_t n; mach_port_t on;
	for (;;) {
		n = VM_REGION_BASIC_INFO_COUNT_64;
		if (mach_vm_region(mach_task_self(), &a, &sz, VM_REGION_BASIC_INFO_64, (vm_region_info_t)&bi, &n, &on) != KERN_SUCCESS) break;
		if (a >= 0x7ff000000000ULL) break;
		printf("region %#llx size %#llx prot %d shared %d\n", a, sz, bi.protection, bi.shared);
		if (bi.shared && (bi.protection & VM_PROT_READ) && sz <= 0x4000000) {
			char name[512]; snprintf(name, sizeof name, "%s.%llx", argv[2], a);
			FILE *f = fopen(name, "w"); if (f) { fwrite((void *)a, 1, sz, f); fclose(f); }
		}
		a += sz;
	}
	return 0;
}
