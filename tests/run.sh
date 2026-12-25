#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export THEOS="${THEOS:-$(cd "$SCRIPT_DIR/.." && pwd)}"

suite="${1:-all}"

run_vercmp() {
	echo "==> Running vercmp.mk tests"
	make -f "$SCRIPT_DIR/vercmp.mk" test
}

run_dm() {
	echo "==> Running dm.pl tests"
	bash "$SCRIPT_DIR/test_dm.sh"
}

run_logos() {
	echo "==> Running logos.pl tests"
	bash "$SCRIPT_DIR/test_logos.sh"
}

run_nic() {
	echo "==> Running NIC tests"
	bash "$SCRIPT_DIR/test_nic.sh"
}

run_target() {
	echo "==> Running target/scheme tests"
	bash "$SCRIPT_DIR/test_target.sh"
}

case "$suite" in
	all)
		run_vercmp
		run_dm
		run_logos
		run_nic
		run_target
		;;
	vercmp) run_vercmp ;;
	dm) run_dm ;;
	logos) run_logos ;;
	nic) run_nic ;;
	target) run_target ;;
	*)
		echo "Usage: $0 [all|vercmp|dm|logos|nic|target]" >&2
		exit 1
		;;
esac

echo "All requested unit tests passed."
