/* anafit APPLE.png HOUR MIN: fits the analog clock face of the menu bar: draws it with CoreGraphics as CCStatusBar.m does (ring, two hands) for a grid of parameters and
 * prints the ones closest to the real one's alpha.  clang -fobjc-arc -o anafit anafit.m -framework Cocoa */
#import <Cocoa/Cocoa.h>
static double err(const uint8_t *ref, double cx, double cy, double r, double rw, double px, double py, double ml, double hl, double hw, double ink, int hh, int mm)
{
	CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB(); CGContextRef c = CGBitmapContextCreate(NULL, 44, 30, 8, 44 * 4, cs, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little); CGColorSpaceRelease(cs);
	double h = 30, ma = mm / 60.0 * 2 * M_PI, ha = ((hh % 12) + mm / 60.0) / 12.0 * 2 * M_PI;
	CGContextSetGrayStrokeColor(c, 1, ink); CGContextSetLineWidth(c, rw); CGContextStrokeEllipseInRect(c, CGRectMake(cx - r, h - cy - r, 2 * r, 2 * r));
	CGContextSetLineWidth(c, hw); CGContextMoveToPoint(c, px, h - py); CGContextAddLineToPoint(c, px + ml * sin(ma), h - py + ml * cos(ma));
	CGContextMoveToPoint(c, px, h - py); CGContextAddLineToPoint(c, px + hl * sin(ha), h - py + hl * cos(ha)); CGContextStrokePath(c);
	const uint8_t *p = CGBitmapContextGetData(c); double e = 0;
	for (int i = 0; i < 44 * 30; i++) { double d = (double)p[i * 4 + 3] - ref[i]; e += d * d; }
	CGContextRelease(c); return e;
}
int main(int argc, char **argv)
{
	@autoreleasepool {
		NSBitmapImageRep *r = [NSBitmapImageRep imageRepWithData: [NSData dataWithContentsOfFile: @(argv[1])]]; int hh = atoi(argv[2]), mm = atoi(argv[3]);
		uint8_t ref[44 * 30]; for (int y = 0; y < 30; y++) for (int x = 0; x < 44; x++) { NSUInteger px[4]; [r getPixel: px atX: x y: y]; ref[y * 44 + x] = (uint8_t)px[3]; }
		double best = 1e18, b[10] = { 0 };
		for (double cx = 16.5; cx <= 17.51; cx += 0.25) for (double cy = 14.5; cy <= 15.51; cy += 0.25) for (double rr = 8.0; rr <= 9.01; rr += 0.125) for (double rw = 1.0; rw <= 1.81; rw += 0.1) {
			double e = err(ref, cx, cy, rr, rw, cx, cy, 4.5, 3, 1.0, 0.886, hh, mm); if (e < best) { best = e; b[0] = cx; b[1] = cy; b[2] = rr; b[3] = rw; } }
		for (double px = b[0] - 1.5; px <= b[0] + 1.01; px += 0.25) for (double py = b[1] - 1.5; py <= b[1] + 1.01; py += 0.25) for (double ml = 3.5; ml <= 6.51; ml += 0.5) for (double hl = 2; hl <= 4.51; hl += 0.5) for (double hw = 0.8; hw <= 1.81; hw += 0.2) for (double ink = 0.8; ink <= 0.951; ink += 0.05) {
			double e = err(ref, b[0], b[1], b[2], b[3], px, py, ml, hl, hw, ink, hh, mm); if (e < best) { best = e; b[4] = px; b[5] = py; b[6] = ml; b[7] = hl; b[8] = hw; b[9] = ink; } }
		printf("rms %.2f  ring %.2f,%.2f r %.3f w %.2f  hands from %.2f,%.2f minute %.1f hour %.1f width %.1f ink %.2f\n", sqrt(best / (44 * 30)), b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9]);
	}
	return 0;
}
