# MEDION LIFETAB X10302 bring-up product configuration.

PRODUCT_COPY_FILES += \
    device/medion/x1030x/manifest.xml:$(TARGET_COPY_OUT_VENDOR)/manifest.xml \
    device/medion/x1030x/rootdir/fstab.mt6735:root/fstab.mt6735 \
    device/medion/x1030x/rootdir/init.mt6735.rc:root/init.mt6735.rc

# Keep the verified Lenovo graphics profile and its hash manifest in the vendor repo.
X1030X_GRAPHICS_STACK := lenovo-k5fpr-o81
$(call inherit-product, vendor/medion/x1030x/x1030x-vendor.mk)

PRODUCT_PACKAGES += \
    libion \
    android.hardware.graphics.mapper@2.0-impl \
    android.hardware.graphics.allocator@2.0-impl \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.graphics.composer@2.1-impl \
    android.hardware.graphics.composer@2.1-service \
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
    ro.hardware.egl=mt6753
