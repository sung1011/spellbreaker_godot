#!/usr/bin/env bash
set -euo pipefail

GODOT_BIN="${GODOT_BIN:-godot}"
if ! command -v "${GODOT_BIN}" >/dev/null 2>&1; then
  if [ -x "${HOME}/.local/bin/godot" ]; then
    GODOT_BIN="${HOME}/.local/bin/godot"
  fi
fi

echo "=== [QA Gate 1/3] 100% CJK Web Font Coverage Check ==="
python3 tools/check_font_coverage.py

run_godot_scene_strict() {
  local label="$1"
  local scene_path="$2"
  local log_file
  log_file="$(mktemp)"

  echo ""
  echo "=== ${label} (${scene_path}) ==="
  set +e
  "${GODOT_BIN}" --headless --path . "${scene_path}" >"${log_file}" 2>&1
  local rc=$?
  set -e
  cat "${log_file}"

  # Zero-tolerance check for GDScript runtime/compile/parse errors & test failures
  if grep -E "(SCRIPT ERROR:|Parse Error:|Compile Error:|ASSERTION FAILED:|\[FAIL\])" "${log_file}" >/dev/null; then
    echo ""
    echo "[STRICT QA FAIL] Detected script/parse error or failed assertion in ${scene_path}!" >&2
    rm -f "${log_file}"
    return 1
  fi

  rm -f "${log_file}"
  if [ "${rc}" -ne 0 ]; then
    echo "[STRICT QA FAIL] ${scene_path} exited with status ${rc}" >&2
    return "${rc}"
  fi
  return 0
}

echo ""
echo "=== [QA Gate 2/3] Godot Project Import ==="
"${GODOT_BIN}" --headless --path . --import

run_godot_scene_strict "[QA Gate 3a] Smoke Tests" "res://tests/smoke_test.tscn"
run_godot_scene_strict "[QA Gate 3b] Unit & Integration Tests" "res://tests/unit_tests.tscn"

if [ -f "tests/balance_audit.tscn" ]; then
  run_godot_scene_strict "[QA Gate 3c] Combat Balance Audit" "res://tests/balance_audit.tscn"
fi

echo ""
echo "=== ALL STRICT QA GATES PASSED (0 SCRIPT ERRORS, 100% FONT COVERAGE) ==="
