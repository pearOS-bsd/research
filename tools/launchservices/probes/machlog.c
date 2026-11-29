/* machlog: injected, logs every mach_msg the process sends with a reply (id, size, bits, descriptors) and the reply (id, size, the return code word), to stderr:
 * the wire of a MIG service seen from its client.  clang -dynamiclib -o machlog.dylib machlog.c */
#include <mach/mach.h>
#include <stdio.h>
#include <string.h>
static mach_msg_return_t my_msg(mach_msg_header_t *m, mach_msg_option_t o, mach_msg_size_t ss, mach_msg_size_t rs, mach_port_name_t rn, mach_msg_timeout_t t, mach_port_name_t n)
{
	int id = m->msgh_id; unsigned sz = m->msgh_size, bits = m->msgh_bits; unsigned char head[96]; size_t k = ss < sizeof head ? ss : sizeof head; if (o & MACH_SEND_MSG) memcpy(head, m, k);
	mach_msg_return_t r = mach_msg(m, o, ss, rs, rn, t, n);
	if ((o & MACH_SEND_MSG) && (o & MACH_RCV_MSG) && id < 0x40000000) {
		fprintf(stderr, "machlog: send id %d size %u bits %#x ->", id, sz, bits); for (size_t i = 24; i < k; i++) fprintf(stderr, " %02x", head[i]);
		fprintf(stderr, "\nmachlog:   kr %#x reply id %d size %u", r, m->msgh_id, m->msgh_size);
		if (r == 0) { const unsigned char *q = (const unsigned char *)m; for (unsigned i = 24; i < m->msgh_size && i < 120; i++) fprintf(stderr, " %02x", q[i]); }
		fprintf(stderr, "\n");
	}
	return r;
}
__attribute__((used)) static struct { const void *r, *p; } ip __attribute__((section("__DATA,__interpose"))) = { (const void *)my_msg, (const void *)mach_msg };
