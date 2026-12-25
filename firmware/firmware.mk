CA65 ?= ca65
LD65 ?= ld65
FIRMWARE_DIR = projects/firmware
FIRMWARE_BUILD = build/firmware
FIRMWARE_ROM = $(FIRMWARE_BUILD)/Sweet16PhoenixROM01.bin
FIRMWARE_OBJECTS = $(FIRMWARE_BUILD)/phoenix.o $(FIRMWARE_BUILD)/monitor.o $(FIRMWARE_BUILD)/dispatch-fast.o $(FIRMWARE_BUILD)/toolbox.o $(FIRMWARE_BUILD)/qd-stack.o $(FIRMWARE_BUILD)/slot5.o $(FIRMWARE_BUILD)/handles.o $(FIRMWARE_BUILD)/handle-registry.o $(FIRMWARE_BUILD)/registry-free-order.o $(FIRMWARE_BUILD)/time.o $(FIRMWARE_BUILD)/time-write.o $(FIRMWARE_BUILD)/interrupts.o $(FIRMWARE_BUILD)/heartbeat.o $(FIRMWARE_BUILD)/boot-tools.o $(FIRMWARE_BUILD)/sane-lifecycle.o $(FIRMWARE_BUILD)/sane-fp.o $(FIRMWARE_BUILD)/sane-add.o $(FIRMWARE_BUILD)/sane-single.o $(FIRMWARE_BUILD)/sane-compare.o $(FIRMWARE_BUILD)/sane-muldiv.o $(FIRMWARE_BUILD)/sane-round.o $(FIRMWARE_BUILD)/sound-tools.o $(FIRMWARE_BUILD)/firmware-environment.o $(FIRMWARE_BUILD)/user-ids.o $(FIRMWARE_BUILD)/tool-locator.o $(FIRMWARE_BUILD)/tool-work-areas.o $(FIRMWARE_BUILD)/scheduler.o $(FIRMWARE_BUILD)/firmware-entry.o $(FIRMWARE_BUILD)/compact-memory.o $(FIRMWARE_BUILD)/compact-select.o $(FIRMWARE_BUILD)/block-move-fast.o $(FIRMWARE_BUILD)/ordinary-alloc-batch.o $(FIRMWARE_BUILD)/masked-fill320.o $(FIRMWARE_BUILD)/scan-bank-run.o $(FIRMWARE_BUILD)/resize-scan.o $(FIRMWARE_BUILD)/set-handle-size.o $(FIRMWARE_BUILD)/realloc-handle.o $(FIRMWARE_BUILD)/handle-to-pointer.o $(FIRMWARE_BUILD)/battery-ram.o $(FIRMWARE_BUILD)/integer-math.o $(FIRMWARE_BUILD)/handle-properties.o $(FIRMWARE_BUILD)/find-handle.o $(FIRMWARE_BUILD)/decimal-conversion.o $(FIRMWARE_BUILD)/decimal-input.o $(FIRMWARE_BUILD)/bram-setup.o $(FIRMWARE_BUILD)/tool-versions.o $(FIRMWARE_BUILD)/desk-manager.o $(FIRMWARE_BUILD)/memory-compat.o $(FIRMWARE_BUILD)/oom.o $(FIRMWARE_BUILD)/text-tools.o $(FIRMWARE_BUILD)/dispatch-two.o $(FIRMWARE_BUILD)/event-manager.o $(FIRMWARE_BUILD)/tool-helpers.o $(FIRMWARE_BUILD)/event-queue.o $(FIRMWARE_BUILD)/event-state.o $(FIRMWARE_BUILD)/event-retrieve.o $(FIRMWARE_BUILD)/quickdraw.o $(FIRMWARE_BUILD)/quickdraw-cursor.o $(FIRMWARE_BUILD)/cursor-render.o $(FIRMWARE_BUILD)/cursor-refresh.o $(FIRMWARE_BUILD)/cursor-disjoint.o $(FIRMWARE_BUILD)/cursor-packed-words.o $(FIRMWARE_BUILD)/cursor-verified.o $(FIRMWARE_BUILD)/cursor-phase-data.o $(FIRMWARE_BUILD)/cursor-packed.o $(FIRMWARE_BUILD)/quickdraw-regions.o $(FIRMWARE_BUILD)/property-scalars.o $(FIRMWARE_BUILD)/quickdraw-properties.o $(FIRMWARE_BUILD)/quickdraw-text.o $(FIRMWARE_BUILD)/quickdraw-video.o $(FIRMWARE_BUILD)/quickdraw-random.o $(FIRMWARE_BUILD)/region-boolean.o $(FIRMWARE_BUILD)/region-sweep-layout.o $(FIRMWARE_BUILD)/region-rectangles.o $(FIRMWARE_BUILD)/region-queries.o $(FIRMWARE_BUILD)/region-render.o $(FIRMWARE_BUILD)/region-spans.o $(FIRMWARE_BUILD)/line-render.o $(FIRMWARE_BUILD)/multiply-small.o $(FIRMWARE_BUILD)/special-solid.o $(FIRMWARE_BUILD)/rectangle-render.o $(FIRMWARE_BUILD)/round-ellipse-data.o $(FIRMWARE_BUILD)/round-rect.o $(FIRMWARE_BUILD)/fill-packed.o $(FIRMWARE_BUILD)/paint-pixels.o $(FIRMWARE_BUILD)/scroll-rect.o $(FIRMWARE_BUILD)/scroll-simple.o $(FIRMWARE_BUILD)/packed-banks.o $(FIRMWARE_BUILD)/pixel-copy.o $(FIRMWARE_BUILD)/packed-copy-words.o $(FIRMWARE_BUILD)/text-proof.o $(FIRMWARE_BUILD)/text-run.o $(FIRMWARE_BUILD)/text-render.o $(FIRMWARE_BUILD)/text-packed.o $(FIRMWARE_BUILD)/font-rows.o $(FIRMWARE_BUILD)/font-row-data.o $(FIRMWARE_BUILD)/text-narrow-words.o $(FIRMWARE_BUILD)/text-word-blend.o $(FIRMWARE_BUILD)/outline-cache-proof.o $(FIRMWARE_BUILD)/text-packed-words.o $(FIRMWARE_BUILD)/text-buffers.o $(FIRMWARE_BUILD)/icon-render.o $(FIRMWARE_BUILD)/icon-packed.o $(FIRMWARE_BUILD)/rect-math.o $(FIRMWARE_BUILD)/phoenix-font.o $(FIRMWARE_BUILD)/phoenix-cursor.o $(FIRMWARE_BUILD)/system-failure.o
FIRMWARE_TEST_DISK = $(FIRMWARE_BUILD)/PhoenixBootTest.hdv
FIRMWARE_TEST_DISK_OBJECTS = $(FIRMWARE_BUILD)/disk-test.o $(FIRMWARE_BUILD)/toolbox-test.o
FIRMWARE_FRAMEWORKS = -framework Cocoa -framework AudioToolbox -framework GameController -framework Metal -framework QuartzCore -framework WebKit -lsqlite3 -lcurl -lz

