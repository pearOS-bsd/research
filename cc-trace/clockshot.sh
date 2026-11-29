#!/bin/sh
# On the Mac VM: the window of the menu-bar clock (CGWindowList: owner Control Center, name Clock) as an image: clockshot.sh OUT.png -> prints its frame
F=$(/tmp/wl2 | grep "| Clock |" | head -1)
echo "$F"
W=$(echo "$F" | awk '{print $1}')
[ -n "$W" ] && screencapture -x -o -l"$W" "$1"
