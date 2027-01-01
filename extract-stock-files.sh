#!/bin/bash
# Archive the complete stock /vendor tree without changing the active build blobs.
set -e

if [[ $# -ne 1 || ! -d "$1/vendor" ]]; then
    echo "Usage: $0 <debugfs-rdump-root-containing-vendor/>" >&2
    exit 2
fi

MY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_ROOT="$(cd "$MY_DIR/../../.." && pwd)"
source "$ANDROID_ROOT/vendor/lineage/build/tools/extract_utils.sh"

DEVICE=x1030x
setup_vendor x1030x medion "$ANDROID_ROOT" false false
extract "$MY_DIR/proprietary-files-stock.txt" "$1"

# extract_utils normalizes XML files. Restore pinned factory bytes after using
# its standard copy path so every archived file still matches the source hash.
python3 - "$MY_DIR/proprietary-files-stock.txt" "$1" \
    "$ANDROID_ROOT/vendor/medion/x1030x/proprietary" <<'PY'
from pathlib import Path
import shutil
import sys

manifest, source_root, proprietary_root = map(Path, sys.argv[1:])
for raw in manifest.read_text(encoding="utf-8").splitlines():
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    mapping = line.rsplit("|", 1)[0]
    source, destination = mapping.split(":", 1)
    if destination.endswith(".xml"):
        target = proprietary_root / destination
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source_root / source, target)
        target.chmod(0o644)
PY

python3 "$ANDROID_ROOT/vendor/medion/x1030x/verify-stock-blobs.py"

echo "Stock blobs are archived under vendor/medion/x1030x/proprietary/stock/vendor."
echo "They are not referenced by the active x1030x-vendor.mk."
