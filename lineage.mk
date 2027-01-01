$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, vendor/lineage/config/common.mk)
$(call inherit-product, device/medion/x1030x/device.mk)

PRODUCT_NAME := lineage_x1030x
PRODUCT_DEVICE := x1030x
PRODUCT_BRAND := MEDION
PRODUCT_MODEL := LIFETAB X10302
PRODUCT_MANUFACTURER := Lenovo
