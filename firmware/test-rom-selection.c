#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "typedef.h"
#include "fasteddie.h"

extern fastEddieStruct_t *FE;
extern prefStruct_t pref;

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "ROM selection check failed at line %d.\n", __LINE__); \
        return false; \
    } \
} while (0)

static bool ReloadEmulator(void)
{
    StopEmulation();
    KillFastEddie();
    return InitFastEddie();
}

bool RunROMSelectionTest(char *fixtureDirectory)
{
    char rom01[4096], rom03[4096], phoenix[4096];
    snprintf(rom01, sizeof(rom01), "%s/apple01.rom", fixtureDirectory);
    snprintf(rom03, sizeof(rom03), "%s/apple03.rom", fixtureDirectory);
    snprintf(phoenix, sizeof(phoenix), "%s/phoenix.bin", fixtureDirectory);
    CHECK(!pref.romPath[0]);

    uchar *bundled = ReadPhoenixROM();
    CHECK(bundled);
    CHECK(memcmp(bundled, FE->MEM_ST.romBlockPtr, 128 * 1024) == 0);
    FILE *file = fopen(phoenix, "rb");
    CHECK(file);
    uchar expected[128 * 1024];
    size_t count = fread(expected, 1, sizeof(expected), file);
    fclose(file);
    CHECK(count == sizeof(expected) && memcmp(expected, bundled, sizeof(expected)) == 0);
    free(bundled);
    CHECK(!ChangeROM(phoenix));
    CHECK(!ChangeROM(""));
    CHECK(!pref.romPath[0]);

    CHECK(ChangeROM(rom01));
    CHECK(FE->MEM.romVersion == 1 && FE->CPU_RT.RESET && FE->CPU_RT.runFlag);
    CHECK(strcmp(pref.romPath, rom01) == 0);
    CHECK(ReloadEmulator());
    CHECK(strcmp(pref.romPath, rom01) == 0 && FE->MEM.romVersion == 1);

    CHECK(ChangeROM(rom03));
    CHECK(FE->MEM.romVersion == 3 && FE->CPU_RT.RESET && FE->CPU_RT.runFlag);
    CHECK(ReloadEmulator());
    CHECK(strcmp(pref.romPath, rom03) == 0 && FE->MEM.romVersion == 3);
    uchar *selected = FE->MEM_ST.romBlockPtr;
    CHECK(!ChangeROM(phoenix));
    CHECK(FE->MEM_ST.romBlockPtr == selected && strcmp(pref.romPath, rom03) == 0);

    CHECK(ChangeROM(rom01));
    CHECK(FE->MEM.romVersion == 1 && FE->MEM_RT.read_bank[0xfc] == FE->MEM_ST.emptyRAMPtr);
    CHECK(remove(rom01) == 0);
    CHECK(ReloadEmulator());
    CHECK(!pref.romPath[0]);
    CHECK(memcmp(expected, FE->MEM_ST.romBlockPtr, sizeof(expected)) == 0);
    CHECK(ReloadEmulator());
    CHECK(!pref.romPath[0]);
    printf("ROM selection passed (bundled resource, Apple 01/03, restart, persistence, rejection, deletion fallback).\n");
    return true;
}
