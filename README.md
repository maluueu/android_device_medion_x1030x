# MEDION LIFETAB X10302 (x1030x)

LineageOS 15.1 / Android 8.1 bring-up for the MEDION MD 60347. The source-built
kernel and Lenovo K4 Note Oreo graphics stack now display the LineageOS boot
animation with Mali-T720 hardware rendering. The RAM-only build now reaches the
Setup Wizard welcome screen (`sys.boot_completed=1`), verified by screencap.

The three repo-managed inputs are:

| Path | Repository | Role |
| --- | --- | --- |
| `device/medion/x1030x` | `android_device_medion_x1030x` | Product, HAL properties, adapters and shims |
| `vendor/medion/x1030x` | `android_vendor_medion_x1030x` | Hash-pinned Lenovo graphics libraries |
| `kernel/medion/x1030x` | `android_kernel_medion_x1030x` | Our source-built board kernel and ioctl compatibility |

Use lunch target `lineage_x1030x-userdebug`. BoardConfig selects
`kernel/medion/x1030x`, `x1030x_defconfig`, ARM64 and `Image.gz-dtb`;
it does not select the legacy prebuilt kernel. The source kernel includes the
stock-derived X10302 DTS and B101UAN07 panel support.

## Working graphics configuration

`device.mk` inherits the generated vendor product and sets all three
`ro.hardware.{gralloc,hwcomposer,egl}` properties to `mt6753`. Both ARM and ARM64
Mali, gralloc, HWC and their vendor dependencies come from Lenovo K4 Note
`mohancm/android_vendor_lenovo_k5fpr` revision
`e499d187cb2a5c15f99c16551b5f8f2bc6ad9c1e`. All 40 files have standard SHA-1 pins in device-side `proprietary-files.txt`
and SHA-256 provenance in the vendor repo;
none of the archived MEDION GPU userspace files is selected. Verify them with
`python3 vendor/medion/x1030x/verify-blobs.py` from the Android checkout.

Android builds AOSP `libion` alongside Lenovo `libion_mtk`; they are distinct
libraries. The product also builds allocator/mapper 2.0 and composer 2.1 HIDL
adapters. Existing source shims bridge legacy imports:

- `libmtkshim_ui`: GraphicBuffer constructor and mapper lockYCbCr usage signature.
- `libmtkshim_gui`: mapper lock and Fence::wait signatures; the optional removed
  IDumpTunnel interface returns an empty interface.

These are local compatibility code, not replacement GPU blobs. Their source and
linker wiring were already present before the packed-input fix.

## How visible Android frames were reached

First, direct fb0 writes plus FBIOPAN_DISPLAY proved correct panel geometry and
scanout. Android still stalled because its HWC submits ION-backed layers through
`/dev/mtk_disp_mgr`. Our kernel needed the Lenovo 80-byte session-info response,
38-subsystem CMDQ DTS query conversion, VSYNC result copyback, and finally the
packed 1456-byte SET_INPUT_BUFFER translator. Kernel #6 accepted the packed input
request, SurfaceFlinger passed 2000 frames, and the owner confirmed the blue
LineageOS animation. The kernel's `X10302-PORTING.md` records exact ioctl layouts,
decompilation addresses, validation and image hashes.

The successful test used RAM-backed system/data, permissive SELinux and
`fastboot boot`. The X1030X-dev repository retains the incremental ccache build
and RAM packaging procedures. This is a visible-display checkpoint; persistent
installation, completion of the setup flow, secure/video/rotated layers, sustained tear-free output,
and other hardware still need validation. Debug builds include the authorized
public ADB key; no private key is shipped.

## Temporary services for setup bring-up

The product includes the AOSP audio 2.0 service and default silent audio HAL.
This unblocks AudioPolicyService and system_server; speaker/microphone routing
is not implemented. The AOSP Keymaster 3.0 service provides software keys for
this RAM-only test; hardware-backed key storage remains unvalidated.

The dev repository's RAM packager mounts a sparse ext4 file on loop1 as `/data`
and uses a loop-only fstab. It keeps the recovery multicall shell under another
name so fs_mgr uses the normal fstab, not `/etc/recovery.fstab`. Persistent
userdata and calibration partitions are never mounted by this bootstrap.

The 2027-01-01 setup checkpoint has audioserver, Keystore, Keymaster and vold
running, with WelcomeActivity focused and a 1200x1920 setup buffer composed by
Lenovo HWC. The dev repo documents exact images and a screenshot in
`docs/setup-bringup.md`. Touch now advances Setup Wizard; display stability,
setup completion and remaining hardware still require testing.

Direct HWC overlays are now visible with the corrected packed alpha offsets
in our kernel (`eec19e0a`). The owner confirmed Setup Wizard stays visible;
forcing client composition is no longer necessary. The previous failure was a
kernel ABI translation error, not an incompatible Mali library. The dev repo's
`show-setup-screen.sh` now defaults to normal direct overlays.

The source-built kernel also probes the stock Goodix controller and now reports
native 1200x1920 touch coordinates. The owner confirmed a tap advances Setup
Wizard to language selection. The remaining setup and display-stability checks
are tracked in `docs/setup-bringup.md` in the X1030X-dev repository.
