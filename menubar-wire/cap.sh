cd /tmp
clang -o click click.c -framework ApplicationServices 2>&1 | grep error
osascript -e 'tell application "System Events" to tell every desktop to set picture to POSIX file "/tmp/grays/g120.png"' >/dev/null 2>&1
osascript -e 'tell application "Finder" to activate' >/dev/null 2>&1
sleep 2
screencapture -x -R0,0,1280,30 /tmp/cap_closed.png
./click 130 15 >/dev/null 2>&1 || true
sleep 1.5
screencapture -x -R0,0,1280,30 /tmp/cap_open.png
osascript -e 'tell application "System Events" to key code 53' >/dev/null 2>&1
echo ok