.PHONY: firmware firmware-test-disk test-firmware
firmware: $(FIRMWARE_ROM)
	cp -X "$(FIRMWARE_ROM)" "$(PHOENIX_ROM)"

firmware-test-disk: $(FIRMWARE_TEST_DISK)

$(FIRMWARE_BUILD)/disk-slot5-test.o: $(FIRMWARE_DIR)/disk-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D SLOT5_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/PhoenixSlot5BootTest.hdv: $(FIRMWARE_BUILD)/disk-slot5-test.o $(FIRMWARE_BUILD)/toolbox-test.o $(FIRMWARE_DIR)/disk-test.cfg
	$(LD65) -C "$(FIRMWARE_DIR)/disk-test.cfg" -Ln "$(FIRMWARE_BUILD)/slot5-test.lbl" -o "$@" $(filter %.o,$^)
	printf '\000' | dd of="$@" bs=1 seek=819199 conv=notrunc 2>/dev/null

$(FIRMWARE_DIR)/phoenix-font.s: $(FIRMWARE_DIR)/generate-font.py $(FIRMWARE_DIR)/resources/unscii-8.hex
	python3 "$(FIRMWARE_DIR)/generate-font.py"

$(FIRMWARE_BUILD)/%.o: $(FIRMWARE_DIR)/%.s $(FIRMWARE_DIR)/firmware.mk $(FIRMWARE_DIR)/handle-return.inc $(FIRMWARE_DIR)/handle-layout.inc $(FIRMWARE_DIR)/handle-registry.inc $(FIRMWARE_DIR)/event-frame.inc $(FIRMWARE_DIR)/event-input.inc $(FIRMWARE_DIR)/graphics-frame.inc $(FIRMWARE_DIR)/tool-context.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -o "$@" "$<"

