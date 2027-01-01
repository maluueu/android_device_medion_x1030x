# MEDION LIFETAB X10302 (x1030x)

LineageOS 15.1 device tree for the MEDION MD 60347. The tree is source-oriented: the kernel is built from `kernel/medion/x1030x` with `x1030x_defconfig`, and the Android 7 proprietary HALs are extracted into `vendor/medion/x1030x` from the locally held factory system image.

Expected repo-sync paths:

- `device/medion/x1030x` — this repository
- `vendor/medion/x1030x` — `android_vendor_medion_x1030x`
- `kernel/medion/x1030x` — `android_kernel_medion_x1030x`

The lunch target is `lineage_x1030x-userdebug`. Boot/display experiments remain RAM-boot only. The stock DTB is represented by `kernel/medion/x1030x/arch/arm64/boot/dts/x1030x.dts`; the kernel target builds `Image.gz-dtb`.

Before building, run the vendor repository extraction script against the local Android 7 `system.ext4`. Do not copy or publish an entire system dump. See the project bring-up notes for tested and open gates.
