#!/bin/bash
# guest-partb-1.sh — runs INSIDE the Fedora VM as user gamer (sudo where needed).
# 1) Epic's Fedora EAC v2 kernel args, 2) stock FEX + x86-64 RootFS (signature-checked),
# 3) build StonkGuy/FEX eac-2611.1 (pinned tarballs), 4) register it as the x86/x86-64 binfmt interpreter.
# Nothing here touches Easy Anti-Cheat itself.
set -euo pipefail
DL=~/dl

echo "== dnf parallel downloads"
grep -q '^max_parallel_downloads' /etc/dnf/dnf.conf || echo 'max_parallel_downloads=10' | sudo tee -a /etc/dnf/dnf.conf >/dev/null

echo "== kernel args from Epic's Fedora guide (intel_iommu is x86-only, omitted on arm64)"
sudo grubby --update-kernel=ALL --args="lockdown=integrity iommu.passthrough=0 sysctl.kernel.kexec_load_disabled=1"
sudo grubby --info=DEFAULT | grep -E '^args'

echo "== verify RootFS RPM signature (Fedora key)"
rm -rf /tmp/kdb && mkdir /tmp/kdb
rpmkeys --dbpath /tmp/kdb --import /usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-$(uname -m)
rpmkeys --dbpath /tmp/kdb -K "$DL"/fex-emu-rootfs-fedora-*.rpm | tee /dev/stderr | grep -q 'digests signatures OK'

echo "== install stock FEX, RootFS, tools, minimal build deps"
sudo dnf5 -y install fex-emu fex-emu-thunks fex-emu-utils "$DL"/fex-emu-rootfs-fedora-*.rpm \
  nasm openssl-devel mesa-vulkan-drivers vulkan-tools squashfs-tools

echo "== unpack StonkGuy/FEX eac-2611.1 + pinned submodules"
rm -rf ~/src/FEX && mkdir -p ~/src/FEX
tar xzf "$DL"/fex-src/FEX-ca1beb46.tar.gz -C ~/src/FEX --strip-components=1
cd ~/src/FEX
while read -r path type sha url; do
  name=${path//\//_}
  dest=$path
  [[ $path == dependencies/zycore ]] && dest=External/zydis/dependencies/zycore
  [[ $path == External/Catch2 || $path == External/tracy ]] && continue
  mkdir -p "$dest"
  tar xzf "$DL/fex-src/$name.tar.gz" -C "$dest" --strip-components=1
  echo "  $dest @ ${sha:0:12}"
done < "$DL"/fex-src/submodules.txt

echo "== build (Release, same flags as the POC's build-fex.sh)"
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
  -DBUILD_TESTING=OFF -DBUILD_THUNKS=OFF -DBUILD_FEXCONFIG=OFF -DENABLE_LTO=OFF -DENABLE_ASSERTIONS=OFF -DTUNE_CPU=native \
  -DCMAKE_CXX_SCAN_FOR_MODULES=OFF
cmake --build build -j "$(nproc)"
ls -l build/Bin/

echo "PARTB1_DONE"
