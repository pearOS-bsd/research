# A battery for the macOS VM (attempt of 2026-11-29)

**Goal:** show a battery on the Mac VM, to measure the real ControlCenter's battery item.

**Method:**
* `SSDT-BATT.dsl` (compiled with `iasl`) adds an ACPI battery (PNP0C0A, `_BIF`, `_BST`: 4800 of 5000 mAh, 80 %, charging) and an AC adapter (ACPI0003). Both are visible only under Darwin.
* SMCBatteryManager (VirtualSMC 1.3.8, with Lilu 1.7.2) would turn them into the SMC battery keys that AppleSmartBatteryManager reads.
* `addcfg.py` adds the three kexts and the SSDT to OpenCore's `config.plist` on the VM's EFI partition. It keeps a copy, `config.plist.before-battery`.

**Result: the VM does not boot with them (reims-vgpu VM, macOS 26.7.2).**
* First try: the boot stops at about 40 % of the progress bar.
* Second try, with `-vsmccomp -v` (VirtualSMC defers to QEMU's `isa-applesmc`): the verbose log ends with `graft: ai.aneesiqbal.RgfxGate: Data volume never appeared; no install`, then the disks go to sleep.
* reims-vgpu's own kexts (Graft, RgfxGate) seem not to get along with Lilu. QEMU also emulates an SMC (`isa-applesmc` with the OSK key), which VirtualSMC would replace.

**Restored:** `opencore.qcow2.bak-before-battery`. The two failed images are kept next to it: `opencore.qcow2.battery-hang`, `opencore.qcow2.battery-hang2`.

**Next ideas:**
* Lilu alone, to find which kext stops the boot.
* A VM without reims' kexts (the old OSX-KVM VM, no GPU) only for the battery measurement.
* Remove `isa-applesmc` and let VirtualSMC give the OSK key.
