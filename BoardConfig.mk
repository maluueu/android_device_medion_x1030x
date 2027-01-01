# ARM64 userspace with 32-bit app support, as on the factory ROM.
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv7-a-neon
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

TARGET_BOARD_PLATFORM := mt6753
TARGET_BOOTLOADER_BOARD_NAME := mt6735
TARGET_NO_BOOTLOADER := true
TARGET_SCREEN_WIDTH := 1200
TARGET_SCREEN_HEIGHT := 1920
# Include the ext4 host image tools in the Oreo packaging dependency graph.
TARGET_USERIMAGES_USE_EXT4 := true
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SEPOLICY_DIRS += device/medion/x1030x/sepolicy

# Resolve legacy MediaTek graphics imports against Android 8.1 libui/libgui.
TARGET_LD_SHIM_LIBS += \
    /system/lib/libui.so|libmtkshim_ui.so \
    /system/lib64/libui.so|libmtkshim_ui.so \
    /system/lib/libgui.so|libmtkshim_gui.so \
    /system/lib64/libgui.so|libmtkshim_gui.so
ifeq ($(X1030X_SERVICE_RECOVERY),1)
TARGET_RECOVERY_FSTAB := device/medion/x1030x/recovery-service.fstab
endif

# Reproduce addresses from the stock Android boot header. This does not
# reproduce MEDION's outer wrapper, nor establish bootloader acceptance.
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2 androidboot.hardware=mt6735
BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00080000 --ramdisk_offset 0x04000000 --tags_offset 0x0e000000

BOARD_BOOTIMAGE_PARTITION_SIZE := 16777216
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 16777216
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 2684354560
BOARD_CACHEIMAGE_PARTITION_SIZE := 419430400
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_FLASH_BLOCK_SIZE := 4096

# Build the kernel from the device-specific source project. The defconfig
# embeds the extracted stock DTS as x1030x.dtb in Image.gz-dtb.
TARGET_KERNEL_SOURCE := kernel/medion/x1030x
TARGET_KERNEL_CONFIG := x1030x_defconfig
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_CROSS_COMPILE_PREFIX := aarch64-linux-android-
TARGET_KERNEL_CLANG_COMPILE := false
BOARD_KERNEL_IMAGE_NAME := Image.gz-dtb

# Opt-in recovery-only fuel gauge experiment; never installed by systemimage.
ifeq ($(X1030X_RECOVERY_FUELGAUGE),1)
TARGET_RECOVERY_DEVICE_DIRS := .recovery-fuelgauge-v2
BOARD_PLAT_PRIVATE_SEPOLICY_DIR += device/medion/x1030x/sepolicy-recovery
endif

# Early bring-up only. Production recovery, full vendor HAL coverage, enforcing SELinux,
# and userdata remain unvalidated. Do not flash images from this scaffold.

-include vendor/medion/x1030x/BoardConfigVendor.mk