$(FIRMWARE_ROM): $(FIRMWARE_OBJECTS) $(FIRMWARE_DIR)/rom.cfg $(FIRMWARE_DIR)/firmware.mk
	$(LD65) -C "$(FIRMWARE_DIR)/rom.cfg" -o "$@" $(FIRMWARE_OBJECTS)

$(FIRMWARE_TEST_DISK): $(FIRMWARE_TEST_DISK_OBJECTS) $(FIRMWARE_DIR)/disk-test.cfg $(FIRMWARE_DIR)/firmware.mk
	$(LD65) -C "$(FIRMWARE_DIR)/disk-test.cfg" -o "$@" $(FIRMWARE_TEST_DISK_OBJECTS)

$(FIRMWARE_BUILD)/monitor-test.bin: $(FIRMWARE_BUILD)/monitor-test.o $(FIRMWARE_DIR)/firmware.mk
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

# Reuse the Cocoa smoke frontend with a test-only callback in a separate binary.
$(FIRMWARE_BUILD)/test-interface.o: $(MACOS_DIR)/interface.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DRunEmulationSmokeTest=RunFirmwareMonitorTest -c "$<" -o "$@"

$(FIRMWARE_BUILD)/test-monitor: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-monitor.c $(FIRMWARE_BUILD)/test-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-monitor.c $(FIRMWARE_BUILD)/test-interface.o -o "$@"

$(FIRMWARE_BUILD)/test-rom-interface.o: $(MACOS_DIR)/interface.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DRunEmulationSmokeTest=RunROMSelectionTest -c "$<" -o "$@"

$(FIRMWARE_BUILD)/test-rom-selection: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-rom-selection.c $(FIRMWARE_BUILD)/test-rom-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-rom-selection.c $(FIRMWARE_BUILD)/test-rom-interface.o -o "$@"

$(FIRMWARE_BUILD)/services-test.bin: $(FIRMWARE_BUILD)/services-test.o $(FIRMWARE_BUILD)/heartbeat-test.o $(FIRMWARE_BUILD)/boot-tools-test.o $(FIRMWARE_BUILD)/environment-test.o $(FIRMWARE_BUILD)/user-ids-test.o $(FIRMWARE_BUILD)/handles-test.o $(FIRMWARE_BUILD)/tool-locator-test.o $(FIRMWARE_BUILD)/busy-flag-test.o $(FIRMWARE_BUILD)/os-bootstrap-test.o $(FIRMWARE_BUILD)/compact-memory-test.o $(FIRMWARE_BUILD)/integer-math-test.o $(FIRMWARE_BUILD)/handle-properties-test.o $(FIRMWARE_BUILD)/find-handle-test.o $(FIRMWARE_BUILD)/decimal-conversion-test.o $(FIRMWARE_BUILD)/bram-setup-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" $^

$(FIRMWARE_BUILD)/test-services-interface.o: $(MACOS_DIR)/interface.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DRunEmulationSmokeTest=RunFirmwareServicesTest -DFE_GetClock=UnusedGetClock -c "$<" -o "$@"

$(FIRMWARE_BUILD)/test-services: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-services.c $(FIRMWARE_BUILD)/test-services-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-services.c $(FIRMWARE_BUILD)/test-services-interface.o -o "$@"

