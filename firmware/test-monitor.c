#include <stdio.h>

#include "typedef.h"
#include "fasteddie.h"

extern fastEddieStruct_t *FE;

enum {
    kProgramAddress = 0x0800,
    kProgramCapacity = 0x0800,
    kResult = 0x0300,
    kWaitForA = 0x40,
    kWaitForReturn = 0x41,
    kPassed = 0xa5,
};

static bool RunUntilResult(sampleFrame_t *samples, uchar previous, uchar expected)
{
    uchar result = previous;
    for (uint i = 0; i < kEmulationFrameRate && result == previous; i++) {
        RunFrame(samples);
        result = GetSMem8(0, kResult);
    }
    if (result == expected) return true;
    fprintf(stderr, "6502 monitor test stopped at %02X:%04X with result $%02X (expected $%02X).\n",
            FE->CPU_RT.PBR, FE->CPU_RT.PC & 0xffff, result, expected);
    return false;
}

bool RunFirmwareMonitorTest(char *programPath)
{
    if (!programPath) {
        fprintf(stderr, "Pass the assembled 6502 monitor test program.\n");
        return false;
    }
    FILE *file = fopen(programPath, "rb");
    if (!file) {
        perror(programPath);
        return false;
    }
    uchar program[kProgramCapacity];
    size_t size = fread(program, 1, sizeof(program), file);
    bool valid = size && fgetc(file) == EOF && !ferror(file);
    fclose(file);
    if (!valid) {
        fprintf(stderr, "Could not read the 6502 monitor test program.\n");
        return false;
    }

    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0);
    StartSerial();
    RunFrame(samples);
    if (FE->CPU_RT.PBR != 0 || !FE->CPU_RT.e) {
        fprintf(stderr, "Firmware must boot in bank zero in 65816 emulation mode.\n");
        return false;
    }
    for (size_t i = 0; i < size; i++) PutSMem8(0, kProgramAddress + i, program[i]);
    PutSMem8(0, kResult, 0);
    FE->CPU_RT.PC = kProgramAddress;

    if (!RunUntilResult(samples, 0, kWaitForA)) return false;
    RunFrame(samples);
    if (GetSMem8(0xe0, 0x0408) != 0x20) {
        fprintf(stderr, "RDKEY did not display a flashing cursor while waiting.\n");
        return false;
    }

    KeyDown(0x00); // ADB key code for A, unshifted
    bool keyAccepted = RunUntilResult(samples, kWaitForA, kWaitForReturn);
    KeyUp(0x00);
    if (!keyAccepted) return false;
    if ((Read_KBD() & 0x80) || GetSMem8(0xe0, 0x0408) != 0xe1) {
        fprintf(stderr, "RDKEY did not clear the keyboard strobe or COUT did not echo the key.\n");
        return false;
    }

    KeyDown(0x24); // ADB Return
    keyAccepted = RunUntilResult(samples, kWaitForReturn, kPassed);
    KeyUp(0x24);
    if (!keyAccepted) return false;
    printf("6502 monitor test passed (HOME, COUT, RDKEY, I/O vectors and keyboard echo).\n");
    return true;
}
