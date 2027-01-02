# MEDION LIFETAB X10302 bring-up product configuration.

DEVICE_PACKAGE_OVERLAYS += device/medion/x1030x/overlay

PRODUCT_COPY_FILES += \
    device/medion/x1030x/manifest.xml:$(TARGET_COPY_OUT_VENDOR)/manifest.xml \
    device/medion/x1030x/rootdir/fstab.mt6735:root/fstab.mt6735 \
    device/medion/x1030x/rootdir/init.mt6735.rc:root/init.mt6735.rc

# Selected proprietary libraries are generated from proprietary-files.txt.
$(call inherit-product, vendor/medion/x1030x/x1030x-vendor.mk)

PRODUCT_PACKAGES += \
    LatinIME \
    FwkPlugin \
    libion \
    android.hardware.graphics.mapper@2.0-impl \
    android.hardware.graphics.allocator@2.0-impl \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.graphics.composer@2.1-impl \
    android.hardware.graphics.composer@2.1-service \
    android.hardware.light@2.0-impl \
    android.hardware.light@2.0-service \
    libmtkshim_ui \
    libmtkshim_gui

# Local public ADB key, injected only for debug builds. Never commit a private key.
ifneq ($(filter eng userdebug,$(TARGET_BUILD_VARIANT)),)
ifneq ($(wildcard device/medion/x1030x/rootdir/adb_keys),)
PRODUCT_COPY_FILES += device/medion/x1030x/rootdir/adb_keys:root/adb_keys
endif
endif

PRODUCT_AAPT_CONFIG := normal large xlarge hdpi
PRODUCT_AAPT_PREF_CONFIG := hdpi
PRODUCT_CHARACTERISTICS := tablet

PRODUCT_PROPERTY_OVERRIDES += ro.sf.lcd_density=240

# Match the pinned Lenovo gralloc, composer and Mali modules.
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware.gralloc=mt6753 \
    ro.hardware.hwcomposer=mt6753 \
    ro.hardware.lights=mt6753 \
    ro.hardware.egl=mt6753

# Temporary silent audio HAL to unblock system_server during display bring-up.
# Real codec routing and the board audio HAL remain a separate hardware gate.
PRODUCT_PACKAGES += \
    android.hardware.audio@2.0-service \
    android.hardware.audio@2.0-impl \
    android.hardware.audio.effect@2.0-impl \
    audio.primary.default \
    audio.r_submix.default \
    audio.usb.default
PRODUCT_COPY_FILES += \
    hardware/libhardware_legacy/audio/audio_policy.conf:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy.conf

# AOSP software Keymaster for the RAM-only bring-up; hardware-backed keys unvalidated.
PRODUCT_PACKAGES += \
    android.hardware.keymaster@3.0-impl \
    android.hardware.keymaster@3.0-service
