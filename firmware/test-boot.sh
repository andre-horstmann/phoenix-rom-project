#!/bin/sh
set -eu

emulator=$1
rom=$2
disk=$3
linker=$4
source_dir=$5
build_dir=$6

test "$(wc -c < "$rom")" -eq 131072
test "$(wc -c < "$disk")" -eq 1024

scratch=$(mktemp -d "${TMPDIR:-/tmp}/sweet16-firmware.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
"$linker" -C "$source_dir/rom.cfg" -Ln "$scratch/phoenix.lbl" -o "$scratch/phoenix.bin" \
    "$build_dir/phoenix.o" "$build_dir/monitor.o" "$build_dir/dispatch-fast.o" "$build_dir/toolbox.o" "$build_dir/qd-stack.o" "$build_dir/slot5.o" "$build_dir/handles.o" "$build_dir/handle-registry.o" "$build_dir/registry-free-order.o" "$build_dir/time.o" "$build_dir/time-write.o" "$build_dir/interrupts.o" "$build_dir/heartbeat.o" "$build_dir/boot-tools.o" "$build_dir/sane-lifecycle.o" "$build_dir/sane-fp.o" "$build_dir/sane-add.o" "$build_dir/sane-single.o" "$build_dir/sane-compare.o" "$build_dir/sane-muldiv.o" "$build_dir/sane-round.o" "$build_dir/sound-tools.o" "$build_dir/firmware-environment.o" "$build_dir/user-ids.o" "$build_dir/tool-locator.o" "$build_dir/tool-work-areas.o" "$build_dir/scheduler.o" "$build_dir/firmware-entry.o" "$build_dir/compact-memory.o" "$build_dir/compact-select.o" "$build_dir/block-move-fast.o" "$build_dir/ordinary-alloc-batch.o" "$build_dir/masked-fill320.o" "$build_dir/scan-bank-run.o" "$build_dir/resize-scan.o" "$build_dir/set-handle-size.o" "$build_dir/realloc-handle.o" "$build_dir/handle-to-pointer.o" "$build_dir/battery-ram.o" "$build_dir/integer-math.o" "$build_dir/handle-properties.o" "$build_dir/find-handle.o" "$build_dir/decimal-conversion.o" "$build_dir/decimal-input.o" "$build_dir/bram-setup.o" "$build_dir/tool-versions.o" "$build_dir/desk-manager.o" "$build_dir/memory-compat.o" "$build_dir/oom.o" "$build_dir/text-tools.o" "$build_dir/dispatch-two.o" "$build_dir/event-manager.o" "$build_dir/tool-helpers.o" "$build_dir/event-queue.o" "$build_dir/event-state.o" "$build_dir/event-retrieve.o" "$build_dir/quickdraw.o" "$build_dir/quickdraw-cursor.o" "$build_dir/cursor-render.o" "$build_dir/cursor-refresh.o" "$build_dir/cursor-disjoint.o" "$build_dir/cursor-packed-words.o" "$build_dir/cursor-verified.o" "$build_dir/cursor-phase-data.o" "$build_dir/cursor-packed.o" "$build_dir/quickdraw-regions.o" "$build_dir/property-scalars.o" "$build_dir/quickdraw-properties.o" "$build_dir/quickdraw-text.o" "$build_dir/quickdraw-video.o" "$build_dir/quickdraw-random.o" "$build_dir/region-boolean.o" "$build_dir/region-sweep-layout.o" "$build_dir/region-rectangles.o" "$build_dir/region-queries.o" "$build_dir/region-render.o" "$build_dir/region-spans.o" "$build_dir/line-render.o" "$build_dir/multiply-small.o" "$build_dir/special-solid.o" "$build_dir/rectangle-render.o" "$build_dir/round-ellipse-data.o" "$build_dir/round-rect.o" "$build_dir/fill-packed.o" "$build_dir/paint-pixels.o" "$build_dir/scroll-rect.o" "$build_dir/scroll-simple.o" "$build_dir/packed-banks.o" "$build_dir/pixel-copy.o" "$build_dir/packed-copy-words.o" "$build_dir/text-proof.o" "$build_dir/text-run.o" "$build_dir/text-render.o" "$build_dir/text-packed.o" "$build_dir/font-rows.o" "$build_dir/font-row-data.o" "$build_dir/text-narrow-words.o" "$build_dir/text-word-blend.o" "$build_dir/outline-cache-proof.o" "$build_dir/text-packed-words.o" "$build_dir/text-buffers.o" "$build_dir/icon-render.o" "$build_dir/icon-packed.o" "$build_dir/rect-math.o" "$build_dir/phoenix-font.o" "$build_dir/phoenix-cursor.o" "$build_dir/system-failure.o"
cmp "$rom" "$scratch/phoenix.bin"
"$linker" -C "$source_dir/disk-test.cfg" -Ln "$scratch/disk.lbl" -o "$scratch/disk.hdv" \
    "$build_dir/disk-test.o" "$build_dir/toolbox-test.o"
cmp "$disk" "$scratch/disk.hdv"

# ld65 records addresses as six hex digits. The boot code runs in bank $00.
address() {
    awk -v symbol=".$1" '$3 == symbol { print substr($2, 3) }' "$2"
}

check_boot() {
    name=$1
    expected=$2
    shift 2
    test -n "$expected"
    result=$("$emulator" --smoke-test --phoenix "$@")
    printf '%s: %s\n' "$name" "$result"
    printf '%s\n' "$result" | grep -q "^ROM 01, 3600 frames, PC 00:$expected, video OK$"
}

idle=$(address idle "$scratch/phoenix.lbl")
check_boot "No disk" "$idle"
check_boot "Two-block SmartPort boot" "$(address disk_ready "$scratch/disk.lbl")" "$disk"
check_boot "Slot 5 boot, MSLOT, extended banked read, controller status and invalid unit" \
    "$(address disk_ready "$build_dir/slot5-test.lbl")" "$build_dir/PhoenixSlot5BootTest.hdv"

cp "$disk" "$scratch/invalid.hdv"
printf '\000' | dd of="$scratch/invalid.hdv" bs=1 conv=notrunc 2>/dev/null
check_boot "Invalid boot marker" "$idle" "$scratch/invalid.hdv"

dd if="$disk" of="$scratch/one-block.hdv" bs=512 count=1 2>/dev/null
check_boot "Second block missing" "$(address disk_failed "$scratch/disk.lbl")" "$scratch/one-block.hdv"
