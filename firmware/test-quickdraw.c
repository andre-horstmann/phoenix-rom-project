#include <stdio.h>
#include <stdlib.h>
#include "typedef.h"
#include "fasteddie.h"
extern fastEddieStruct_t *FE;
void FE_GetClock(uint32 *clock) { *clock=0; }
void FE_CheckMemorySize(uint32 *size)
{
    const char *kib=getenv("PHOENIX_TEST_RAM_KIB");
    if(kib) *size=(uint32)strtoul(kib,NULL,10)*1024;
}
bool RunFirmwareServicesTest(char *path)
{
    FILE *file=path?fopen(path,"rb"):NULL;
    uchar program[0x5000];
    if(!file)return false;
    size_t size=fread(program,1,sizeof program,file);
    bool valid=size && fgetc(file)==EOF && !ferror(file);
    fclose(file);
    if(!valid)return false;
    unsigned frameLimit=12000;
    const char *limit=getenv("PHOENIX_TEST_FRAME_LIMIT");
    if(limit) {
        char *end; unsigned long n=strtoul(limit,&end,10);
        if(!*limit || *end || !n || n>360000) return false;
        frameLimit=(unsigned)n;
    }
    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0);StartSerial();RestartCPU();RunFrame(samples);
    for(size_t i=0;i<size;i++)PutSMem8(0,0x800+i,program[i]);
    PutSMem8(0,0x300,0);FE->CPU_RT.PC=0x800;
    const char *stack=getenv("PHOENIX_TEST_STACK");
    if(stack) {
        char *end; unsigned long n=strtoul(stack,&end,0);
        if(!*stack || *end || n>0x5fff || n<0x1ff || (n!=0x1ff && n<0x800+size+2048)) return false;
        FE->CPU_RT.S=(uint)n;
    }
    for(uint frame=0;frame<frameLimit && !GetSMem8(0,0x300);frame++)RunFrame(samples);
    if(GetSMem8(0,0x300)!=0xa5){
        fprintf(stderr,"QuickDraw failed: marker=%02X stage=%u error=%04X PC=%02X:%04X S=%04X X=%04X Y=%04X\n",GetSMem8(0,0x300),GetSMem16(0,0x360),GetSMem16(0,0x362),FE->CPU_RT.PBR,FE->CPU_RT.PC&65535,FE->CPU_RT.S,FE->CPU_RT.X,FE->CPU_RT.Y);
        if(GetSMem16(0,0x360)>=2000 && GetSMem16(0,0x360)<4000)
            fprintf(stderr,"Pixel diagnostic: offset=%04X expected=%04X actual=%04X\n",FE->CPU_RT.Y,GetSMem16(0,GetSMem16(0,0x7012)+(FE->CPU_RT.Y&65535)),GetSMem16(0,0x7600+(FE->CPU_RT.Y&65535)));
        if(GetSMem16(0,0x360)>=300 && GetSMem16(0,0x360)<700) {
            unsigned pixels=GetSMem16(0,0x364), port=GetSMem16(0,0x366), update=GetSMem16(0,0x368);
            printf("Scroll diagnostic X=%04X Y=%04X case=%04X pixels",FE->CPU_RT.X,FE->CPU_RT.Y,GetSMem16(0,0x36a));
            for(unsigned i=0;i<32;i++) printf(" %02X",GetSMem8(0,pixels+i));
            printf("\n");
            for(unsigned i=0;i<3;i++) {
                unsigned h=GetSMem32(0,i==2?update:port+0x18+i*4), p=GetSMem32(h>>16,h&65535);
                printf("Scroll region %u:",i);
                for(unsigned j=0;j<10;j++) printf(" %02X",GetSMem8(p>>16,(p+j)&65535));
                printf("\n");
            }
        }
        return false;
    }
    printf("QuickDraw/Event Manager passed (%u KiB): lifecycle/free-space recovery, ports/fonts/video, packed lines/rectangles/copies/glyphs/icons, complex regions/clipping/visibility, cursor, decimal/fixed/word arithmetic, event FIFO/masks/buttons/window activation, shared ticks and ROM-01 adapters.\n",FE->MEM.memoryBankCount*64);
    return true;
}
