CA65 ?= ca65
LD65 ?= ld65
PYTHON ?= python3
BUILD ?= build
FIRMWARE := firmware
ROM := $(BUILD)/Sweet16PhoenixROM01.bin
include mk/modules.mk
OBJECTS := $(addprefix $(BUILD)/obj/,$(addsuffix .o,$(MODULES)))
INCLUDES := $(wildcard $(FIRMWARE)/*.inc)
GUEST_SOURCES := $(filter-out $(addprefix $(FIRMWARE)/,$(addsuffix .s,$(MODULES))),$(wildcard $(FIRMWARE)/*.s))
GUEST_OBJECTS := $(patsubst $(FIRMWARE)/%.s,$(BUILD)/guest-obj/%.o,$(GUEST_SOURCES))

.DEFAULT_GOAL := all
.PHONY: all check test-objects test-integration probe api-status package clean
all: $(ROM)

$(BUILD)/obj/%.o: $(FIRMWARE)/%.s $(INCLUDES) mk/modules.mk Makefile
	mkdir -p "$(dir $@)"
	$(CA65) -g -I "$(FIRMWARE)" -o "$@" "$<"

$(ROM): $(OBJECTS) $(FIRMWARE)/rom.cfg
	$(LD65) -C "$(FIRMWARE)/rom.cfg" -m "$(BUILD)/phoenix.map" -Ln "$(BUILD)/phoenix.lbl" --dbgfile "$(BUILD)/phoenix.dbg" -o "$@" $(OBJECTS)

check: $(ROM)
	$(PYTHON) tools/api_catalog.py --rom "$(ROM)" --debug "$(BUILD)/phoenix.dbg" --output docs/API_STATUS.md --check
	$(PYTHON) tools/check_release.py --rom "$(ROM)"
	$(PYTHON) firmware/generate-font.py --check
	$(PYTHON) firmware/generate-font-rows.py --check
	$(PYTHON) firmware/generate-round-ellipse.py --check
	$(PYTHON) firmware/generate-cursor-phases.py --check
	$(PYTHON) firmware/generate-copy-bank-end.py --check

$(BUILD)/guest-obj/%.o: $(FIRMWARE)/%.s $(INCLUDES) Makefile
	mkdir -p "$(dir $@)"
	$(CA65) -I "$(FIRMWARE)" -o "$@" "$<"

test-objects: $(GUEST_OBJECTS)
	@echo "All guest test and benchmark sources assembled (not executed)."

test-integration:
	$(PYTHON) tools/run_sweet16_tests.py --sweet16 "$(SWEET16_DIR)" --ca65 "$(CA65)" --ld65 "$(LD65)"

probe:
	$(PYTHON) tools/run_sweet16_tests.py --sweet16 "$(SWEET16_DIR)" --ca65 "$(CA65)" --ld65 "$(LD65)" --probe-only

api-status: $(ROM)
	$(PYTHON) tools/api_catalog.py --rom "$(ROM)" --debug "$(BUILD)/phoenix.dbg" --output docs/API_STATUS.md

package: check
	$(PYTHON) tools/package_release.py

clean:
	$(PYTHON) -c 'import shutil; shutil.rmtree("$(BUILD)", ignore_errors=True)'
