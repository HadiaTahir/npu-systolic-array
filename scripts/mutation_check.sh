#!/usr/bin/env bash
# Plants one bug at a time in a copy of the RTL. Each must make a test FAIL.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
survived=0

mutate() {  # mutate <test> <file> <sed expression> <description>
    rm -rf "$work/p"; mkdir "$work/p"
    cp -r rtl tb c_model scripts "$work/p/"
    sed -i "$3" "$work/p/$2"
    if cmp -s "$2" "$work/p/$2"; then echo "ERROR    mutation did not apply: $4"; exit 1; fi
    if ! (cd "$work/p" && scripts/build.sh "$1" > /dev/null 2>&1); then
        echo "ERROR    mutant does not build: $4"; exit 1
    fi
    if (cd "$work/p" && scripts/run_sim.sh "$1" > /dev/null 2>&1); then
        echo "SURVIVED $1: $4"; survived=$((survived + 1))
    else
        echo "caught   $1: $4"
    fi
}

PE=rtl/processing_element.sv ARR=rtl/systolic_array_4x4.sv
CTL=rtl/systolic_controller.sv TOP=rtl/npu_top.sv
mutate mac   rtl/mac_pe.sv 's/{{8{a\[7\]}}, a}/{8'"'"'d0, a}/'      "A treated as unsigned"
mutate pe    $PE  's/a_valid_in && b_valid_in/a_valid_in || b_valid_in/' "accumulate on either valid"
mutate array $PE  's/{{16{product\[15\]}}, product}/{16'"'"'d0, product}/' "product not sign-extended"
mutate array $PE  's/a_valid_in && b_valid_in/a_valid_in || b_valid_in/' "accumulate on either valid"
# In the array a stale valid alone is harmless: reset also zeroes the operands,
# so it only adds 0 x 0. That bug is checked on the PE; the array check removes
# the whole forwarding flush.
mutate pe    $PE  's/a_valid_out <= 0/a_valid_out <= a_valid_in/'    "reset does not flush A valid"
mutate array $PE  's/\([a-z_]*\)_out <= 0/\1_out <= \1_in/'      "reset flushes no forwarding register"
mutate array $PE  's/            if (clear)/            if (clear \&\& !a_valid_in)/' "clear loses to valid"
mutate array $ARR 's/(c_out\[i\]\[j\])/(c_out[j][i])/'               "output transposed"
mutate top   $CTL "s/LAST_CYCLE = 4'd9/LAST_CYCLE = 4'd8/"           "stops one cycle early"
mutate top   $CTL "s/LAST_CYCLE = 4'd9/LAST_CYCLE = 4'd10/"          "one cycle too long"
mutate top   $CTL 's/array_clear = (state == CLEAR)/array_clear = (state == CLEAR) \&\& !result_valid \&\& cycle == 0/' "clear skipped on later runs"
mutate top   $CTL 's/start && !busy/start/'                          "operands reloaded while busy"
mutate top   $TOP 's/b_reg\[k\]\[i\]/b_reg[i][k]/'                   "B transposed"
echo
if [ "$survived" -ne 0 ]; then echo "$survived mutant(s) survived"; exit 1; fi
echo "all mutants caught"
