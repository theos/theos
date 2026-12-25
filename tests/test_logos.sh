#!/usr/bin/env bash
set -euo pipefail

THEOS="${THEOS:-$(cd "$(dirname "$0")/.." && pwd)}"
LOGOS="$THEOS/bin/logos.pl"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

assert_contains() {
	local file="$1"
	local pattern="$2"
	local label="$3"
	if ! grep -Fq "$pattern" "$file"; then
		echo "FAIL ($label): expected pattern '$pattern' in output" >&2
		exit 1
	fi
}

# 1. Basic %hook / %orig / %new / %ctor / %dtor with default MobileSubstrate generator
cat > "$TMP_DIR/basic.x" <<'EOF'
#import <Foundation/Foundation.h>

%hook NSObject
- (NSString *)description {
	return %orig;
}
%new
- (void)theos_customMethod {
}
%end

%ctor {
	%init;
}

%dtor {
}
EOF

perl "$LOGOS" "$TMP_DIR/basic.x" > "$TMP_DIR/basic.m"
assert_contains "$TMP_DIR/basic.m" "MSHookMessageEx" "basic hook"
assert_contains "$TMP_DIR/basic.m" "class_addMethod" "basic %new"
assert_contains "$TMP_DIR/basic.m" "__attribute__((constructor))" "basic %ctor"
assert_contains "$TMP_DIR/basic.m" "__attribute__((destructor))" "basic %dtor"

# 2. %hookf + %group + %init(Group)
cat > "$TMP_DIR/group.x" <<'EOF'
%group MyGroup
%hookf(int, puts, const char *s) {
	return %orig(s);
}
%end

%ctor {
	%init(MyGroup);
}
EOF

perl "$LOGOS" "$TMP_DIR/group.x" > "$TMP_DIR/group.m"
assert_contains "$TMP_DIR/group.m" "MSHookFunction" "group %hookf"
assert_contains "$TMP_DIR/group.m" "_logos_function\$MyGroup\$puts" "group function"

# 3. %subclass
cat > "$TMP_DIR/subclass.x" <<'EOF'
#import <Foundation/Foundation.h>

%subclass MySubclass : NSObject
- (NSString *)description {
	return @"custom";
}
%end
EOF

perl "$LOGOS" "$TMP_DIR/subclass.x" > "$TMP_DIR/subclass.m"
assert_contains "$TMP_DIR/subclass.m" "objc_allocateClassPair" "subclass allocate"
assert_contains "$TMP_DIR/subclass.m" "objc_registerClassPair" "subclass register"

# 4. Alternative generators: internal and libhooker
perl "$LOGOS" -c generator=internal "$TMP_DIR/basic.x" > "$TMP_DIR/internal.m"
assert_contains "$TMP_DIR/internal.m" "method_setImplementation" "internal generator"

perl "$LOGOS" -c generator=libhooker "$TMP_DIR/group.x" > "$TMP_DIR/libhooker.m"
assert_contains "$TMP_DIR/libhooker.m" "LHHookFunctions" "libhooker generator"

# 5. %config directive inside source
cat > "$TMP_DIR/config.x" <<'EOF'
%config(generator=internal)
#import <Foundation/Foundation.h>

%hook NSObject
- (NSString *)description {
	return %orig;
}
%end
EOF

perl "$LOGOS" "$TMP_DIR/config.x" > "$TMP_DIR/config.m"
assert_contains "$TMP_DIR/config.m" "method_setImplementation" "%config(generator=internal)"

# 6. -c warnings=[default|none|error] using %class (deprecated warning)
cat > "$TMP_DIR/warn.x" <<'EOF'
%class NSObject;
EOF

warn_default="$(perl "$LOGOS" "$TMP_DIR/warn.x" 2>&1 >/dev/null)"
echo "$warn_default" | grep -q "warning:" || { echo "FAIL (warnings=default): expected warning on stderr" >&2; exit 1; }

warn_none="$(perl "$LOGOS" -c warnings=none "$TMP_DIR/warn.x" 2>&1 >/dev/null)"
if [[ -n "$warn_none" ]]; then
	echo "FAIL (warnings=none): expected empty stderr, got: $warn_none" >&2
	exit 1
fi

if perl "$LOGOS" -c warnings=error "$TMP_DIR/warn.x" >/dev/null 2>&1; then
	echo "FAIL (warnings=error): expected non-zero exit code" >&2
	exit 1
fi

echo "logos.pl: OK"
