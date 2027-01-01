#!/bin/bash
# Generate vendor makefiles using the target LineageOS branch's extraction helper.
set -e
MY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_ROOT="$(cd "$MY_DIR/../../.." && pwd)"
source "$ANDROID_ROOT/vendor/lineage/build/tools/extract_utils.sh"
DEVICE=x1030x
setup_vendor x1030x medion "$ANDROID_ROOT" false
write_headers
write_makefiles "$MY_DIR/proprietary-files.txt" true
cat <<'EOF' >> "$ANDROIDMK"

include $(CLEAR_VARS)
LOCAL_MODULE := FwkPlugin
LOCAL_MODULE_OWNER := medion
LOCAL_MODULE_CLASS := ETC
LOCAL_MODULE_SUFFIX := .apk
LOCAL_SRC_FILES := proprietary/vendor/plugin/FwkPlugin/FwkPlugin.apk
LOCAL_MODULE_PATH := $(TARGET_OUT_VENDOR)/plugin/FwkPlugin
LOCAL_VENDOR_MODULE := true
include $(BUILD_PREBUILT)
EOF
write_footers