test-firmware: $(FIRMWARE_BUILD)/sound-poll-test.bin $(FIRMWARE_BUILD)/alloc-low-proof-test.bin $(FIRMWARE_BUILD)/compact-wide-test.bin $(FIRMWARE_BUILD)/long-divide-fast-test.bin $(FIRMWARE_BUILD)/masked-fill320-test.bin $(FIRMWARE_BUILD)/masked-fill320-crossing-test.bin $(FIRMWARE_BUILD)/compact-batch-test.bin $(FIRMWARE_BUILD)/compact-native-test.bin $(FIRMWARE_BUILD)/compact-overlap-test.bin $(FIRMWARE_BUILD)/block-move-fast-test.bin $(FIRMWARE_BUILD)/copy-bank-end-test.bin $(FIRMWARE_BUILD)/circle-round-rect-test.bin $(FIRMWARE_BUILD)/resize-catalog-test.bin $(FIRMWARE_BUILD)/text-string-test.bin $(FIRMWARE_BUILD)/small-round-rect-test.bin $(FIRMWARE_BUILD)/outline-cache-test.bin $(FIRMWARE_BUILD)/cursor-input-test.bin $(FIRMWARE_BUILD)/test-cursor-input $(FIRMWARE_BUILD)/fp816-test.bin $(FIRMWARE_BUILD)/quickdraw-contract-test.bin $(FIRMWARE_BUILD)/sound-streaming-test.bin $(FIRMWARE_BUILD)/toolbox-bridge-test.bin $(FIRMWARE_BUILD)/aligned-icon-test.bin $(FIRMWARE_BUILD)/aligned-palette-icon-test.bin $(FIRMWARE_BUILD)/outline-text-packed-test.bin $(FIRMWARE_BUILD)/outline-wide-text-packed-test.bin $(FIRMWARE_BUILD)/phase-fill-test.bin $(FIRMWARE_BUILD)/phase-fill-crossing-test.bin $(FIRMWARE_BUILD)/snapshot-copy-test.bin $(FIRMWARE_BUILD)/masked-fill-test.bin $(FIRMWARE_BUILD)/vertical-text-packed-test.bin $(FIRMWARE_BUILD)/xor-fill-test.bin $(FIRMWARE_BUILD)/packed-fill-test.bin $(FIRMWARE_BUILD)/startup-screen-test.bin $(FIRMWARE_BUILD)/round-rect-test.bin $(FIRMWARE_BUILD)/menu-services-test.bin $(FIRMWARE_BUILD)/pattern-text-packed-test.bin $(FIRMWARE_BUILD)/copy-spans-test.bin $(FIRMWARE_BUILD)/palette-icon-test.bin $(FIRMWARE_BUILD)/wide-text-packed-test.bin $(FIRMWARE_BUILD)/text-packed-test.bin $(FIRMWARE_BUILD)/cursor-packed-test.bin $(FIRMWARE_BUILD)/region-optimization-test.bin $(FIRMWARE_BUILD)/quickdraw-test.bin $(FIRMWARE_BUILD)/test-quickdraw $(FIRMWARE_BUILD)/master-pool-test.bin $(FIRMWARE_BUILD)/test-master-pools $(FIRMWARE_BUILD)/system-failure-test.bin $(FIRMWARE_BUILD)/test-system-failure $(FIRMWARE_BUILD)/PhoenixSlot5BootTest.hdv $(FIRMWARE_BUILD)/services-test.bin $(FIRMWARE_BUILD)/test-services $(FIRMWARE_ROM) $(FIRMWARE_TEST_DISK) $(APP)/Contents/MacOS/Sweet16 $(FIRMWARE_BUILD)/monitor-test.bin $(FIRMWARE_BUILD)/test-monitor
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/sound-poll-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/sound-poll-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/alloc-low-proof-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/alloc-low-proof-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-wide-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-wide-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/long-divide-fast-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/long-divide-fast-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill320-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill320-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill320-crossing-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill320-crossing-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-batch-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-batch-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-native-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-native-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-overlap-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/compact-overlap-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/block-move-fast-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/block-move-fast-test.bin"
	python3 "$(FIRMWARE_DIR)/generate-copy-bank-end.py" --check
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/copy-bank-end-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/copy-bank-end-test.bin"
	python3 "$(FIRMWARE_DIR)/generate-font.py" --check
	python3 "$(FIRMWARE_DIR)/generate-round-ellipse.py" --check
	python3 "$(FIRMWARE_DIR)/generate-cursor-phases.py" --check
	python3 "$(FIRMWARE_DIR)/generate-font-rows.py" --check
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/resize-catalog-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/resize-catalog-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/text-string-test.bin"
	PHOENIX_TEST_FRAME_LIMIT=24000 PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/text-string-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/circle-round-rect-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/circle-round-rect-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/small-round-rect-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/small-round-rect-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-cache-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-cache-test.bin"
	sh "$(FIRMWARE_DIR)/test-boot.sh" $(APP)/Contents/MacOS/Sweet16 "$(FIRMWARE_ROM)" \
		"$(FIRMWARE_TEST_DISK)" "$(LD65)" "$(FIRMWARE_DIR)" "$(FIRMWARE_BUILD)"
	"$(FIRMWARE_BUILD)/test-monitor" --smoke-test --phoenix "$(FIRMWARE_BUILD)/monitor-test.bin"

	"$(FIRMWARE_BUILD)/test-services" --smoke-test --phoenix "$(FIRMWARE_BUILD)/services-test.bin"

	"$(FIRMWARE_BUILD)/test-system-failure" --smoke-test --phoenix "$(FIRMWARE_BUILD)/system-failure-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-master-pools" --smoke-test --phoenix "$(FIRMWARE_BUILD)/master-pool-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-master-pools" --smoke-test --phoenix "$(FIRMWARE_BUILD)/master-pool-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/quickdraw-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/quickdraw-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/region-optimization-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/region-optimization-test.bin"

	PHOENIX_TEST_RAM_KIB=512 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/region-optimization-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/region-optimization-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/cursor-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/cursor-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/vertical-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/vertical-text-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-wide-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/outline-wide-text-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/text-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/wide-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/wide-text-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/aligned-icon-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/aligned-icon-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/aligned-palette-icon-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/aligned-palette-icon-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/palette-icon-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/palette-icon-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/copy-spans-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/copy-spans-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/pattern-text-packed-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/pattern-text-packed-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/round-rect-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/round-rect-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/xor-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/xor-fill-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/snapshot-copy-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/snapshot-copy-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/masked-fill-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/phase-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/phase-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/phase-fill-crossing-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/phase-fill-crossing-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/packed-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/packed-fill-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/startup-screen-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/startup-screen-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/menu-services-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/menu-services-test.bin"

	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-cursor-input" --smoke-test --phoenix "$(FIRMWARE_BUILD)/cursor-input-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 "$(FIRMWARE_BUILD)/test-cursor-input" --smoke-test --phoenix "$(FIRMWARE_BUILD)/cursor-input-test.bin"

