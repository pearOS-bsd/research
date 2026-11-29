#!/bin/sh
# Copy the local SkyLight, WindowServer and Metal trees to the FreeBSD lab VM (/root/cur) and rebuild WindowServer there.
K="-i $HOME/fbsd-vm/id_ed25519 -o IdentitiesOnly=yes"
for r in SkyLight WindowServer Metal; do
	(cd "$HOME/pearOS" && tar cf - --exclude .git --exclude '*.o' "$r") | ssh -p 2222 $K root@localhost "cd /root/cur && tar xf -"
done
ssh -p 2222 $K root@localhost 'cd /root/cur/WindowServer && rm -f WindowServer && gmake SKYLIGHT=../SkyLight METAL=../Metal WindowServer 2>&1 | grep -E "error|warning: unused" | head -20; ls -la WindowServer | cut -c1-80'
