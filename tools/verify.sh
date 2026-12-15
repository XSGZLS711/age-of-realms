#!/bin/bash
# Running from a checkout keeps automation and player save slots separate.
set -eu
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"
logs=$(mktemp -d "${TMPDIR:-/tmp}/realms-tests.XXXXXXXX")
echo "Logs in $logs"
run_check() {
    local label="$1"
    shift
    local log="$logs/$label.log"
    if ! "$G" --headless "$@" >"$log" 2>&1; then
        tail -25 "$log"
        exit 1
    fi
    # Godot can quit successfully after a failed assertion. macOS may report
    # an unavailable certificate store even when running entirely offline.
    if grep -E 'SCRIPT ERROR|ERROR:|Assertion failed|Parse Error' "$log" | grep -v 'Condition "ret != noErr" is true'; then
        tail -12 "$log"
        exit 1
    fi
    case "$label" in
        import) return ;;
        terrain) grep -q '^terrain ms' "$log" ;;
        play) grep -q '^PASS five built districts' "$log" && grep -q '^PASS chapter menu' "$log" || exit 1 ;;
        windward) grep -q '^PASS charter desk' "$log" || exit 1 ;;
        live) grep -q '^PASS real controls' "$log" ;;
        *) grep -q '^PASS' "$log" ;;
    esac
    grep -E '^PASS|^terrain ms' "$log"
}
run_check import --import
for suite in geography mandates migration districts rules province march regression terrain miniatures estuary compact ages wonders fields caravans passage music campaign endurance; do
    if [ "$suite" = migration ]; then
        run_check "$suite" -s "tests/$suite.gd" --quit-after 10 -- "$@"
    else
        run_check "$suite" -s "tests/$suite.gd" --quit-after 10
    fi
done
run_check play --quit-after 3900 -- --qa
run_check live --quit-after 4200 -- --qa --chronicle
run_check windward --quit-after 1300 -- --qa --windward
echo "PASS 23 suites"