# Native compatibility regressions, including IRQ-driven silent PCM streaming.
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/fp816-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/fp816-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/quickdraw-contract-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/quickdraw-contract-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/sound-streaming-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/sound-streaming-test.bin"
	PHOENIX_TEST_RAM_KIB=512 "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/toolbox-bridge-test.bin"
	PHOENIX_TEST_RAM_KIB=8192 PHOENIX_TEST_STACK=0x5fff "$(FIRMWARE_BUILD)/test-quickdraw" --smoke-test --phoenix "$(FIRMWARE_BUILD)/toolbox-bridge-test.bin"

# Optional research runner. Supply a disposable local disk and --phoenix or an Apple ROM.
.PHONY: firmware-gsos-probe
firmware-gsos-probe: $(FIRMWARE_BUILD)/gsos-probe $(FIRMWARE_BUILD)/gsos-version-query.bin

$(FIRMWARE_BUILD)/gsos-probe-interface.o: $(MACOS_DIR)/interface.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DFE_GetClock=ProbeFrontendGetClock -DRunEmulationSmokeTest=RunGSOSBootstrapProbe -c "$<" -o "$@"

$(FIRMWARE_BUILD)/gsos-probe-input.o: $(MACOS_DIR)/Input.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DFE_GetMouse=ProbeFrontendGetMouse -DFE_GetMouseDelta=ProbeFrontendGetMouseDelta -DFE_GetModifiers=ProbeFrontendGetModifiers -c "$<" -o "$@"

$(FIRMWARE_BUILD)/gsos-probe: $(CORE) $(filter-out $(MACOS_DIR)/interface.m $(MACOS_DIR)/Input.m,$(MACOS)) $(FIRMWARE_DIR)/gsos-probe.c $(FIRMWARE_BUILD)/gsos-probe-interface.o $(FIRMWARE_BUILD)/gsos-probe-input.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk $(PHOENIX_ROM)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m $(MACOS_DIR)/Input.m,$(MACOS)) $(FIRMWARE_DIR)/gsos-probe.c $(FIRMWARE_BUILD)/gsos-probe-interface.o $(FIRMWARE_BUILD)/gsos-probe-input.o -o "$@"

