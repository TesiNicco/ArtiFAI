#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Running core checks..."
"$ROOT_DIR/scripts/run_core_checks.sh"

echo "Running dataset validation..."
swift "$ROOT_DIR/scripts/validate_dataset.swift" "$ROOT_DIR"

echo "All quality checks passed."
