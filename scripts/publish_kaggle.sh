#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAGE="$ROOT/.kaggle_stage"

rm -rf "$STAGE"
mkdir -p "$STAGE"
cp "$ROOT/hierarchical_agentic_robotics.ipynb" "$STAGE/"
cp "$ROOT/kaggle/kernel-metadata.json" "$STAGE/"

kaggle kernels push -p "$STAGE"
kaggle kernels status schlancer/hierarchical-agentic-robotics