$(FIRMWARE_BUILD)/gsos-version-query.bin: $(FIRMWARE_BUILD)/gsos-version-query.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/system-failure-test.bin: $(FIRMWARE_BUILD)/system-failure-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/test-system-failure: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-system-failure.c $(FIRMWARE_BUILD)/test-services-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-system-failure.c $(FIRMWARE_BUILD)/test-services-interface.o -o "$@"

$(FIRMWARE_BUILD)/master-pool-test.bin: $(FIRMWARE_BUILD)/master-pool-test.o $(FIRMWARE_BUILD)/compatibility-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" $^

$(FIRMWARE_BUILD)/master-pool-test-interface.o: $(MACOS_DIR)/interface.m $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc \
		-DRunEmulationSmokeTest=RunFirmwareServicesTest -DFE_GetClock=UnusedGetClock -DFE_CheckMemorySize=UnusedCheckMemorySize -c "$<" -o "$@"

$(FIRMWARE_BUILD)/test-master-pools: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-master-pools.c $(FIRMWARE_BUILD)/master-pool-test-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-master-pools.c $(FIRMWARE_BUILD)/master-pool-test-interface.o -o "$@"

$(FIRMWARE_BUILD)/quickdraw-test.bin: $(FIRMWARE_BUILD)/quickdraw-test.o $(FIRMWARE_BUILD)/event-manager-test.o $(FIRMWARE_BUILD)/scroll-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" $^

$(FIRMWARE_BUILD)/test-quickdraw: $(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-quickdraw.c $(FIRMWARE_BUILD)/master-pool-test-interface.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m,$(MACOS)) $(FIRMWARE_DIR)/test-quickdraw.c $(FIRMWARE_BUILD)/master-pool-test-interface.o -o "$@"

$(FIRMWARE_BUILD)/gsos-animation-benchmark.bin: $(FIRMWARE_BUILD)/gsos-animation-benchmark.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/gsos-render-benchmark.bin: $(FIRMWARE_BUILD)/gsos-render-benchmark.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/gsos-scroll-benchmark.bin: $(FIRMWARE_BUILD)/gsos-scroll-benchmark.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/gsos-qd-benchmark.bin: $(FIRMWARE_BUILD)/gsos-qd-benchmark.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/region-optimization-test.o: $(FIRMWARE_DIR)/region-optimization-fixtures.inc

$(FIRMWARE_BUILD)/region-optimization-test.bin: $(FIRMWARE_BUILD)/region-optimization-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/cursor-packed-test.o: $(FIRMWARE_DIR)/cursor-packed-fixtures.inc

$(FIRMWARE_BUILD)/cursor-packed-test.bin: $(FIRMWARE_BUILD)/cursor-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/text-packed-test.o: $(FIRMWARE_DIR)/text-packed-fixtures.inc

$(FIRMWARE_BUILD)/text-packed-test.bin: $(FIRMWARE_BUILD)/text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/wide-text-packed-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/wide-text-packed-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D WIDE_TEXT_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/wide-text-packed-test.bin: $(FIRMWARE_BUILD)/wide-text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/palette-icon-test.o: $(FIRMWARE_DIR)/region-optimization-test.s $(FIRMWARE_DIR)/palette-icon-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D PALETTE_ICON_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/palette-icon-test.bin: $(FIRMWARE_BUILD)/palette-icon-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/copy-spans-test.o: $(FIRMWARE_DIR)/region-optimization-test.s $(FIRMWARE_DIR)/copy-spans-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D COPY_SPANS_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/copy-spans-test.bin: $(FIRMWARE_BUILD)/copy-spans-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/pattern-text-packed-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/pattern-text-packed-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D PATTERN_TEXT_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/pattern-text-packed-test.bin: $(FIRMWARE_BUILD)/pattern-text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/round-rect-test.o: $(FIRMWARE_DIR)/round-rect-fixtures.inc

$(FIRMWARE_BUILD)/round-rect-test.bin: $(FIRMWARE_BUILD)/round-rect-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/menu-services-test.bin: $(FIRMWARE_BUILD)/menu-services-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/startup-screen-test.bin: $(FIRMWARE_BUILD)/startup-screen-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/packed-fill-test.o: $(FIRMWARE_DIR)/packed-fill-fixtures.inc

