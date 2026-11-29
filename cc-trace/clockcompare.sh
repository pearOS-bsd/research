#!/bin/sh
# On the Mac VM: every clock setting in turn with whichever ControlCenter runs; saves the clock window as /tmp/<prefix>-clk-<name>.png and prints its width.  clockcompare.sh PREFIX
P=${1:-ours}; D=com.apple.menuextra.clock; N=$HOME/sbt/postnote
reset() { defaults delete $D ShowSeconds 2>/dev/null; defaults write $D ShowAMPM -bool true; defaults write $D ShowDate -int 0; defaults write $D ShowDayOfWeek -bool true; defaults delete $D IsAnalog 2>/dev/null; defaults delete $D FlashDateSeparators 2>/dev/null; defaults delete -g AppleICUForce24HourTime 2>/dev/null; defaults delete -g AppleICUForce12HourTime 2>/dev/null; $N AppleTimePreferencesChangedNotification; }
run() { name=$1; shift; reset; sleep 2; for c in "$@"; do eval "$c"; done; sleep 3; printf "%-12s " $name; sh $HOME/sbt/clockshot.sh /tmp/$P-clk-$name.png | sed 's/.*Width = \([0-9]*\);.*/width \1/'; }
run default
run seconds "defaults write $D ShowSeconds -bool true"
run nodow "defaults write $D ShowDayOfWeek -bool false"
run datenever "defaults write $D ShowDate -int 2"
run h12ampm "defaults write -g AppleICUForce12HourTime -bool true" "$N AppleTimePreferencesChangedNotification"
run h12noampm "defaults write -g AppleICUForce12HourTime -bool true" "defaults write $D ShowAMPM -bool false" "$N AppleTimePreferencesChangedNotification"
run analog "defaults write $D IsAnalog -bool true"
reset
