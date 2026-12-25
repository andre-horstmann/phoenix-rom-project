#include <stdio.h>
#include <stdlib.h>
#include "typedef.h"
#include "fasteddie.h"
extern fastEddieStruct_t *FE;
void FE_GetClock(uint32 *clock) { *clock=0; }
void FE_CheckMemorySize(uint32 *size)
{
    const char *kib=getenv("PHOENIX_TEST_RAM_KIB");
    if (kib) *size=(uint32)strtoul(kib,NULL,10)*1024;
}
static uchar Guard(uint address) { return (uchar)((address>>8)^address^0xa5); }
bool RunFirmwareServicesTest(char *path)
{
    FILE *file=path ? fopen(path,"rb") : NULL;
    /* The fixture code starts at $0800; its live handle array starts at $4000. */
    uchar program[0x3800];
    if (!file) return false;
    size_t size=fread(program,1,sizeof program,file);
    bool valid=size && fgetc(file)==EOF && !ferror(file);
    fclose(file);
    if (!valid) return false;
    sampleFrame_t samples[kEmulationAudioFrames];
    SetAcceleratorMode(0); StartSerial();
    for (uint fixture=0; fixture<3; fixture++) {
        RestartCPU(); RunFrame(samples);
        uchar savedIDs[512];
        for (uint i=0; i<512; i++) savedIDs[i]=GetSMem8(0xe1,0x1400+i);
        for (uint address=0x2000; address<0xa000; address++) PutSMem8(0xe1,address,Guard(address));
        for (size_t i=0; i<size; i++) PutSMem8(0,0x800+i,program[i]);
        PutSMem8(0,0x300,0); PutSMem16(0,0x302,fixture);
        FE->CPU_RT.PC=0x800;
        uint marker=0;
        for (uint frame=0; frame<6000 && !marker; frame++) {
            RunFrame(samples); marker=GetSMem8(0,0x300);
        }
        if (marker!=0xa5) {
            fprintf(stderr,"Pool fixture %u failed: marker=%02X stage=%u A=%04X PC=%02X:%04X S=%04X pools=%u H=%08X\n",fixture,marker,GetSMem16(0,0x360),GetSMem16(0,0x362),FE->CPU_RT.PBR,FE->CPU_RT.PC&65535,FE->CPU_RT.S,GetSMem16(0xe1,0x1330),GetSMem32(0,0xc0));
            return false;
        }
        /* Every issued public master remains in the ROM-01 observer list,
         * including reusable tombstones and the copy test temporary master;
         * cancelled high-water slots do not. */
        uint32 current=GetSMem32(0xe1,0x1600),previous=0;
        uint issued=0;
        while(current && issued<2000) {
            uint bank=current>>16,offset=current&65535;
            if(bank>0xe1 || (offset&31) ||
               GetSMem32(bank,offset+20)!=previous) {
                fprintf(stderr,"Pool fixture %u invalid heap links at %06X\n",fixture,current);return false;
            }
            previous=current;current=GetSMem32(bank,offset+16);issued++;
        }
        if(current || issued!=(fixture?80:601)) {
            fprintf(stderr,"Pool fixture %u heap traversal count %u, tail %06X\n",fixture,issued,current);return false;
        }
        for (uint address=0x2000; address<0xa000; address++) {
            if (GetSMem8(0xe1,address)!=Guard(address)) {
                fprintf(stderr,"Pool fixture %u modified graphics RAM E1:%04X\n",fixture,address);return false;
            }
        }
        for (uint i=0; i<512; i++) if (GetSMem8(0xe1,0x1400+i)!=savedIDs[i]) {
            fprintf(stderr,"Pool fixture %u modified user-ID bitmap at E1:%04X\n",fixture,0x1400+i);return false;
        }
        if (fixture==0) {
            for (uint i=0; i<600; i++) {
                uint32 handle=GetSMem32(0,0x4000+i*4);
                for (uint j=0; j<i; j++) if (GetSMem32(0,0x4000+j*4)==handle) {
                    fprintf(stderr,"Duplicate master at %u/%u\n",i,j);return false;
                }
            }
        }
    }
    printf("Master pools passed (%u KiB): owner query/transfer, purge attributes/release/regrowth, native ROM-01 handle prefix, public tool exits/busy callback and ROM MM bridge; 600 unique handles, multiple pages, lookup/resize/copy/compaction/disposal/reuse, graphics preservation, exact collision and growth rollback/no-space recovery.\n",FE->MEM.memoryBankCount*64);
    return true;
}