$(FIRMWARE_BUILD)/packed-fill-test.bin: $(FIRMWARE_BUILD)/packed-fill-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/xor-fill-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/xor-fill-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D XOR_FILL_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/xor-fill-test.bin: $(FIRMWARE_BUILD)/xor-fill-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/vertical-text-packed-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/vertical-text-packed-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D VERTICAL_TEXT_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/vertical-text-packed-test.bin: $(FIRMWARE_BUILD)/vertical-text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/masked-fill-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/masked-fill-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D MASKED_FILL_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/masked-fill-test.bin: $(FIRMWARE_BUILD)/masked-fill-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/snapshot-copy-test.bin: $(FIRMWARE_BUILD)/snapshot-copy-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/phase-fill-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/phase-fill-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D MASKED_FILL_TEST -D PHASE_FILL_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/phase-fill-test.bin: $(FIRMWARE_BUILD)/phase-fill-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/phase-fill-crossing-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/phase-fill-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D MASKED_FILL_TEST -D PHASE_FILL_TEST -D CROSSING_FILL_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/phase-fill-crossing-test.bin: $(FIRMWARE_BUILD)/phase-fill-crossing-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-text-packed-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/outline-text-packed-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D OUTLINE_TEXT_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-text-packed-test.bin: $(FIRMWARE_BUILD)/outline-text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-wide-text-packed-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/outline-wide-text-packed-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D OUTLINE_TEXT_TEST -D WIDE_TEXT_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-wide-text-packed-test.bin: $(FIRMWARE_BUILD)/outline-wide-text-packed-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/aligned-icon-test.o: $(FIRMWARE_DIR)/region-optimization-test.s $(FIRMWARE_DIR)/aligned-icon-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D ALIGNED_ICON_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/aligned-icon-test.bin: $(FIRMWARE_BUILD)/aligned-icon-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/aligned-palette-icon-test.o: $(FIRMWARE_DIR)/region-optimization-test.s $(FIRMWARE_DIR)/aligned-palette-icon-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D ALIGNED_ICON_TEST -D PALETTE_ICON_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/aligned-palette-icon-test.bin: $(FIRMWARE_BUILD)/aligned-palette-icon-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/fp816-test.o: $(FIRMWARE_DIR)/fp816-fixtures.inc

$(FIRMWARE_BUILD)/fp816-test.bin: $(FIRMWARE_BUILD)/fp816-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/quickdraw-contract-test.bin: $(FIRMWARE_BUILD)/quickdraw-contract-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/sound-streaming-test.bin: $(FIRMWARE_BUILD)/sound-streaming-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/toolbox-bridge-test.bin: $(FIRMWARE_BUILD)/toolbox-bridge-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/cursor-input-test.bin: $(FIRMWARE_BUILD)/cursor-input-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/test-cursor-input: $(CORE) $(filter-out $(MACOS_DIR)/interface.m $(MACOS_DIR)/Input.m,$(MACOS)) $(FIRMWARE_DIR)/test-cursor-input.c $(FIRMWARE_BUILD)/master-pool-test-interface.o $(FIRMWARE_BUILD)/gsos-probe-input.o $(HEADERS) Makefile $(FIRMWARE_DIR)/firmware.mk
	$(CC) $(CPPFLAGS) $(CFLAGS) $(INCLUDES) -fobjc-arc $(FIRMWARE_FRAMEWORKS) \
		$(CORE) $(filter-out $(MACOS_DIR)/interface.m $(MACOS_DIR)/Input.m,$(MACOS)) $(FIRMWARE_DIR)/test-cursor-input.c $(FIRMWARE_BUILD)/master-pool-test-interface.o $(FIRMWARE_BUILD)/gsos-probe-input.o -o "$@"


