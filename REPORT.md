# Fortnite on Apple Silicon through a Linux VM: Stage 1 result (2026-12-12)

**Result: Easy Anti-Cheat refuses the VM.** The official chain launched all the way to EAC on an M1 Pro. EAC's `linux64` module answered `208, 'Cannot run under Virtual Machine.'`. We stopped there. We did not try to hide the VM: no CPUID, SMBIOS or ACPI spoofing, and no patching of EAC or game binaries.

## Setup

| Part | Version / setting |
|---|---|
| Host | MacBook Pro M1 Pro, 32 GB, macOS 27.2 |
| Hypervisor | QEMU 11.1.4 (HVF), `-machine virt,iommu=smmuv3,kernel-irqchip=off`, 16 GB RAM, 8 vCPU |
| Firmware / security | edk2 aarch64 with Secure Boot on; swtpm 0.10.2 TPM 2.0 (`tpm-tis-device`, `ppi=off`) |
| Guest | Fedora 45 aarch64, kernel 7.2.11-300.fc45; lockdown=integrity, BPF LSM, kexec disabled, SMMUv3 DMA-FQ groups |
| x86-64 layer | FEX `eac-2611.1` (StonkGuy patches) through binfmt, Fedora x86-64 RootFS |
| Launcher | Epic Games Launcher Linux preview `P 0.134.0 (Fedora Linux 45)` (x86-64 Tauri app under FEX) |
| Runtime | GE-Proton11-14 (installed by the launcher), Wine 11.0 |
| Game | `++Fortnite+Release-44.00-CL-61384392-Windows` (31.8 GB, no HD textures) |

## Launch chain and where it stopped

```
EpicGamesLauncher ─ proton ─ FortniteBootstrapper.exe (EOS bootstrapper 1.19.1.2)
  └ FortniteLauncher.exe (caldera-launcher, Go 1.27.4)
      ├ EasyAntiCheat_EOS_Setup.exe install prod-fn   → "Operation 1 completed successfully"
      └ FortniteClient-Win64-Shipping_EAC_EOS.exe     (EAC bootstrapper 2.0.0)
          └ downloads modules/prod-fn/<deployment>/linux64, "Starting Wine module mapping, Wine version: 11.0"
          └ "Launcher finished with: 208, 'Cannot run under Virtual Machine.'"
```

The EAC splash showed "Launch Error: Cannot run under Virtual Machine." (`status/eac-verdict.png`).

## Findings that may be useful to others

1. **virtio-gpu on QEMU 11 with HVF needs `kernel-irqchip=off`.** Under HVF's hardware vGIC, the GICv2m MSIs for virtio-gpu got lost. The first lost interrupt meant the guest never advanced `used_event`. With event-idx, that suppressed every later notification (1070 kicks against 2 notifies). The result was hung fences and a stuck Xorg. QEMU's emulated GICv3 (`kernel-irqchip=off`) delivers the MSIs.
2. **The swtpm TPM on `virt` needs `ppi=off`.**
3. **The launcher's IOMMU pre-check is x86-only.** `eglv2_lib::compat::eac_readiness` looks for ACPI tables named `DMAR` or `IVRS` (optionally followed by digits). Arm's `IORT` is not recognized, so an SMMUv3 guest with DMA-FQ IOMMU groups gets reported as `IommuDisabled`. The dialog's "Continue anyway" is the official way past it. All other readiness checks passed (Secure Boot, TPM, lockdown, BPF LSM, kexec, taint).
4. **The launcher strips `PROTON_LOG*` from the game's environment.** On top of that, GE-Proton writes its log only when `SteamGameId` is set. Proton's own `user_settings.py` hook works for diagnostics: set `PROTON_LOG`, `PROTON_LOG_DIR` and `WINEDEBUG` there, and `os.environ.setdefault("SteamGameId", ...)`.
5. **FortniteLauncher.exe (Go) crashes under Wine + FEX unless Go async preemption is off.**
   - Symptom: the game "exits" with code 2 after a few seconds. The crash point moves between runs. In one run it was an access violation in `net/http.http2RoundTrip` (a nil `*Request`) right after `requesting anticheat provider`.
   - Fix: `GODEBUG=asyncpreemptoff=1` in the game's environment (set through `user_settings.py`). With it, FortniteLauncher ran normally and handed off to EAC.
   - Likely cause: Go preempts goroutines with `SuspendThread`/`SetThreadContext`, and under Wine on FEX that corrupts register state.
6. **Launcher memory under FEX.** The WebKit web processes grew to about 9 GB during a 2-hour download. After a launcher restart, two orphaned `WebKitWebProcess` (ppid 1) kept running until they were killed.

## Conclusion

On Apple Silicon, the VM route ends at EAC's VM check. That is a policy decision by the anti-cheat, not a compatibility bug. Anything past this point would mean hiding the VM from an anti-cheat, which we won't do.
