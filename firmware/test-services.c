#include <stdio.h>
#include <string.h>
#include "typedef.h"
#include "fasteddie.h"

extern fastEddieStruct_t *FE;
static uint32 fixtureClock;
void FE_GetClock(uint32 *clock) { *clock = fixtureClock; }

bool RunFirmwareServicesTest(char *path)
{
    FILE *file = path ? fopen(path, "rb") : NULL;
    /* Guest starts at $0800; AUXMOVE scratch begins at $6000. */
    uchar program[0x5800];
    if (!file) return false;
    size_t size = fread(program, 1, sizeof program, file);
    bool valid = size && fgetc(file) == EOF && !ferror(file);
    fclose(file);
    if (!valid) return false;
    /* RTC epoch seconds and the documented zero-based date/month result. */
    static const struct { uint32 seconds; uchar expected[8]; } dates[] = {
        {0u,          {0,0,0,4,0,0,0,6}},           /* 1904-01-01 Friday */
        {3034672496u, {56,34,12,100,28,1,0,3}},     /* 2000-02-29 Tuesday */
        {3879491696u, {56,34,12,126,6,11,0,2}},     /* 2026-12-07 Monday */
        {4291833599u, {59,59,23,139,30,11,0,7}},    /* 2039-12-31 Saturday */
    };
    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0);
    StartSerial();
    for (uint test = 0; test < sizeof dates / sizeof dates[0]; test++) {
        fixtureClock = dates[test].seconds - 2082844800u;
        /* Begin every fixture with fresh firmware vectors and allocator state. */
        RestartCPU();
        RunFrame(samples);
        if (GetSMem32(0xe1, 0x00d8) != 0) {
            fprintf(stderr, "Cold public heartbeat queue is not empty\n");
            return false;
        }
        for (uint address = 0x1643; address <= 0x164b; address++) {
            if (GetSMem8(0xe1, address)) {
                fprintf(stderr, "Cold RAM-disk descriptor not empty at %04X\n", address);
                return false;
            }
        }
        for (size_t i = 0; i < size; i++) PutSMem8(0, 0x0800+i, program[i]);
        PutSMem8(0, 0x0300, 0);
        PutSMem16(0, 0x0320, 0);
        PutSMem16(0, 0x0360, 0);
        PutSMem16(0, 0x0362, 0);
        PutSMem16(0, 0x0364, 0);
        FE->CPU_RT.PC = 0x0800;
        uchar savedBattery[256];
        memcpy(savedBattery, FE->RTC.batteryRam, 256);
        for (uint i=0; i<256; i++) FE->RTC.batteryRam[i] = i ^ 0x5a;
        uint result = 0;
        for (uint frame = 0; frame < 12000 && !result; frame++) {
            RunFrame(samples);
            result = GetSMem8(0, 0x0300);
        }
        bool batteryUnchanged = true;
        for (uint i=0; i<256; i++) if (FE->RTC.batteryRam[i] != (uchar)(i ^ 0x5a)) batteryUnchanged = false;
        memcpy(FE->RTC.batteryRam, savedBattery, 256);
        uchar actual[8];
        for (uint i = 0; i < 8; i++) actual[i] = GetSMem8(0, 0x0308+i);
        if (!batteryUnchanged || result != 0xa5 || memcmp(actual, dates[test].expected, sizeof actual)) {
            fprintf(stderr, "Service fixture %u failed: result %02X PC %02X:%04X, time",
                test, result, FE->CPU_RT.PBR, FE->CPU_RT.PC & 65535);
            for (uint i = 0; i < 8; i++) fprintf(stderr, " %02X", actual[i]);
            fprintf(stderr, " vector=%08X w=%u i=%u S=%04X locator-stage=%u busy-stage=%u bootstrap-stage=%u compact-stage=%u MMnext=%04X\n", GetSMem32(0xe1,0x30),FE->CPU_RT.w,FE->CPU_RT.i,FE->CPU_RT.S,GetSMem16(0,0x360),GetSMem16(0,0x362),GetSMem16(0,0x364),GetSMem16(0,0x366),GetSMem16(0xe1,0x1004));
            fprintf(stderr," Failure context A=%04X X=%04X Y=%04X D=%04X stack=%04X %04X %04X\n",FE->CPU_RT.C,FE->CPU_RT.X,FE->CPU_RT.Y,FE->CPU_RT.D,GetSMem16(0,(FE->CPU_RT.S+1)&65535),GetSMem16(0,(FE->CPU_RT.S+3)&65535),GetSMem16(0,(FE->CPU_RT.S+5)&65535));
            return false;
        }
    }
    printf("Firmware services passed: AUXMOVE both directions, native identification, handles, RTC dates, heartbeat public queue/RAM-patch edits/cycle validation/callback mutation, ROM 01 GetAddr two-return fallback, SetWAP system/user/opaque values/error atomicity, stateless IMBootInit context, tick rollover, interrupt masks/vectors, VBL/quarter-second/one-second IRQs, register preservation, ROM toolbox boot and active TPT/FPT/WAPT dispatch, firmware environment capture, LC write enable user-ID allocation/lifecycle/exhaustion and fixed/automatic handle allocation, overlap rejection, full-bank capacity, content/register preservation and slot exhaustion, SetTSPtr table growth/patch inheritance/BootInit/nested dispatch/work areas/registers and failure atomicity, Busy Flag register/status/byte preservation, nesting, zero/overflow, four-task FIFO, masked callbacks, reentrant enqueue/decrement and flush/reset, two-return RAM-tool parameter/result/error/nested-call ABI, DisposeAll/DisposeHandle reuse, FWEntry ID and emulation IRQ context restoration, overlapping compaction/no-move/pinned/page/full-bank cases, resize content/shrink/empty/failure atomicity and all 256 battery RAM reads, 56 unsigned LongDivide vectors and divide-by-zero results, 24 Multiply vectors, foreign D/DB/decimal/IRQ context and HLock/HUnlock idempotence, relocation/pinning, empty/invalid handles and zero-size restrictions, FindHandle boundaries/relocation/empty/full-bank/second-pool cases, caller-owner MMStartUp, cold/warm RAM-disk state and Int2Dec signed/unsigned/padding/truncation, TOBRAMSETUP preferences/slots/ADB/native widths and status, ROM-base versions and 80 distinct zero-size handles/reuse/growth.\n");
    return true;
}
