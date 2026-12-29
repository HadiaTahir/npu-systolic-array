#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf sim/build sim/waves obj_dir
mkdir -p sim/build sim/waves
touch sim/build/.gitkeep sim/waves/.gitkeep
