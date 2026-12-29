#!/usr/bin/env bash
# Usage: scripts/run_sim.sh <mac|pe|array|top|all> [simulator args, e.g. +trace]
# Exits non-zero if a build or a test fails.
set -euo pipefail
cd "$(dirname "$0")/.."

target="${1:-all}"; shift || true
case "$target" in
    all)   for t in mac pe array top; do scripts/run_sim.sh "$t" "$@"; done; exit 0 ;;
    mac)   top=tb_mac_pe ;;
    pe)    top=tb_processing_element ;;
    array) top=tb_systolic_array ;;
    top)   top=tb_npu_top ;;
    *)     echo "usage: $0 <mac|pe|array|top|all> [+trace]" >&2; exit 2 ;;
esac

scripts/build.sh "$target"
"sim/build/$top/V$top" "$@"
