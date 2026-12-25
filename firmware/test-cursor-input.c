/* Scripted host input while the guest runs drawing/busy loops without polling. */
#include <stdio.h>
#include <stdlib.h>
#include "typedef.h"
#include "fasteddie.h"
extern fastEddieStruct_t *FE;
static int32 mouseX=20,mouseY=20;
void FE_GetClock(uint32 *clock) { *clock=0; }
void FE_CheckMemorySize(uint32 *size)
{
    const char *kib=getenv("PHOENIX_TEST_RAM_KIB");
    if(kib) *size=(uint32)strtoul(kib,NULL,10)*1024;
}
void FE_GetMouse(int32 *x,int32 *y)
{
    videoRect_t inner=FE->VID_RT.innerVideoRect;
    *x=inner.left+mouseX*((GetSMem8(0xe1,0x9d00)&0x80)?1:2);
    *y=inner.top+mouseY*2;
}
bool FE_GetMouseDelta(int32 *x,int32 *y) { return false; }
void FE_GetModifiers(uint16 *modifiers) { *modifiers=0; }
bool RunFirmwareServicesTest(char *path)
{
    FILE *file=path?fopen(path,"rb"):NULL;
    uchar program[0x4000];
    if(!file)return false;
    size_t size=fread(program,1,sizeof program,file);
    bool valid=size && fgetc(file)==EOF && !ferror(file);
    fclose(file);
    if(!valid)return false;
    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0);StartSerial();RestartCPU();RunFrame(samples);
    for(size_t i=0;i<size;i++)PutSMem8(0,0x800+i,program[i]);
    PutSMem8(0,0x300,0);PutSMem8(0,0x370,0);PutSMem16(0,0x372,0);
    FE->CPU_RT.PC=0x800;FE->CPU_RT.S=0x5fff;
    unsigned previous=0;
    for(uint frame=1;frame<3000 && !GetSMem8(0,0x300);frame++) {
        unsigned phase=GetSMem8(0,0x370);
        if(phase!=previous) {
            if(phase==1){mouseX=100;mouseY=70;MouseDown();}
            if(phase==2)MouseUp();
            if(phase==3){mouseX=150;mouseY=90;MouseDown();}
            if(phase==4)MouseUp();
            previous=phase;
        }
        PutSMem16(0,0x372,frame);
        RunFrame(samples);
    }
    bool good=GetSMem8(0,0x300)==0xa5;
    if(!good)fprintf(stderr,"Cursor input failed: stage=%u error=%04X PC=%02X:%04X S=%04X physical=%u,%u cursor=%u,%u\n",GetSMem16(0,0x360),GetSMem16(0,0x362),FE->CPU_RT.PBR,FE->CPU_RT.PC&65535,FE->CPU_RT.S,GetSMem16(0xe1,0x1010),GetSMem16(0xe1,0x1012),GetSMem16(0xe1,0x1324),GetSMem16(0xe1,0x1326));
    else printf("Cursor input passed (%u KiB): VBL/cooperative movement, white halo, queued down/up edges, background restoration and caller context.\n",FE->MEM.memoryBankCount*64);
    return good;
}
