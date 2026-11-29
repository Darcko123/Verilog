# Simulación con Icarus Verilog.
#
#   make test            compila y ejecuta todos los testbenches
#   make test VCD=1      ídem, generando los .vcd en build/
#   make sim M=hello     compila y ejecuta un solo TB, con VCD
#   make clean           borra build/

IVERILOG ?= iverilog
VVP      ?= vvp
BUILD    := build
# fpga/*/ (con barra) solo casa con directorios, no con fpga/README.md
MODDIRS  := $(wildcard modules/*) $(wildcard fpga/*/)
INCDIRS  := $(foreach d,$(MODDIRS),-y $(d))
TBS      := $(sort $(wildcard modules/*/*_tb.v fpga/*/*_tb.v))
VCDFLAGS := $(if $(VCD),+vcd,)

.PHONY: test sim clean help

test: | $(BUILD)
	@set -e; \
	if [ -z "$(TBS)" ]; then echo "No hay testbenches en modules/ ni en fpga/"; exit 1; fi; \
	passed=""; failed=""; \
	for tb in $(TBS); do \
		name=$$(basename "$$tb" .v); \
		log="$(CURDIR)/$(BUILD)/$$name.log"; \
		if $(IVERILOG) -o $(BUILD)/$$name.vvp $(INCDIRS) "$$tb" >"$$log" 2>&1 \
		   && (cd $(BUILD) && $(VVP) $$name.vvp $(VCDFLAGS)) >>"$$log" 2>&1 \
		   && grep -q '^PASS$$' "$$log" \
		   && ! grep -q 'FAIL' "$$log"; then \
			echo "$$name ... PASS"; \
			passed="$$passed $$name"; \
		else \
			echo "$$name ... FAIL"; \
			cat "$$log"; \
			failed="$$failed $$name"; \
		fi; \
	done; \
	echo "Resumen: $$(echo $$passed | wc -w) PASS, $$(echo $$failed | wc -w) FAIL"; \
	echo "  PASS:$$passed"; \
	if [ -n "$$failed" ]; then echo "  FAIL:$$failed"; fi; \
	test -z "$$failed"

sim: | $(BUILD)
	@set -e; \
	if [ -z "$(M)" ]; then echo "Uso: make sim M=<modulo>"; exit 1; fi; \
	tb=$$(find modules fpga -name '$(M)_tb.v' -print -quit); \
	if [ -z "$$tb" ]; then echo "No se encontró el testbench de $(M)"; exit 1; fi; \
	name="$(M)_tb"; \
	$(IVERILOG) -o $(BUILD)/$$name.vvp $(INCDIRS) "$$tb"; \
	(cd $(BUILD) && $(VVP) $$name.vvp +vcd); \
	echo "VCD: $(BUILD)/$$name.vcd"

$(BUILD):
	mkdir -p $(BUILD)

clean:
	rm -rf $(BUILD)

help:
	@echo "Objetivos: test [VCD=1], sim M=<modulo>, clean"
