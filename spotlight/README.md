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
