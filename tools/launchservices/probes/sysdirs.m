/* sysdirs: the sysdir search paths of the directories and domains LaunchServices seeds from (kDirectories x domains 8, 2, 1, 0x40, 0x1000). Build on a Mac: clang -fobjc-arc -o sysdirs sysdirs.m -framework Foundation */
#import <Foundation/Foundation.h>
#include <sysdir.h>
int main(void)
{
	int dirs[] = { 10, 1, 3, 5 }, doms[] = { 8, 2, 1, 4, 0x40, 0x1000 };
	for (int d = 0; d < 6; d++) for (int i = 0; i < 4; i++) {
		char p[1024]; sysdir_search_path_enumeration_state s = sysdir_start_search_path_enumeration((sysdir_search_path_directory_t)dirs[i], (sysdir_search_path_domain_mask_t)doms[d]);
		while ((s = sysdir_get_next_search_path_enumeration(s, p)) != 0) printf("domain %#x dir %d: %s\n", doms[d], dirs[i], p);
	}
	return 0;
}
