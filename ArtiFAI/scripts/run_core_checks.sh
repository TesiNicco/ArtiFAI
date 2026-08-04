#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_BIN="/tmp/artifai_core_checks"

swiftc \
  "$ROOT_DIR/Models/ArtworkRecord.swift" \
  "$ROOT_DIR/Models/GameRound.swift" \
  "$ROOT_DIR/Models/QuizMode.swift" \
  "$ROOT_DIR/Services/GameEngine.swift" \
  "$ROOT_DIR/Services/L10n.swift" \
  "$ROOT_DIR/Services/TSVParser.swift" \
  "$ROOT_DIR/ViewModels/SettingsViewModel.swift" \
  "$ROOT_DIR/scripts/CoreChecks.swift" \
  -o "$OUT_BIN"

"$OUT_BIN"
