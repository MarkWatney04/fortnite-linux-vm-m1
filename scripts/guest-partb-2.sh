#!/bin/bash
# guest-partb-2.sh — runs INSIDE the Fedora VM as gamer. Makes the patched FEX (StonkGuy eac-2611.1) the only
# x86/x86-64 binfmt handler, prepares the desktop session and unpacks the Epic Games Launcher Preview.
# Nothing here touches Easy Anti-Cheat.
set -euo pipefail

echo "== install patched FEX into /opt/fex-eac/bin (FEX starts the FEXServer that sits next to it)"
sudo install -d /opt/fex-eac/bin
for b in FEX FEXServer FEXBash FEXGetConfig FEXpidof FEXOfflineCompiler; do
  sudo install -m755 ~/src/FEX/build/Bin/$b /opt/fex-eac/bin/$b
done
sudo ln -sf FEX /opt/fex-eac/bin/FEXInterpreter
# this build looks for data in /usr/local/share/fex-emu and <bindir>/../share/fex-emu; Fedora's RootFS/thunks live in
# /usr/share/fex-emu. Without muvm nobody passes the RootFS, so set it in the global config (used by root too).
sudo install -d /usr/local/share /opt/fex-eac/share
sudo ln -sfn /usr/share/fex-emu /usr/local/share/fex-emu
sudo ln -sfn /usr/share/fex-emu /opt/fex-eac/share/fex-emu
printf '%s\n' '{' '  "Config": {' '    "RootFS": "/usr/share/fex-emu/RootFS/default.erofs"' '  }' '}' | sudo tee /usr/share/fex-emu/Config.json >/dev/null

echo "== binfmt: patched FEX for x86/x86-64; mask qemu-user-static's x86 handlers (registered later, they would win)"
for f in FEX-x86 FEX-x86_64; do
  sed 's#:/usr/bin/FEX:#:/opt/fex-eac/bin/FEX:#' /usr/lib/binfmt.d/$f.conf | sudo tee /etc/binfmt.d/$f.conf >/dev/null
done
for q in qemu-x86_64-static qemu-i386-static qemu-i486-static; do sudo ln -sf /dev/null /etc/binfmt.d/$q.conf; done
for e in FEX-x86 FEX-x86_64 qemu-x86_64 qemu-i386 qemu-i486; do
  if [ -e /proc/sys/fs/binfmt_misc/$e ]; then echo -1 | sudo tee /proc/sys/fs/binfmt_misc/$e >/dev/null; fi
done
sudo systemctl restart systemd-binfmt
echo "registered: $(ls /proc/sys/fs/binfmt_misc/ | grep -E 'FEX|x86|i386|i486' | tr '\n' ' ')"
grep -h interpreter /proc/sys/fs/binfmt_misc/FEX-x86_64

echo "== polkit: wheel acts without a password, same as the NOPASSWD sudo rule (gamer has no password)"
sudo tee /etc/polkit-1/rules.d/49-fn-eac-wheel.rules >/dev/null <<'EOF'
// fn-eac test VM: wheel members are not asked for a password (gamer has none; sudo is NOPASSWD too)
polkit.addRule(function(action, subject) {
    if (subject.isInGroup("wheel")) { return polkit.Result.YES; }
});
EOF

echo "== no screen locking (a locked session could not be unlocked: gamer has no password)"
mkdir -p ~/.config/autostart
for a in xfce4-screensaver light-locker; do printf '[Desktop Entry]\nHidden=true\n' > ~/.config/autostart/$a.desktop; done

echo "== unpack the Epic Games Launcher Preview AppImage natively (unsquashfs at the runtime's end, no FUSE)"
A=~/dl/epic/EpicGamesLauncher-x86_64.AppImage
chmod +x "$A"
OFF=$(python3 -I -c 'import struct,sys
h=open(sys.argv[1],"rb").read(64)
shoff=struct.unpack_from("<Q",h,0x28)[0]; shentsize,shnum=struct.unpack_from("<HH",h,0x3A)
print(shoff+shentsize*shnum)' "$A")
MAGIC=$(dd if="$A" bs=1 skip="$OFF" count=4 status=none)
echo "squashfs offset $OFF magic '$MAGIC'"
[ "$MAGIC" = "hsqs" ]
rm -rf ~/apps/epic && mkdir -p ~/apps
unsquashfs -q -n -no-xattrs -o "$OFF" -d ~/apps/epic "$A"
ls ~/apps/epic | head -20
od -An -tx1 -N 20 ~/apps/epic/AppRun 2>/dev/null | head -1 || true

echo "== menu entry (keeps the AppImage's own .desktop: name, icon, URL scheme)"
mkdir -p ~/.local/share/applications
D=$(ls ~/apps/epic/*.desktop | head -1)
sed -E "s#^Exec=[^ ]*#Exec=/home/gamer/apps/epic/AppRun#; s#^TryExec=.*##" "$D" > ~/.local/share/applications/epic-games-launcher.desktop
I=$(grep -m1 '^Icon=' "$D" | cut -d= -f2)
[ -n "$I" ] && for ext in png svg; do [ -f ~/apps/epic/$I.$ext ] && sed -i "s#^Icon=.*#Icon=/home/gamer/apps/epic/$I.$ext#" ~/.local/share/applications/epic-games-launcher.desktop; done
update-desktop-database ~/.local/share/applications 2>/dev/null || true
cat ~/.local/share/applications/epic-games-launcher.desktop

echo "== FEX smoke test (x86-64 uname from the Fedora RootFS, via binfmt)"
/opt/fex-eac/bin/FEX /usr/bin/uname -m
"$A" --appimage-version 2>&1 | head -2 || true

echo "PARTB2_DONE"
