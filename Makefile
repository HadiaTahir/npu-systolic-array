.PHONY: all test mac pe array top cmodel waves isolate mutation clean help

all: test

help:
	@echo "make test      every test: C model, MAC, PE, 4x4 array, npu_top"
	@echo "make mac|pe|array|top|cmodel   one test"
	@echo "make waves     write sim/waves/*.vcd for GTKWave"
	@echo "make isolate   reproduce the original bring-up failure and its fix"
	@echo "make mutation  plant RTL bugs and confirm the tests catch them"
	@echo "make clean     remove generated files"

test: cmodel mac pe array top
	@echo "ALL TESTS PASSED"

mac pe array top:
	@scripts/run_sim.sh $@

cmodel:
	@mkdir -p sim/build
	@gcc -std=c11 -Wall -Wextra -Wconversion -Werror c_model/reference_model.c \
	    c_model/test_reference_model.c -o sim/build/test_reference_model
	@sim/build/test_reference_model

waves:
	@scripts/run_sim.sh array +trace > /dev/null
	@scripts/run_sim.sh top +trace +n=5 > /dev/null
	@ls -l sim/waves/*.vcd

isolate:
	@scripts/isolate.sh

mutation:
	@scripts/mutation_check.sh

clean:
	@scripts/clean.sh
