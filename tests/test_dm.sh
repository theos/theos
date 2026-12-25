#!/usr/bin/env bash
set -euo pipefail

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"
DM="$THEOS/bin/dm.pl"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

STAGE="$TMP_DIR/stage"
mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/local/bin"

cat > "$STAGE/DEBIAN/control" <<'EOF'
Package: com.example.dmtest
Name: DMTest
Version: 1.0.0
Architecture: iphoneos-arm
Description: Test package for dm.pl
Maintainer: Test <test@example.com>
Author: Test <test@example.com>
Section: Utilities
EOF

printf '#!/bin/sh\necho hello\n' > "$STAGE/usr/local/bin/dmtest"
chmod 0755 "$STAGE/usr/local/bin/dmtest"

assert_deb() {
	local deb="$1" expected_control="$2" expected_data="$3"
	local members actual_control
	members="$(ar t "$deb")"
	echo "$members" | grep -qx "debian-binary" || { echo "FAIL: missing debian-binary in $deb" >&2; exit 1; }
	# GNU ar strips the 16th char of 16-char member names (control.tar.lzma -> control.tar.lzm)
	if [[ "$expected_control" == "control.tar.lzma" ]]; then
		actual_control="$(echo "$members" | grep -E '^control\.tar\.lzma?$' | head -1 || true)"
	else
		actual_control="$(echo "$members" | grep -Fx "$expected_control" | head -1 || true)"
	fi
	[[ -n "$actual_control" ]] || { echo "FAIL: expected $expected_control in $deb, got: $members" >&2; exit 1; }
	echo "$members" | grep -qx "$expected_data" || { echo "FAIL: expected $expected_data in $deb, got: $members" >&2; exit 1; }

	local extract_dir
	extract_dir="$(mktemp -d "$TMP_DIR/extract.XXXXXX")"
	(cd "$extract_dir" && ar x "$deb")
	tar -tf "$extract_dir/$actual_control" | grep -q "control" || { echo "FAIL: control missing in $actual_control" >&2; exit 1; }
	tar -tf "$extract_dir/$expected_data" | grep -q "usr/local/bin/dmtest" || { echo "FAIL: payload missing in $expected_data" >&2; exit 1; }
}

test_compression() {
	local codec="$1" ext="$2"
	"$DM" "-Z$codec" -b "$STAGE" "$TMP_DIR/$codec.deb"
	assert_deb "$TMP_DIR/$codec.deb" "control.tar.gz" "data.$ext"

	"$DM" "-Z$codec" --uniform-compression -b "$STAGE" "$TMP_DIR/$codec-uniform.deb"
	assert_deb "$TMP_DIR/$codec-uniform.deb" "control.$ext" "data.$ext"
}

# Default (gzip)
"$DM" -b "$STAGE" "$TMP_DIR/default.deb"
assert_deb "$TMP_DIR/default.deb" "control.tar.gz" "data.tar.gz"

test_compression cat tar
command -v xz >/dev/null 2>&1 && test_compression xz tar.xz
command -v bzip2 >/dev/null 2>&1 && test_compression bzip2 tar.bz2
command -v lzma >/dev/null 2>&1 && test_compression lzma tar.lzma

echo "dm.pl: OK"
