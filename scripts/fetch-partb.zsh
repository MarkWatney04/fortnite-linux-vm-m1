#!/bin/zsh
# Part B downloads on the Mac over Wi-Fi (en0); copied into the VM afterwards.
B=~/VMs/fn-eac
mkdir -p $B/dl/fex-src/tar $B/dl/fedora-rpms $B/dl/epic
# 1) FEX eac-2611.1 + pinned submodules (codeload tarballs, pinned by commit SHA)
(
  cd $B/dl/fex-src/tar
  curl -s --interface en0 -L --retry 5 -o FEX-ca1beb46.tar.gz https://codeload.github.com/StonkGuy/FEX/tar.gz/ca1beb465ff625fc1cf223918a9b03af537a0f4a &
  while read -r sm kind sha url; do
    repo=${${url%.git}#https://github.com/}
    name=${sm//\//_}
    curl -s --interface en0 -L --retry 5 -o "$name.tar.gz" "https://codeload.github.com/$repo/tar.gz/$sha" &
  done < <(grep -vE '^External/(Catch2|tracy) ' $B/dl/fex-src/submodules.txt)
  wait
  echo "FEX_SRC_DONE"; ls -l
) &
# 2) x86-64 RootFS for FEX (Fedora 45 package)
( cd $B/dl/fedora-rpms && $B/scripts/pget.sh 'https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/aarch64/os/Packages/f/fex-emu-rootfs-fedora-45%5e20260920.n.0-2.fc45.noarch.rpm' fex-emu-rootfs-fedora-45^20260920.n.0-2.fc45.noarch.rpm 8 && echo ROOTFS_DONE ) &
# 3) Epic Games Launcher Preview (official CDN)
( cd $B/dl/epic && $B/scripts/pget.sh 'https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/0.134.0%2Bgbf12404/Linux/EpicGamesLauncher-x86_64.AppImage?launcherfilename=EpicGamesLauncher-x86_64.AppImage' EpicGamesLauncher-x86_64.AppImage 8 && echo EPIC_DONE ) &
wait
echo ALL_PARTB_DL_DONE
