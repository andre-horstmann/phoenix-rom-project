#include <stdio.h>
#include "typedef.h"
#include "fasteddie.h"
extern fastEddieStruct_t *FE;
void FE_GetClock(uint32 *clock) { *clock = 0; }
static bool TextAt(uint row, uint column, const char *expected)
{
    uint address = 0x400 + (row & 7)*0x80 + (row/8)*40 + column;
    for (uint i=0; expected[i]; i++) {
        uint actual = GetSMem8(0xe0,address+i) & 0x7f;
        if (actual != (uchar)expected[i]) {
            fprintf(stderr,"Fatal text mismatch at %04X: %02X != %02X\n",address+i,actual,(uchar)expected[i]);
            return false;
        }
    }
    return true;
}
bool RunFirmwareServicesTest(char *path)
{
    FILE *file = path ? fopen(path,"rb") : NULL;
    uchar program[4096];
    if (!file) return false;
    size_t size = fread(program,1,sizeof program,file);
    bool valid = size && fgetc(file)==EOF && !ferror(file);
    fclose(file);
    if (!valid) return false;
    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0); StartSerial();
    for (uint fixture=0; fixture<6; fixture++) {
        RestartCPU(); RunFrame(samples);
        for (uint i=0; i<size; i++) PutSMem8(0,0x800+i,program[i]);
        PutSMem8(0,0x300,0); PutSMem16(0,0x302,fixture);
        FE->CPU_RT.PC=0x800;
        for (uint frame=0; frame<30; frame++) RunFrame(samples);
        uint marker=GetSMem8(0,0x300), kind=fixture%3;
        if ((kind==2 && marker!=0xa5) || (kind!=2 && marker!=0)) {
            fprintf(stderr,"SysFailMgr fixture %u returned or did not reach its vector: %02X\n",fixture,marker);
            return false;
        }
        if (kind==0 && !TextAt(10,8,"FATAL SYSTEM ERROR: 1234")) return false;
        if (kind==1 && (!TextAt(0,0,"First line") || !TextAt(1,0,"Second: BEEF"))) return false;
        if (kind<2 && (!FE->CPU_RT.i || FE->VID.RD80VID || !FE->VID.RDTEXT || (FE->VID.NEWVIDEO&0x80))) return false;
    }
    puts("SysFailMgr passed: default/custom Pascal text, CR, error digits, no return and replaceable vector ABI, native RAM-tool return frame.");
    return true;
}
