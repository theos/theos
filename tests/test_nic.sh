#!/usr/bin/env bash
set -euo pipefail

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"
NICIFY="$THEOS/bin/nicify.pl"
DENICIFY="$THEOS/bin/denicify.pl"
NIC="$THEOS/bin/nic.pl"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 1. Create a minimal NIC template with a prompt and a control.pl script
SRC="$TMP_DIR/src"
mkdir -p "$SRC/NIC"
cat > "$SRC/NIC/control" <<'EOF'
name "test/sample"
prompt CUSTOM_VAR "Custom variable" "default_val"
EOF
cat > "$SRC/NIC/control.pl" <<'EOF'
NIC->variable("FROM_CONTROL") = "control_" . NIC->variable("CUSTOM_VAR");
EOF
cat > "$SRC/hello.txt" <<'EOF'
project=@@PROJECTNAME@@
package=@@PACKAGENAME@@
user=@@USER@@
custom=@@CUSTOM_VAR@@
from_control=@@FROM_CONTROL@@
EOF

# 2. nicify.pl -> .nic.tar
ARCHIVE_DIR="$TMP_DIR/archive"
mkdir -p "$ARCHIVE_DIR"
(cd "$ARCHIVE_DIR" && perl "$NICIFY" "$SRC" >/dev/null)
NIC_TAR="$ARCHIVE_DIR/test_sample.nic.tar"
[[ -f "$NIC_TAR" ]] || { echo "FAIL: nicify.pl did not produce $NIC_TAR" >&2; exit 1; }

# 3. denicify.pl -> verify extracted files
EXTRACTED="$TMP_DIR/extracted"
perl "$DENICIFY" "$NIC_TAR" "$EXTRACTED" >/dev/null
[[ -f "$EXTRACTED/pre.NIC" ]] || { echo "FAIL: denicify.pl did not produce pre.NIC" >&2; exit 1; }
diff -u "$SRC/hello.txt" "$EXTRACTED/hello.txt"

# 4. nic.pl -> instantiate project, answer prompt, run control.pl, verify substitutions
OUT_DIR="$TMP_DIR/out"
mkdir -p "$OUT_DIR"
(cd "$OUT_DIR" && printf 'custom_val\n' | perl "$NIC" -p com.example.sample -n SampleProj -u Tester --nic "$NIC_TAR" >/dev/null)
grep -Fxq "project=SampleProj" "$OUT_DIR/SampleProj/hello.txt" || { echo "FAIL: PROJECTNAME not substituted" >&2; exit 1; }
grep -Fxq "package=com.example.sample" "$OUT_DIR/SampleProj/hello.txt" || { echo "FAIL: PACKAGENAME not substituted" >&2; exit 1; }
grep -Fxq "user=Tester" "$OUT_DIR/SampleProj/hello.txt" || { echo "FAIL: USER not substituted" >&2; exit 1; }
grep -Fxq "custom=custom_val" "$OUT_DIR/SampleProj/hello.txt" || { echo "FAIL: prompt CUSTOM_VAR not substituted" >&2; exit 1; }
grep -Fxq "from_control=control_custom_val" "$OUT_DIR/SampleProj/hello.txt" || { echo "FAIL: control.pl did not run" >&2; exit 1; }

echo "nic: OK"
