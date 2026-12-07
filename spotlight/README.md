# Spotlight of macOS 26.7.2 (Mac VM, 1280 x 800)

Measured from screen captures (`screencapture` after Command-Space, then typing "cal"):

* **Empty:** a capsule of glass 640 wide and 56 high.
  * Left edge at x 320 (centred); top at y 112, which is 14 % of the screen height.
  * Magnifier at the left (x 341..358).
  * Placeholder "Spotlight Search" from x 380, grey (luma 168 over the dark glass), about 22 pt.
* **With results:** the glass is 467 high.
  * A thin line under the search row (y 168).
  * Rows on a pitch of 57, seven of them visible.
  * The chosen row is a light rounded rectangle 11 from each side, radius about 12.
  * Icon 32 points at x 340; title at x 391 (15 pt); grey subtitle under it.
  * A scroll bar at the right.
  * The inline completion ("calculator — Open") and an icon at the right of the search row.
* **Process:** `/System/Library/CoreServices/Spotlight.app` (pid of "Spotlight"). The first use shows an onboarding sheet ("Browse More Locations", Continue).

pearOS: `apps/spotlight-cocoa` draws the same window with the Mac's AppKit (`NSGlassEffectView`, an `NSTextField`, the rows drawn by a view). On the Mac VM in place of Apple's it matches the geometry of the capture.

Not done:
* the inline completion and the right-hand icon;
* the scroll bar and more than seven rows;
* the onboarding;
* Spotlight's index: the results are the applications in LaunchServices' search paths and files of the home folder.

## Rim and shadow of the capsule (Mac VM 26.7.2, 2026-12-07, Light and Dark)

Profiles taken at x = 700 (a straight part of the 56 pt capsule, glass rows 112..167) from `screencapture` after Command-Space, minus the same picture without Spotlight (the wallpaper is identical):

| | Light | Dark |
|---|---|---|
| glass fill, row 114..165 | (228, 223, 226) over a (149, 149, 157) picture | (69, 66, 69) |
| ring 1: one row just OUTSIDE the glass (rows 111 and 168) | black, alpha 0.30 | black, alpha 0.87 |
| ring 2: the glass' first row (rows 112 and 167) | white, alpha ~0.78 (249 over 228) | white, alpha ~0.39 (141 over 69) |
| (what pearOS draws for ring 1 / 2 / 3: the window server's glass shader darkens the first two glass rows) | 0.98 / 0.90 | 0.69 / 0.12 |
| ring 3: the second glass row (113 and 166) | white, alpha ~0.17 | white, alpha ~0.05 |
| shadow below the bottom edge (darkening as a share of the picture, rows 169, 175, 180, 185, 190) | 0.15, 0.083, 0.035, 0.01, 0 | 0.19, 0.098, 0.042, 0.015, 0 |
| shadow above the top edge (rows 110, 107, 104) | 0.06, 0.034, 0.02 | same within 0.01 |

That is a Gaussian of sigma 7 to 8 pt of a capsule moved about 4 pt down (peak 0.25 Light, 0.30 Dark), with the rings drawn above it.  Final check on the GPU VM in Dark, rows 111 / 112 / 167 / 168 at x 700: 18 / 141 / 141 / 16 against the Mac's 20 / 141 / 144 / 17; shadow row 169: 121 against 115.  Captures: `~/.pear/glass/desktop/mac/{light,dark}-{desktop,window,spot}.png` on the laptop.

`apps/spotlight-cocoa`: the rings are `SPRim` (above the glass); the shadow is `SPShadow`, a view of its own BELOW the glass holding a bitmap with the capsule's shape cut out (a layer shadow on the panel moved the capsule: `ca_scene.c` extension block).  The window server's glass shader already adds a symmetrical shadow of about 0.08 (it uses the default offset), so the view adds only what is missing (sigma 7, 6 pt down, peak 0.09 Light / 0.17 Dark).
