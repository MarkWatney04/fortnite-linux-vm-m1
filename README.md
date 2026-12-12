# Fortnite on Apple Silicon — the Linux-VM route (honest result)

Running the **PC version of Fortnite** (with Easy Anti-Cheat) inside a Linux
virtual machine on an Apple Silicon Mac, built only from free and open-source
parts, and taking it as far as it honestly goes.

> **Result on an M1 Pro: Easy Anti-Cheat refuses the VM.**
> The official chain launches all the way to EAC. EAC's Linux module then
> answers `208, "Cannot run under Virtual Machine."` and the game exits.
> **We stopped there.** Nothing in this repository hides the VM from the
> anti-cheat, spoofs hardware, or patches EAC or the game. If you want the
> version that actually plays, see [“What actually works”](#what-actually-works).

![Easy Anti-Cheat: "Cannot run under Virtual Machine"](docs/eac-verdict.png)

<sub>Fortnite 44.00 launched through the real Epic Games Launcher inside the VM
on an M1 Pro; EAC's own splash reports the VM check.</sub>

## Why this exists

There is no native macOS Fortnite, and CrossOver/Whisky/Wine can't satisfy
Easy Anti-Cheat. The interesting question is whether a **fully honest** VM —
real Secure Boot, a real TPM, an IOMMU, kernel lockdown — is enough for EAC's
Linux path. This repo is the reproducible answer: **it gets all the way to
EAC, and EAC declines because it is a VM.** That is a policy decision by the
anti-cheat, not a compatibility bug.

Along the way it produced a few fixes that are useful on their own (see
[Reusable findings](#reusable-findings)).

## The stack

```
Fortnite (x86-64, Windows build)
  → Epic Games Launcher (Linux preview, x86-64)   ─ runs under FEX
  → GE-Proton + Wine                              ─ runs under FEX
  → FEX-Emu (x86-64 → AArch64)                    ─ StonkGuy EAC branch, via binfmt_misc
  → Fedora 45 AArch64 guest                       ─ Secure Boot, TPM 2.0, SMMUv3 IOMMU, lockdown=integrity
  → QEMU 11 + Apple Hypervisor.framework (HVF)    ─ no nested virtualization needed
  → Apple M1 Pro
```

Everything the launcher checks for EAC readiness is **genuinely present**: a
UEFI with Secure Boot on, a software TPM 2.0 (swtpm, with its own local-CA EK —
nothing disguised), an emulated SMMUv3 IOMMU with DMA-FQ groups, kernel
lockdown in integrity mode, the BPF LSM, and kexec disabled.

## What you need

This is for people comfortable in a Terminal. It is **not** one-click.

- An Apple Silicon Mac (built and tested on **M1 Pro, 32 GB, macOS 27.2**).
- **QEMU 11** with HVF, `swtpm`, and Fedora's AArch64 **edk2** Secure-Boot firmware.
- A **Fedora 45 AArch64** cloud/base image.
- A build of **FEX-Emu** (the EAC-compatible branch) plus a Fedora x86-64 RootFS.
- The **Epic Games Launcher** Linux preview and **your own Epic account**.
- ~60 GB of free disk (the Fortnite install alone is ~32 GB).

## Reproduce, stage by stage

The `scripts/` folder holds the pieces. The high-level flow:

1. **Host VM.** `scripts/start-vm.zsh` boots the Fedora guest under QEMU/HVF
   with swtpm, Secure-Boot firmware, an SMMUv3 IOMMU and virtio-gpu. Its
   header documents every `MEM`/`SMP`/`DISPLAY_MODE`/`MACHINE_EXTRA` option.
2. **Guest base.** `scripts/guest-partb-1.sh` / `guest-partb-2.sh` install the
   desktop, toolchain, build FEX, register it through `binfmt_misc`, and set up
   the passwordless test session (this is a throwaway VM).
3. **Launcher keyring.** `scripts/mk-keyring.py` + `scripts/proton-user_settings.py`
   — the launcher needs a Secret Service keyring, and Proton logging has to be
   injected through `user_settings.py` because the launcher strips `PROTON_LOG*`.
4. **Run & watch.** `scripts/guest-epic-restart.sh` starts the launcher; you
   sign in, install Fortnite, and press Play. `scripts/watch-launch.zsh`,
   `vm-metrics.sh` and the `dashboard.zsh`/`dash-render.zsh` pair follow the
   launch log live. `scripts/vmshot.py` / `vmclick.py` / `qmp.py` drive the VM
   over QMP; `scripts/vssh`/`st` are small helpers.
5. **Verdict.** The launcher’s own "Continue anyway" is the official path past
   its (x86-only) IOMMU warning. The game then reaches EAC, which returns
   `Cannot run under Virtual Machine`.

Full technical write-up with every measurement: **[REPORT.md](REPORT.md)**.

## Reusable findings

These are worth knowing even outside this project:

- **virtio-gpu on QEMU 11 + HVF needs `kernel-irqchip=off`.** With HVF's
  hardware vGIC the GICv2m MSIs for virtio-gpu were lost; the guest never
  advanced `used_event`, and event-idx then suppressed all further
  notifications (black screen, Xorg stuck in D-state). QEMU's emulated GICv3
  delivers them.
- **swtpm on `virt` needs `ppi=off`** (the PPI page is smaller than HVF's 16 KiB mapping).
- **The launcher's IOMMU pre-check is x86-only.** It looks for ACPI tables
  named `DMAR`/`IVRS`; Arm's `IORT` isn't recognised, so a correct SMMUv3 guest
  is still reported as `IommuDisabled`. "Continue anyway" is the official path.
- **Go Windows apps (FortniteLauncher.exe) crash under Wine+FEX** until Go's
  async preemption is off: `GODEBUG=asyncpreemptoff=1`. Go preempts goroutines
  with `SuspendThread`/`SetThreadContext`, which corrupts register state on FEX.

## What actually works

- **A Mac with M3 or newer** can run Fortnite in a *Windows* VM with memory
  integrity (which EAC accepts), because M3+ adds nested virtualization. That
  is a different project — see
  [matryoshka-vm/fortnite-on-mac](https://github.com/matryoshka-vm/fortnite-on-mac).
  On M1/M2 that path is impossible: `hv_vm_config_get_el2_supported` returns
  false, so Windows can't turn on memory integrity.
- **Streaming from a real Windows PC** (e.g. Moonlight + Sunshine): the game
  runs on your own PC's hardware, the Mac only shows the picture. Not cloud
  gaming, and no anti-cheat concerns.

## Not a cheat

This project does not modify Fortnite or Easy Anti-Cheat, does not hide the VM,
and does not spoof CPUID/SMBIOS/ACPI. It documents an honest attempt and its
honest outcome. Fortnite is a trademark of Epic Games; this project is not
affiliated with Epic, Apple, or the FEX / Proton / QEMU projects.

## Licence

Scripts and docs: [MIT](LICENSE). No Microsoft, Apple, Epic or FEX binaries are
included — fetch those from their original sources.
