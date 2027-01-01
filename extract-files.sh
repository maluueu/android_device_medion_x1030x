#!/bin/bash
# Extract the pinned stock and donor blobs; matching existing pins are kept.
set -e
MY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANDROID_ROOT="$(cd "$MY_DIR/../../.." && pwd)"
source "$ANDROID_ROOT/vendor/lineage/build/tools/extract_utils.sh"
DEVICE=x1030x
setup_vendor x1030x medion "$ANDROID_ROOT" false true
source_root="${1:-adb}"
extract "$MY_DIR/proprietary-files.txt" "$source_root"

# extract-utils normalizes XML permissions files after extracting them. Restore
# original bytes for pinned XML entries so their manifest hashes stay exact.
python3 - "$MY_DIR/proprietary-files.txt" "$source_root" \
    "$ANDROID_ROOT/vendor/medion/x1030x/proprietary" <<'PY'
from pathlib import Path
import hashlib
import shutil
import subprocess
import sys
import tempfile

manifest, source_arg, proprietary_root = sys.argv[1:]
manifest = Path(manifest)
proprietary_root = Path(proprietary_root)
source_root = Path(source_arg) if source_arg != "adb" else None

with tempfile.TemporaryDirectory(prefix="x1030x-xml-") as temp_name:
    temp = Path(temp_name)
    for raw in manifest.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        spec, expected = line.rsplit("|", 1)
        src, dst = spec.split(":", 1) if ":" in spec else (spec, spec)
        if not dst.endswith(".xml"):
            continue

        target = proprietary_root / dst
        candidates = []
        if source_root is not None:
            candidates.extend((source_root / src, source_root / "system" / src))
        else:
            pulled = temp / ("source-" + str(len(candidates)))
            for remote in ("/" + src, "/system/" + src):
                result = subprocess.run(
                    ["adb", "pull", remote, str(pulled)],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    check=False,
                )
                if result.returncode == 0 and pulled.is_file():
                    candidates.append(pulled)
                    break

        source = next((path for path in candidates if path.is_file()), None)
        if source is not None:
            source_hash = hashlib.sha1(source.read_bytes()).hexdigest()
            if source_hash == expected.lower():
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, target)
                target.chmod(0o644)
                continue

        current_hash = hashlib.sha1(target.read_bytes()).hexdigest() if target.is_file() else ""
        if current_hash != expected.lower():
            raise SystemExit(f"Cannot restore pinned XML {dst}: no source matching {expected}")
PY

python3 "$ANDROID_ROOT/vendor/medion/x1030x/verify-blobs.py"
"$MY_DIR/setup-makefiles.sh"
