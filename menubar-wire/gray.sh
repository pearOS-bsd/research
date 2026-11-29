cd /tmp/grays
for v in 191 193 195 197 199 105 115 125 060; do
  osascript -e "tell application \"System Events\" to tell every desktop to set picture to POSIX file \"/tmp/grays/g$v.png\"" >/dev/null 2>&1
  sleep 2
  screencapture -x -R0,0,1280,30 /tmp/grays/bar$v.png
done
echo done
