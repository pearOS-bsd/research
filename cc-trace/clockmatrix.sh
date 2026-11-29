#!/bin/sh
# On the Mac VM with fmtlog.dylib in the real ControlCenter: every clock setting in turn; for each, the formats/strings ControlCenter made and the clock window (frame + image /tmp/clk-<name>.png)
D=com.apple.menuextra.clock
reset() { defaults delete $D ShowSeconds 2>/dev/null; defaults write $D ShowAMPM -bool true; defaults write $D ShowDate -int 0; defaults write $D ShowDayOfWeek -bool true; defaults delete $D IsAnalog 2>/dev/null; defaults delete $D FlashDateSeparators 2>/dev/null; defaults delete -g AppleICUForce24HourTime 2>/dev/null; }
run() { name=$1; shift; reset; sleep 1; : > /tmp/fmtlog.txt; for c in "$@"; do eval "$c"; done; sleep 3; echo "== $name: $*"; grep -E "^string|^format|^template" /tmp/fmtlog.txt | grep -v "dd/MM/y" | sort -u | head -8; sh $HOME/sbt/clockshot.sh /tmp/clk-$name.png | sed 's/.*Width = \([0-9]*\);.*X = \([0-9]*\);.*/   window width \1 x \2/'; }
run default
run seconds "defaults write $D ShowSeconds -bool true"
run nodow "defaults write $D ShowDayOfWeek -bool false"
run datealways "defaults write $D ShowDate -int 1"
run datenever "defaults write $D ShowDate -int 2"
run h12 "defaults write -g AppleICUForce24HourTime -bool false"
run h12noampm "defaults write -g AppleICUForce24HourTime -bool false" "defaults write $D ShowAMPM -bool false"
run h24 "defaults write -g AppleICUForce24HourTime -bool true"
run analog "defaults write $D IsAnalog -bool true"
run flash "defaults write $D FlashDateSeparators -bool true"
reset
