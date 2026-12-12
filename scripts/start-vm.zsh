#!/bin/zsh
# start-vm.zsh — Fedora 45 aarch64 VM on Apple Silicon (HVF, no nested virt needed)
# Secure Boot: Fedora edk2 "qemuvars" firmware + uefi-vars device (MS certs enrolled)
# TPM 2.0: swtpm (honest software TPM, local-CA EK cert — nothing disguised)
# IOMMU: emulated SMMUv3
# ppi=off: the TPM PPI RAM page is 1 KiB, HVF maps only 16 KiB pages (HV_BAD_ARGUMENT)
# kernel-irqchip=off: with QEMU 11's HVF hardware vGIC, MSIs via GICv2m never reached virtio-gpu (fences hung,
#   Xorg stuck); QEMU's emulated GICv3 delivers them. MACHINE_EXTRA= (empty) brings the vGIC back.
#   DISPLAY_MODE=cocoa ./start-vm.zsh   — with a window (default: headless, SSH on 127.0.0.1:2222)
#   MEM=16G SMP=8 XRES=1600 YRES=900   — overrides
set -e
B=~/VMs/fn-eac
FW=$B/dl/edk2-extract/usr/share/edk2/aarch64
[[ -f $B/vm/vars.json ]] || cp $FW/vars.secboot.json $B/vm/vars.json

if ! pgrep -qf "swtpm socket.*$B/tpm"; then
  rm -f $B/tpm/swtpm-sock
  swtpm socket --tpm2 --tpmstate dir=$B/tpm \
    --ctrl type=unixio,path=$B/tpm/swtpm-sock \
    --log file=$B/tpm/swtpm.log,level=2 --daemon
  for i in {1..50}; do [[ -S $B/tpm/swtpm-sock ]] && break; sleep 0.1; done
fi

exec qemu-system-aarch64 \
  -name fn-eac \
  -machine virt,accel=hvf,iommu=smmuv3${MACHINE_EXTRA-,kernel-irqchip=off} \
  -cpu host -smp ${SMP:-6} -m ${MEM:-12G} \
  -bios $FW/QEMU_EFI.qemuvars.fd \
  -device uefi-vars-sysbus,jsonfile=$B/vm/vars.json \
  -chardev socket,id=chrtpm,path=$B/tpm/swtpm-sock \
  -tpmdev emulator,id=tpm0,chardev=chrtpm \
  -device tpm-tis-device,tpmdev=tpm0,ppi=off \
  -drive if=none,id=disk0,file=$B/vm/disk.qcow2,format=qcow2,discard=unmap \
  -device virtio-blk-pci,drive=disk0,bootindex=1 \
  -drive if=none,id=seed,file=$B/vm/seed.iso,format=raw,readonly=on \
  -device virtio-blk-pci,drive=seed \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 \
  -device virtio-net-pci,netdev=n0 \
  -device virtio-gpu-pci,xres=${XRES:-1600},yres=${YRES:-900} \
  -device qemu-xhci -device usb-kbd -device usb-tablet \
  -display ${DISPLAY_MODE:-none} \
  -serial file:$B/vm/serial.log \
  -qmp unix:$B/vm/qmp.sock,server,nowait \
  ${=QEMU_EXTRA}
