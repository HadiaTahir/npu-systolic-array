#!/usr/bin/env bash
# Reproduces the original bring-up failure, then shows the same wiring passing.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p sim/build

sim() {  # sim <top> <source files and flags...>
    local top=$1 dir log; shift
    dir=sim/build/isolate; log=sim/build/isolate.log
    rm -rf "$dir"
    verilator --binary --timing -Wall --top-module "$top" --Mdir "$dir" "$@" > "$log" 2>&1 \
        || { cat "$log" >&2; exit 1; }
    "$dir/V$top" | grep -v finish
}

verilator --version
echo "== Minimal case: write only array elements from an initial block"
sim array_element_drive debug/array_element_drive.sv
echo "== Minimal case: same, plus one whole-vector write first"
sim array_element_drive +define+WHOLE_VECTOR debug/array_element_drive.sv
for n in 1 2 4; do
    echo "== ${n}x${n} array, element writes from an initial block"
    sim isolate_array -GN=$n +define+ELEMENT_DRIVE rtl/processing_element.sv debug/isolate_array.sv
    echo "== ${n}x${n} array, same wiring, registered driver"
    sim isolate_array -GN=$n rtl/processing_element.sv debug/isolate_array.sv
done
