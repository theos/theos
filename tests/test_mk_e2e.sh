#!/usr/bin/env bash
set -euo pipefail

# SDK-backed tests for makefiles/package/ipa.mk and makefiles/instance/appex.mk.
# Requires macOS + iOS SDK (defaults to $THEOS/sdks/iPhoneOS14.5.sdk).

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"
export THEOS

export SYSROOT="${SYSROOT:-$THEOS/sdks/iPhoneOS14.5.sdk}"
export ISYSROOT="$SYSROOT"
if [[ ! -d "$SYSROOT" ]]; then
	echo "iOS SDK not found at $SYSROOT (set SYSROOT or fetch theos/sdks)" >&2
	exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

run_package_build() {
	local dir="$1" label="$2" log="$3"
	shift 3
	if ! (cd "$dir" && "$@" make package > "$log" 2>&1); then
		echo "FAIL: $label package build failed" >&2
		tail -10 "$log" >&2
		exit 1
	fi
}

# 1. ipa.mk: instantiate iphone_application_modern and build with PACKAGE_FORMAT=ipa
IPA_DIR="$TMP_DIR/ipa"
mkdir -p "$IPA_DIR"
if ! (cd "$IPA_DIR" && { yes || true; } | "$THEOS/bin/nic.pl" -p com.example.ipaapp -n IpaApp -u X --nic "$THEOS/vendor/templates/iphone_application_modern.nic.tar" >/dev/null); then
	echo "FAIL: could not instantiate iphone_application_modern for ipa test" >&2
	exit 1
fi

run_package_build "$IPA_DIR/IpaApp" "ipa.mk" "$TMP_DIR/ipa.log" env PACKAGE_FORMAT=ipa

ipas=("$IPA_DIR"/IpaApp/packages/*.ipa)
[[ -f "${ipas[0]}" ]] || { echo "FAIL: no .ipa produced" >&2; exit 1; }
unzip -l "${ipas[0]}" > "$TMP_DIR/ipa_contents.txt"
grep -Fq "Payload/IpaApp.app/IpaApp" "$TMP_DIR/ipa_contents.txt" || {
	echo "FAIL: Payload/IpaApp.app/IpaApp missing in ${ipas[0]}" >&2
	exit 1
}
echo "ipa.mk: OK"

# 2. appex.mk: build and package an app extension (.appex)
APPEX_DIR="$TMP_DIR/appex"
mkdir -p "$APPEX_DIR"
cat > "$APPEX_DIR/Makefile" <<'EOF'
TARGET := iphone:clang:latest:12.0
include $(THEOS)/makefiles/common.mk

APPEX_NAME = TestExt
TestExt_FILES = main.m
TestExt_FRAMEWORKS = Foundation
TestExt_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/appex.mk
EOF

cat > "$APPEX_DIR/control" <<'EOF'
Package: com.example.testext
Name: TestExt
Version: 0.0.1
Architecture: iphoneos-arm
Description: Test appex
Maintainer: X
Author: X
Section: System
EOF

cat > "$APPEX_DIR/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleIdentifier</key>
	<string>com.example.testext</string>
	<key>CFBundleName</key>
	<string>TestExt</string>
	<key>NSExtension</key>
	<dict>
		<key>NSExtensionPointIdentifier</key>
		<string>com.apple.widget-extension</string>
	</dict>
</dict>
</plist>
EOF

cat > "$APPEX_DIR/main.m" <<'EOF'
#import <Foundation/Foundation.h>
int NSExtensionMain(int argc, const char *argv[]) {
	return 0;
}
EOF

run_package_build "$APPEX_DIR" "appex.mk" "$TMP_DIR/appex.log"

debs=("$APPEX_DIR"/packages/*.deb)
[[ -f "${debs[0]}" ]] || { echo "FAIL: no .deb produced for appex" >&2; exit 1; }
dpkg-deb -c "${debs[0]}" > "$TMP_DIR/appex_contents.txt"
grep -Fq "TestExt.appex/TestExt" "$TMP_DIR/appex_contents.txt" || {
	echo "FAIL: TestExt.appex/TestExt missing in ${debs[0]}" >&2
	exit 1
}
echo "appex.mk: OK"
