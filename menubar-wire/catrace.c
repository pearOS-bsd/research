/* catrace: logs the CoreAnimation commit messages of a process (mach_msg with ids 0x9c42..0x9c45: the context id is the second word of the body) to
 * $TMPDIR/catrace-<pid>.txt: id, size, descriptors, context, the first bytes of an inline stream.  Compares the commits of a Mac with pearOS's.
 * Build on a Mac: clang -dynamiclib -arch x86_64 -o catrace.dylib catrace.c */
#include <mach/mach.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static void note(const mach_msg_header_t *h, int kr)
{
	if (h->msgh_id < 0x9c42 || h->msgh_id > 0x9c45) return;
	const uint8_t *m = (const uint8_t *)h; size_t st = sizeof *h; uint32_t nd = 0, oolsz = 0;
	if (h->msgh_bits & MACH_MSGH_BITS_COMPLEX) { nd = *(const uint32_t *)(m + st); st += 4;
		for (uint32_t i = 0; i < nd; i++) { if (m[st + 11] == MACH_MSG_OOL_DESCRIPTOR) { oolsz += *(const uint32_t *)(m + st + 12); st += 16; } else st += 12; } }
	uint32_t ctx = st + 8 <= h->msgh_size ? *(const uint32_t *)(m + st + 4) : 0;
	char path[1024]; const char *td = getenv("TMPDIR"); snprintf(path, sizeof path, "%s/catrace-%d.txt", td ? td : "/tmp", getpid());
	FILE *f = fopen(path, "a"); if (!f) return;
	fprintf(f, "%#x size %u desc %u ool %u ctx %u kr %#x\n", h->msgh_id, h->msgh_size, nd, oolsz, ctx, kr);
	if (kr != 0 && (h->msgh_bits & MACH_MSGH_BITS_COMPLEX)) {		/* every descriptor of a message that failed */
		size_t q = sizeof *h + 4;
		for (uint32_t i = 0; i < nd; i++) {
			const mach_msg_ool_descriptor_t *o = (const void *)(m + q);
			if (m[q + 11] == MACH_MSG_OOL_DESCRIPTOR || m[q + 11] == MACH_MSG_OOL_VOLATILE_DESCRIPTOR) { fprintf(f, "  %u: ool type %u addr %p size %u copy %u dealloc %u\n", i, m[q + 11], o->address, o->size, o->copy, o->deallocate); q += 16; }
			else { const mach_msg_port_descriptor_t *pd = (const void *)(m + q); fprintf(f, "  %u: type %u name %#x disposition %u\n", i, m[q + 11], pd->name, pd->disposition); q += 12; }
		}
	}
	fclose(f);
}
static mach_msg_return_t my_msg(mach_msg_header_t *msg, mach_msg_option_t opt, mach_msg_size_t ss, mach_msg_size_t rs, mach_port_name_t rn, mach_msg_timeout_t t, mach_port_name_t n)
{ mach_msg_header_t copy = *msg; uint8_t keep[4096]; size_t k = ss < sizeof keep ? ss : sizeof keep; if (opt & MACH_SEND_MSG) memcpy(keep, msg, k);
  mach_msg_return_t kr = mach_msg(msg, opt, ss, rs, rn, t, n); (void)copy; if (opt & MACH_SEND_MSG) note((const mach_msg_header_t *)keep, kr); return kr; }
__attribute__((used)) static struct { const void *r, *p; } ip __attribute__((section("__DATA,__interpose"))) = { (const void *)my_msg, (const void *)mach_msg };
