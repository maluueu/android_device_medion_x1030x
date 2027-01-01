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
write_footers
