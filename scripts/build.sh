#!/usr/bin/env bash
# Usage: scripts/build.sh <mac|pe|array|top>
set -euo pipefail
cd "$(dirname "$0")/.."

ARRAY="rtl/processing_element.sv rtl/systolic_array_4x4.sv"
extra=()
case "${1:-}" in
    mac)   top=tb_mac_pe;             src="rtl/mac_pe.sv" ;;
    pe)    top=tb_processing_element; src="rtl/processing_element.sv" ;;
    array) top=tb_systolic_array;     src="$ARRAY" ;;
    top)   top=tb_npu_top
           src="$ARRAY rtl/systolic_controller.sv rtl/npu_top.sv tb/dpi_interface.sv tb/scoreboard.sv"
           # Absolute path: the C++ step runs inside the build directory.
           extra=("$PWD/c_model/reference_model.c") ;;
    *)     echo "usage: $0 <mac|pe|array|top>" >&2; exit 2 ;;
esac

mkdir -p sim/build sim/waves
log="sim/build/$top.log"
# -Wall with no -Wno-* flags: any warning stops the build.
# shellcheck disable=SC2086
if ! verilator --binary --timing --trace -Wall --top-module "$top" \
        --Mdir "sim/build/$top" $src "tb/$top.sv" "${extra[@]}" > "$log" 2>&1; then
    cat "$log" >&2
    exit 1
fi
echo "built $top"
