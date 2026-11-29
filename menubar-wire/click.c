/* click: posts a left click at x y (global, top-left origin) with CGEventPost.  Build on a Mac: clang -o click click.c -framework ApplicationServices */
#include <ApplicationServices/ApplicationServices.h>
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv)
{
	CGPoint p = { atof(argv[1]), atof(argv[2]) };
	CGEventRef d = CGEventCreateMouseEvent(NULL, kCGEventLeftMouseDown, p, kCGMouseButtonLeft), u = CGEventCreateMouseEvent(NULL, kCGEventLeftMouseUp, p, kCGMouseButtonLeft);
	CGEventPost(kCGHIDEventTap, d); usleep(150000); CGEventPost(kCGHIDEventTap, u);
	return 0;
}