$(FIRMWARE_BUILD)/small-round-rect-test.o: $(FIRMWARE_DIR)/round-rect-test.s $(FIRMWARE_DIR)/small-round-rect-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D SMALL_ROUND_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/small-round-rect-test.bin: $(FIRMWARE_BUILD)/small-round-rect-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-cache-test.o: $(FIRMWARE_DIR)/text-packed-test.s $(FIRMWARE_DIR)/outline-text-packed-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D OUTLINE_TEXT_TEST -D OUTLINE_CACHE_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/outline-cache-test.bin: $(FIRMWARE_BUILD)/outline-cache-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/text-string-test.bin: $(FIRMWARE_BUILD)/text-string-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/resize-catalog-test.bin: $(FIRMWARE_BUILD)/resize-catalog-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/circle-round-rect-test.o: $(FIRMWARE_DIR)/round-rect-test.s $(FIRMWARE_DIR)/circle-round-rect-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D CIRCLE_ROUND_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/circle-round-rect-test.bin: $(FIRMWARE_BUILD)/circle-round-rect-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/copy-bank-end-test.o: $(FIRMWARE_DIR)/copy-bank-end-test.s $(FIRMWARE_DIR)/copy-bank-end-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -o "$@" "$<"

$(FIRMWARE_BUILD)/copy-bank-end-test.bin: $(FIRMWARE_BUILD)/copy-bank-end-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

# Memory and 320-mode loading-path regression oracles.
$(FIRMWARE_BUILD)/masked-fill320-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/firmware.mk $(FIRMWARE_DIR)/masked-fill320-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D MASKED_FILL_TEST -D MASKED_FILL320_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/masked-fill320-test.bin: $(FIRMWARE_BUILD)/masked-fill320-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/masked-fill320-crossing-test.o: $(FIRMWARE_DIR)/packed-fill-test.s $(FIRMWARE_DIR)/firmware.mk $(FIRMWARE_DIR)/masked-fill320-fixtures.inc
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D MASKED_FILL_TEST -D MASKED_FILL320_TEST -D CROSSING_FILL_TEST -o "$@" "$<"

$(FIRMWARE_BUILD)/masked-fill320-crossing-test.bin: $(FIRMWARE_BUILD)/masked-fill320-crossing-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-batch-test.o: $(FIRMWARE_DIR)/compact-batch-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65)  -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-batch-test.bin: $(FIRMWARE_BUILD)/compact-batch-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-native-test.o: $(FIRMWARE_DIR)/compact-batch-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D NATIVE_COMPACT_STACK -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-native-test.bin: $(FIRMWARE_BUILD)/compact-native-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-overlap-test.o: $(FIRMWARE_DIR)/compact-batch-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D OVERLAP_COMPACT_STACK -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-overlap-test.bin: $(FIRMWARE_BUILD)/compact-overlap-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/block-move-fast-test.o: $(FIRMWARE_DIR)/block-move-fast-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65)  -o "$@" "$<"

$(FIRMWARE_BUILD)/block-move-fast-test.bin: $(FIRMWARE_BUILD)/block-move-fast-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"


$(FIRMWARE_BUILD)/long-divide-fast-test.o: $(FIRMWARE_DIR)/long-divide-fast-test.s $(FIRMWARE_DIR)/long-divide-fast-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	$(CA65) -o "$@" "$<"
$(FIRMWARE_BUILD)/long-divide-fast-test.bin: $(FIRMWARE_BUILD)/long-divide-fast-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/sound-poll-test.o: $(FIRMWARE_DIR)/sound-poll-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -I "$(FIRMWARE_DIR)" -o "$@" "$<"

$(FIRMWARE_BUILD)/sound-poll-test.bin: $(FIRMWARE_BUILD)/sound-poll-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/alloc-low-proof-test.o: $(FIRMWARE_DIR)/alloc-low-proof-test.s $(FIRMWARE_DIR)/alloc-low-proof-fixtures.inc $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -I "$(FIRMWARE_DIR)" -o "$@" "$<"

$(FIRMWARE_BUILD)/alloc-low-proof-test.bin: $(FIRMWARE_BUILD)/alloc-low-proof-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-wide-test.o: $(FIRMWARE_DIR)/compact-batch-test.s $(FIRMWARE_DIR)/firmware.mk
	mkdir -p "$(FIRMWARE_BUILD)"
	$(CA65) -D WIDE_COMPACT_TEST -I "$(FIRMWARE_DIR)" -o "$@" "$<"

$(FIRMWARE_BUILD)/compact-wide-test.bin: $(FIRMWARE_BUILD)/compact-wide-test.o
	$(LD65) -t none --start-addr 0x0800 -o "$@" "$<"
