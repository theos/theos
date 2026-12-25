#!/usr/bin/env bash
set -euo pipefail

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/Makefile" <<'EOF'
include $(THEOS)/makefiles/common.mk

print-vars:
	@echo "TARGET=$(THEOS_TARGET_NAME) SCHEME=$(THEOS_PACKAGE_SCHEME) PREFIX=$(THEOS_PACKAGE_INSTALL_PREFIX)"
EOF

assert_make_vars() {
	local label="$1" expected="$2"
	shift 2
	local out
	out="$(make --no-print-directory -C "$TMP_DIR" THEOS="$THEOS" "$@" print-vars)"
	echo "$out" | grep -Fq "$expected" || {
		echo "FAIL ($label): expected '$expected', got: $out" >&2
		exit 1
	}
}

assert_make_vars "default" "TARGET=iphone SCHEME= PREFIX="
assert_make_vars "rootless" "TARGET=iphone SCHEME=rootless PREFIX=/var/jb" THEOS_PACKAGE_SCHEME=rootless
assert_make_vars "explicit TARGET" "TARGET=iphone" TARGET=iphone:clang:14.5:12.0

# Invalid scheme must fail
if out_bad="$(make --no-print-directory -C "$TMP_DIR" THEOS="$THEOS" THEOS_PACKAGE_SCHEME=bogus print-vars 2>&1)"; then
	echo "FAIL (invalid scheme): expected non-zero exit, got: $out_bad" >&2
	exit 1
fi
echo "$out_bad" | grep -q "package scheme does not exist" || {
	echo "FAIL (invalid scheme): unexpected error: $out_bad" >&2
	exit 1
}

echo "target/scheme: OK"
