#!/usr/bin/env bash
set -euo pipefail

# Host-only tests for makefiles/instance/rules.mk, common.mk, and legacy.mk.
# Does not require an iOS SDK.

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 1. rules.mk + common.mk: TARGET_LD selection (.c++ / .m), WEAK_FRAMEWORKS, FINALPACKAGE
mkdir -p "$TMP_DIR/rules"
cat > "$TMP_DIR/rules/Makefile" <<'EOF'
include $(THEOS)/makefiles/common.mk
TOOL_NAME = TestTool
TestTool_FILES = $(TEST_FILES)
TestTool_WEAK_FRAMEWORKS = StoreKit
tool_WEAK_FRAMEWORKS = CoreHaptics
include $(THEOS_MAKE_PATH)/tool.mk

# Evaluate instance/rules.mk directly for TestTool
THEOS_CURRENT_INSTANCE := TestTool
_THEOS_CURRENT_TYPE := tool
include $(THEOS_MAKE_PATH)/instance/rules.mk

print-vars::
	@echo "TARGET_CC=$(TARGET_CC)"
	@echo "TARGET_CXX=$(TARGET_CXX)"
	@echo "TARGET_LD=$(TARGET_LD)"
	@echo "WEAK_INST=$(findstring -weak_framework StoreKit,$(_THEOS_INTERNAL_LDFLAGS))"
	@echo "WEAK_TYPE=$(findstring -weak_framework CoreHaptics,$(_THEOS_INTERNAL_LDFLAGS))"
	@echo "DEBUG=$(DEBUG)"
	@echo "FINAL=$(if $(_THEOS_FINAL_PACKAGE),1,0)"
EOF

get_var() {
	local out="$1" key="$2"
	echo "$out" | awk -F= -v k="$key" '$1 == k { sub(/^[^=]*=/, ""); print; exit }'
}

assert_eq() {
	local actual="$1" expected="$2" label="$3"
	if [[ "$actual" != "$expected" ]]; then
		echo "FAIL ($label): expected '$expected', got '$actual'" >&2
		exit 1
	fi
}

assert_ne() {
	local actual="$1" unexpected="$2" label="$3"
	if [[ "$actual" == "$unexpected" ]]; then
		echo "FAIL ($label): did not expect '$unexpected'" >&2
		exit 1
	fi
}

out_c="$(make --no-print-directory -C "$TMP_DIR/rules" THEOS="$THEOS" TEST_FILES=main.m print-vars)"
cc_val="$(get_var "$out_c" TARGET_CC)"
cxx_val="$(get_var "$out_c" TARGET_CXX)"
ld_c="$(get_var "$out_c" TARGET_LD)"
assert_eq "$ld_c" "$cc_val" "ObjC uses TARGET_CC"
assert_ne "$ld_c" "$cxx_val" "ObjC does not use TARGET_CXX"
assert_eq "$(get_var "$out_c" WEAK_INST)" "-weak_framework StoreKit" "instance WEAK_FRAMEWORKS"
assert_eq "$(get_var "$out_c" WEAK_TYPE)" "-weak_framework CoreHaptics" "type-level WEAK_FRAMEWORKS"
assert_eq "$(get_var "$out_c" DEBUG)" "1" "default sets DEBUG=1"
assert_eq "$(get_var "$out_c" FINAL)" "0" "default is not FINALPACKAGE"

out_final="$(make --no-print-directory -C "$TMP_DIR/rules" THEOS="$THEOS" TEST_FILES=main.m FINALPACKAGE=1 print-vars)"
assert_eq "$(get_var "$out_final" FINAL)" "1" "FINALPACKAGE=1 sets _THEOS_FINAL_PACKAGE"
assert_eq "$(get_var "$out_final" DEBUG)" "" "FINALPACKAGE=1 leaves DEBUG unset"

out_cxx="$(make --no-print-directory -C "$TMP_DIR/rules" THEOS="$THEOS" TEST_FILES=main.c++ print-vars)"
ld_cxx="$(get_var "$out_cxx" TARGET_LD)"
assert_eq "$ld_cxx" "$cxx_val" ".c++ selects TARGET_CXX"
assert_ne "$ld_cxx" "$cc_val" ".c++ does not use TARGET_CC"

# 2. legacy.mk variable mapping and deprecation warning
mkdir -p "$TMP_DIR/legacy"
cat > "$TMP_DIR/legacy/Makefile" <<'EOF'
include $(THEOS)/makefiles/common.mk
include $(THEOS)/makefiles/legacy.mk

print-legacy:
	@echo "THEOS_BIN=$(THEOS_BIN_PATH)"
	@echo "FW_BIN=$(FW_BINDIR)"
	@echo "PLATFORM=$(FW_PLATFORM_NAME)"
EOF

out_legacy="$(make --no-print-directory -C "$TMP_DIR/legacy" THEOS="$THEOS" print-legacy 2>&1)"
assert_eq "$(get_var "$out_legacy" FW_BIN)" "$(get_var "$out_legacy" THEOS_BIN)" "legacy FW_BINDIR maps to THEOS_BIN_PATH"
echo "$out_legacy" | grep -Fq "FW_PLATFORM_NAME is deprecated" || {
	echo "FAIL (legacy warning): expected deprecation warning" >&2
	exit 1
}

echo "makefiles: OK"
