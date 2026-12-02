#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAGE="$ROOT/.kaggle_stage"

NOTEBOOK="${1:-hierarchical_agentic_robotics.ipynb}"
METADATA="${2:-kaggle/kernel-metadata.json}"

KERNEL_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["id"])' "$ROOT/$METADATA")"

rm -rf "$STAGE"
mkdir -p "$STAGE"
cp "$ROOT/$NOTEBOOK" "$STAGE/"
cp "$ROOT/$METADATA" "$STAGE/kernel-metadata.json"

kaggle kernels push -p "$STAGE"
kaggle kernels status "$KERNEL_ID"
