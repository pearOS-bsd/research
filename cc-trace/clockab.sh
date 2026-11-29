#!/bin/sh
# On the Mac VM: for each clock setting, the real ControlCenter and ours one after the other (same minute): /tmp/ab-apple-<name>.png and /tmp/ab-ours-<name>.png
D=com.apple.menuextra.clock; N=$HOME/sbt/postnote; U=$(id -u)
apple() { launchctl bootout gui/$U/com.pearos.controlcenter 2>/dev/null; sleep 1; launchctl enable gui/$U/com.apple.controlcenter; launchctl bootstrap gui/$U /System/Library/LaunchAgents/com.apple.controlcenter.plist 2>/dev/null; launchctl kickstart gui/$U/com.apple.controlcenter 2>/dev/null; sleep 5; }
ours() { launchctl bootout gui/$U/com.apple.controlcenter 2>/dev/null; sleep 1; launchctl bootstrap gui/$U $HOME/Library/LaunchAgents/com.pearos.controlcenter.plist 2>/dev/null; sleep 5; }
reset() { defaults delete $D ShowSeconds 2>/dev/null; defaults write $D ShowAMPM -bool true; defaults write $D ShowDate -int 0; defaults write $D ShowDayOfWeek -bool true; defaults delete $D IsAnalog 2>/dev/null; defaults delete -g AppleICUForce12HourTime 2>/dev/null; }
set_() { reset; case $1 in nodow) defaults write $D ShowDayOfWeek -bool false;; datenever) defaults write $D ShowDate -int 2;; h12ampm) defaults write -g AppleICUForce12HourTime -bool true;; h12noampm) defaults write -g AppleICUForce12HourTime -bool true; defaults write $D ShowAMPM -bool false;; analog) defaults write $D IsAnalog -bool true;; esac; $N AppleTimePreferencesChangedNotification; }
for s in default nodow datenever h12ampm h12noampm analog; do
	set_ $s; apple; sh $HOME/sbt/clockshot.sh /tmp/ab-apple-$s.png >/dev/null; a=$(date +%M)
	ours; sh $HOME/sbt/clockshot.sh /tmp/ab-ours-$s.png >/dev/null; echo "$s minute $a $(date +%M)"
done
reset; $N AppleTimePreferencesChangedNotification
