#!/bin/bash
# Extract the selected, pinned blobs from a mounted system dump or donor checkout.
set -e
MY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_ROOT="$(cd "$MY_DIR/../../.." && pwd)"
source "$ANDROID_ROOT/vendor/lineage/build/tools/extract_utils.sh"
DEVICE=x1030x
setup_vendor x1030x medion "$ANDROID_ROOT" false true
extract "$MY_DIR/proprietary-files.txt" "${1:-adb}"
python3 "$ANDROID_ROOT/vendor/medion/x1030x/verify-blobs.py"
"$MY_DIR/setup-makefiles.sh"
