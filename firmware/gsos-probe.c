#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>
#include "typedef.h"
#include "fasteddie.h"

extern fastEddieStruct_t *FE;
extern prefStruct_t pref;
extern videoRect_t gVID_windowRectTbl[];

/* Scripted frontend input exercises the same unmodified Core polling as the
 * application. Without a script these wrappers delegate to the real frontend. */
extern void ProbeFrontendGetMouse(int32 *, int32 *);
extern bool ProbeFrontendGetMouseDelta(int32 *, int32 *);
extern void ProbeFrontendGetModifiers(uint16 *);
static bool scriptedInput, inputFailed;
static int32 scriptMouseX, scriptMouseY;
static uint16 scriptModifiers;
void FE_GetMouse(int32 *x, int32 *y)
{
    if (!scriptedInput) { ProbeFrontendGetMouse(x,y); return; }
    videoRect_t inner=FE->VID_RT.innerVideoRect;
    *x=inner.left+scriptMouseX*((GetSMem8(0xe1,0x9d00)&0x80)?1:2);
    *y=inner.top+scriptMouseY*2;
}
bool FE_GetMouseDelta(int32 *x, int32 *y)
{
    return scriptedInput ? false : ProbeFrontendGetMouseDelta(x,y);
}
void FE_GetModifiers(uint16 *modifiers)
{
    if (scriptedInput) *modifiers=scriptModifiers;
    else ProbeFrontendGetModifiers(modifiers);
}
/* Optional reproducible RTC for comparisons; production frontend is unchanged. */
extern void ProbeFrontendGetClock(uint32 *);
static uint clockFrame;
static int clockMode=-1;
static uint32 clockEpoch;
void FE_GetClock(uint32 *clock)
{
    if (clockMode==-1) {
        const char *value=getenv("PHOENIX_GSOS_CLOCK");
        clockMode=0;
        if(value) {
            char *end;
            unsigned long long seconds=strtoull(value,&end,10);
            if(!*value || *end || seconds>0xffffffffULL) clockMode=2;
            else {clockMode=1;clockEpoch=(uint32)seconds;}
        }
    }
    if(clockMode==1) *clock=clockEpoch+clockFrame/kEmulationFrameRate;
    else if(clockMode==2) *clock=0;
    else ProbeFrontendGetClock(clock);
}
typedef struct { uint frame; char action[16]; int x,y; } InputStep;
static InputStep inputSteps[256];
static uint inputCount,inputIndex, measureStart;
static bool LoadInputScript(const char *path, uint frameLimit)
{
    if (!path) return true;
    FILE *file=fopen(path,"r");
    if (!file) { perror(path); return false; }
    char line[256];
    uint lineNumber=0;
    bool valid=true;
    while (fgets(line,sizeof line,file)) {
        lineNumber++;
        if (line[0]=='#' || line[0]=='\n') continue;
        if (inputCount==256) { valid=false; break; }
        InputStep *step=&inputSteps[inputCount];
        int fields=sscanf(line,"%u %15s %d %d",&step->frame,step->action,&step->x,&step->y);
        bool move=!strcmp(step->action,"move");
        bool arg=!strcmp(step->action,"key") || !strcmp(step->action,"upkey") || !strcmp(step->action,"modifiers") || !strcmp(step->action,"mount") || !strcmp(step->action,"unmount");
        bool zero=!strcmp(step->action,"down") || !strcmp(step->action,"up") || !strcmp(step->action,"capture") || !strcmp(step->action,"measure");
        if (fields<2 || !(move||arg||zero) || fields!=(move?4:arg?3:2) || !step->frame ||
            step->frame>frameLimit || (inputCount && step->frame<inputSteps[inputCount-1].frame) ||
            (move && (step->x<0 || step->x>639 || step->y<0 || step->y>199)) ||
            (arg && (step->x<0 || step->x>255))) { valid=false; break; }
        inputCount++;
    }
    if (ferror(file)) valid=false;
    fclose(file);
    if (!valid) fprintf(stderr,"Invalid input script at line %u.\n",lineNumber);
    scriptedInput=valid;
    return valid;
}
static bool ApplyInputSteps(uint frame)
{
    bool capture=false;
    while (inputIndex<inputCount && inputSteps[inputIndex].frame==frame) {
        const InputStep *step=&inputSteps[inputIndex++];
        printf("Input frame %u: %s %d %d\n",frame,step->action,step->x,step->y);
        if (!strcmp(step->action,"move")) { scriptMouseX=step->x; scriptMouseY=step->y; }
        else if (!strcmp(step->action,"down")) MouseDown();
        else if (!strcmp(step->action,"up")) MouseUp();
        else if (!strcmp(step->action,"key")) { SetModifiers(scriptModifiers); KeyDown((char)step->x); }
        else if (!strcmp(step->action,"upkey")) KeyUp((char)step->x);
        else if (!strcmp(step->action,"modifiers")) scriptModifiers=(uint16)step->x;
        else if (!strcmp(step->action,"mount")) {
            const char *path=getenv(step->x==1 ? "PHOENIX_GSOS_SECOND_DISK" : "PHOENIX_GSOS_THIRD_DISK");
            bool mounted=path && step->x>=1 && step->x<=2 && MountVirtualDisk((char *)path);
            printf("Script mount %d: %s\n",step->x,mounted?"OK":"failed");
            if (!mounted) inputFailed=true;
        } else if (!strcmp(step->action,"unmount")) {
            if (step->x<=0 || step->x>=kMaxAllDevices) inputFailed=true;
            else UnmountVirtualDisk((uint)step->x);
        } else if (!strcmp(step->action,"measure")) measureStart=frame;
        else capture=true;
    }
    return capture;
}

/* Optional packed-SHR region trace. Byte coordinates avoid host scaling,
 * fonts/borders and cursor pixels outside the selected animation area. */
static struct {
    FILE *file;
    uint left,top,width,height,count;
    struct { uint first,last; } ranges[8];
    uchar previous[32000];
    bool valid;
} regionTrace;
static bool CloseRegionTrace(void)
{
    if (!regionTrace.file) return true;
    bool good=fclose(regionTrace.file)==0;
    regionTrace.file=NULL;
    return good;
}
static bool OpenRegionTrace(uint frameLimit)
{
    const char *path=getenv("PHOENIX_GSOS_REGION_TRACE");
    if (!path) return true;
    const char *area=getenv("PHOENIX_GSOS_REGION");
    char extra;
    if (!area || sscanf(area,"%u,%u,%u,%u%c",&regionTrace.left,&regionTrace.top,
            &regionTrace.width,&regionTrace.height,&extra)!=4 ||
        regionTrace.left>=160 || regionTrace.top>=200 || !regionTrace.width ||
        !regionTrace.height || regionTrace.width>160-regionTrace.left ||
        regionTrace.height>200-regionTrace.top) {
        fprintf(stderr,"PHOENIX_GSOS_REGION must be leftByte,top,widthBytes,height within SHR.\n");
        return false;
    }
    const char *ranges=getenv("PHOENIX_GSOS_REGION_RANGES");
    regionTrace.count=0;
    regionTrace.valid=false;
    if (ranges) {
        char copy[256];
        if (!*ranges || strlen(ranges)>=sizeof copy) return false;
        strcpy(copy,ranges);
        char *context=NULL;
        for (char *part=strtok_r(copy,",",&context);part;part=strtok_r(NULL,",",&context)) {
            uint first,last,n=regionTrace.count;
            if (n==8 || sscanf(part,"%u:%u%c",&first,&last,&extra)!=2 ||
                !first || first>last || last>frameLimit ||
                (n && first<=regionTrace.ranges[n-1].last)) return false;
            regionTrace.ranges[n].first=first;
            regionTrace.ranges[n].last=last;
            regionTrace.count++;
        }
        if (!regionTrace.count) return false;
    } else {
        regionTrace.ranges[0].first=1;
        regionTrace.ranges[0].last=frameLimit;
        regionTrace.count=1;
    }
    regionTrace.file=fopen(path,"w");
    if (!regionTrace.file) { perror(path); return false; }
    return fprintf(regionTrace.file,"frame,crc,changed,pc,selector,ticks\n")>=0;
}
static bool TraceRegionFrame(uint frame)
{
    if (!regionTrace.file) return true;
    bool active=false;
    for (uint n=0;n<regionTrace.count;n++)
        if (frame>=regionTrace.ranges[n].first && frame<=regionTrace.ranges[n].last) {
            active=true; break;
        }
    if (!active) { regionTrace.valid=false; return true; }
    uchar bytes[32000];
    uint n=0,changed=0;
    for (uint y=regionTrace.top;y<regionTrace.top+regionTrace.height;y++)
        for (uint x=regionTrace.left;x<regionTrace.left+regionTrace.width;x++) {
            uchar value=GetSMem8(0xe1,0x2000+y*160+x);
            bytes[n]=value;
            if (regionTrace.valid && regionTrace.previous[n]!=value) changed++;
            regionTrace.previous[n++]=value;
        }
    regionTrace.valid=true;
    return fprintf(regionTrace.file,"%u,%08lX,%u,%02X%04X,%04X,%08X\n",
        frame,crc32(0,bytes,n),changed,FE->CPU_RT.PBR,FE->CPU_RT.PC&65535,
        GetSMem16(0xe1,0x102c),GetSMem32(0xe1,0xdc))>=0;
}

/* Optional local captures; no game or operating-system data is embedded. */
static bool CaptureFrame(const char *directory, uint frame)
{
    if (!directory) return true;
    char path[4096];
    int length = snprintf(path, sizeof path, "%s/frame-%04u.ppm", directory, frame);
    if (length < 0 || (size_t)length >= sizeof path) return false;
    FILE *file = fopen(path, "wb");
    if (!file) { perror(path); return false; }
    videoRect_t bounds = gVID_windowRectTbl[pref.videoSize];
    fprintf(file, "P6\n%u %u\n255\n", bounds.right-bounds.left, bounds.bottom-bounds.top);
    for (uint y = bounds.top; y < bounds.bottom; y++) {
        const uint16 *row = (const uint16 *)(FE->VID_RT.bmPtr + y*FE->VID_RT.bytesPerRow);
        for (uint x = bounds.left; x < bounds.right; x++) {
            for (int shift = 10; shift >= 0; shift -= 5) {
                uint channel = (row[x] >> shift) & 31;
                fputc((channel << 3) | (channel >> 2), file);
            }
        }
    }
    bool good = !ferror(file);
    return fclose(file) == 0 && good;
}

/* The version query terminates this disposable run; the application is not resumed. */
static bool QueryGSOSVersion(const char *programPath, sampleFrame_t *samples)
{
    if (GetSMem8(0xe1, 0x00a8) != 0x5c) {
        fprintf(stderr, "No GS/OS entry vector installed; version query skipped.\n");
        return false;
    }
    FILE *file = fopen(programPath, "rb");
    if (!file) { perror(programPath); return false; }
    uchar program[256];
    size_t size = fread(program, 1, sizeof program, file);
    bool valid = size && fgetc(file) == EOF && !ferror(file);
    fclose(file);
    if (!valid) return false;
    for (size_t i = 0; i < size; i++) PutSMem8(0, 0x0800+i, program[i]);
    PutSMem32(0, 0x0940, 0);
    PutSMem16(0, 0x0944, 1);
    PutSMem16(0, 0x0946, 0xffff);
    FE->CPU_RT.PBR = FE->CPU_RT.DBR = 0;
    FE->CPU_RT.PC = 0x0800;
    FE->CPU_RT.e = FE->CPU_RT.m = FE->CPU_RT.x = FE->CPU_RT.d = false;
    FE->CPU_RT.i = true;
    FE->CPU_RT.D = 0;
    RebuildCPUMappings();
    for (uint frame = 0; frame < 120 && GetSMem8(0, 0x0943) != 0xa5; frame++) RunFrame(samples);
    uint error = GetSMem16(0, 0x0940), flags = GetSMem8(0, 0x0942);
    uint version = GetSMem16(0, 0x0946);
    bool good = GetSMem8(0, 0x0943) == 0xa5 && error == 0 && !(flags & 1) && version != 0xffff;
    printf("GetVersionGS: %s, error=$%04X carry=%u raw=$%04X kernel=%u.%02u prototype=%u\n",
        good ? "completed" : "failed", error, flags & 1, version,
        (version >> 8) & 0x7f, version & 0xff, (version >> 15) & 1);
    return good;
}

/* Terminal synthetic graphics benchmark; it never resumes the OS. */
static bool RunRenderBenchmark(const char *programPath, sampleFrame_t *samples, uint kind)
{
    FILE *file=fopen(programPath,"rb");
    if (!file) { perror(programPath); return false; }
    uchar program[4096];
    size_t size=fread(program,1,sizeof program,file);
    bool valid=size && fgetc(file)==EOF && !ferror(file);
    fclose(file);
    if (!valid) return false;
    for (size_t i=0;i<size;i++) PutSMem8(2,0x0800+i,program[i]);
    PutSMem32(2,0x04fc,0);
    bool scroll=kind==1, qd=kind==2;
    bool copyOnly=scroll && getenv("PHOENIX_GSOS_COPY_ONLY");
    PutSMem8(2,0x04fa,copyOnly);
    FE->CPU_RT.PBR=2; FE->CPU_RT.DBR=0; FE->CPU_RT.PC=0x0800;
    FE->CPU_RT.S=0x01ff; FE->CPU_RT.D=0;
    FE->CPU_RT.e=FE->CPU_RT.m=FE->CPU_RT.x=FE->CPU_RT.d=false;
    FE->CPU_RT.i=true;
    RebuildCPUMappings();
    uint phases[4]={0};
    for (uint frame=0;frame<30000 && !GetSMem8(2,0x04ff);frame++) {
        uint phase=GetSMem8(2,0x04fe);
        RunFrame(samples);
        if (phase<4) phases[phase]++;
    }
    bool good=GetSMem8(2,0x04ff)==0xa5;
    bool pixels=true;
    for (uint i=0;i<(scroll?2048u:512u);i++) {
        uint expected=scroll && (copyOnly || i>=128) ? 255 : 0;
        if (qd) expected=(i==0 || i==16 || i==32)?0xc0:0xff;
        if (GetSMem8(2,0x2000+i)!=expected) pixels=false;
    }
    good=good && pixels;
    if (qd) printf("QD benchmark: %s setup=%u fill16=%u frame16=%u char64=%u frames pixels=%s error=$%04X PC=%02X:%04X\n",
        good?"completed":"failed",phases[0],phases[1],phases[2],phases[3],pixels?"OK":"failed",GetSMem16(2,0x04fc),FE->CPU_RT.PBR,FE->CPU_RT.PC&65535);
    else if (scroll) printf("Scroll benchmark: %s setup=%u copy4=%u scroll4=%u sect16=%u frames pixels=%s error=$%04X PC=%02X:%04X\n",
        good?"completed":"failed",phases[0],phases[1],phases[2],phases[3],pixels?"OK":"failed",GetSMem16(2,0x04fc),FE->CPU_RT.PBR,FE->CPU_RT.PC&65535);
    else printf("Render benchmark: %s setup=%u fill16=%u line64=%u event100=%u frames pixels=%s error=$%04X PC=%02X:%04X\n",
        good?"completed":"failed",phases[0],phases[1],phases[2],phases[3],pixels?"OK":"failed",GetSMem16(2,0x04fc),
        FE->CPU_RT.PBR,FE->CPU_RT.PC&65535);
    return good;
}

/* Diagnostic runner: a successful observation is not a completed GS/OS boot. */
bool RunGSOSBootstrapProbe(char *diskPath)
{
    uint32 initialClock;
    FE_GetClock(&initialClock);
    if(clockMode==2) {fprintf(stderr,"PHOENIX_GSOS_CLOCK must be an unsigned Unix epoch in seconds.\n");return false;}
    if (!diskPath || !MountVirtualDisk(diskPath)) return false;
    const char *directory = getenv("PHOENIX_GSOS_OUTPUT");
    uint frameLimit = 3600;
    const char *frameText = getenv("PHOENIX_GSOS_FRAMES");
    if (frameText) {
        char *end;
        unsigned long requested = strtoul(frameText, &end, 10);
        if (!*frameText || *end || requested < 1 || requested > 360000) {
            fprintf(stderr, "PHOENIX_GSOS_FRAMES must be between 1 and 360000.\n");
            return false;
        }
        frameLimit = (uint)requested;
    }
    if (!LoadInputScript(getenv("PHOENIX_GSOS_INPUT_SCRIPT"),frameLimit)) return false;
    const char *profilePath=getenv("PHOENIX_GSOS_PROFILE");
    uint profileFirst=1, profileLast=frameLimit;
    const char *profileBounds[]={getenv("PHOENIX_GSOS_PROFILE_START_FRAME"),getenv("PHOENIX_GSOS_PROFILE_END_FRAME")};
    uint *bounds[]={&profileFirst,&profileLast};
    for (uint i=0;i<2;i++) if (profileBounds[i]) {
        char *end; unsigned long value=strtoul(profileBounds[i],&end,10);
        if (!*profileBounds[i] || *end || !value || value>frameLimit) return false;
        *bounds[i]=(uint)value;
    }
    if (profileFirst>profileLast) return false;
    uint *profile=profilePath ? calloc(1u<<24,sizeof(*profile)) : NULL;
    if (profilePath && !profile) return false;
    bool bootMetrics=getenv("PHOENIX_GSOS_BOOT_METRICS")!=NULL;
    bool actionMetrics=getenv("PHOENIX_GSOS_ACTION_METRICS")!=NULL;
    struct { uint start,end; } actions[128];
    uint actionCount=0;
    const char *targetText=getenv("PHOENIX_GSOS_BOOT_TARGET_CRC");
    uint32 targetCRC=0;
    if (targetText) {
        char *end; unsigned long value=strtoul(targetText,&end,16);
        if (!*targetText || *end || value>0xffffffffUL) { free(profile); return false; }
        targetCRC=(uint32)value;
    }
    uint32 *hashes=(bootMetrics||actionMetrics)?calloc(frameLimit+1,sizeof(*hashes)):NULL;
    if ((bootMetrics||actionMetrics) && !hashes) { free(profile); return false; }
    sampleFrame_t samples[kEmulationAudioFrames];
    FE->CPU.limitSpeedFlag = true;
    SetSpeed(0, 0);
    StartSerial();
    if (!OpenRegionTrace(frameLimit)) { CloseRegionTrace(); free(hashes); free(profile); return false; }
    for (uint frame = 1; frame <= frameLimit; frame++) {
        clockFrame=frame;
        bool inputCapture=ApplyInputSteps(frame);
        RunFrame(samples);
        if (inputFailed || !TraceRegionFrame(frame)) { CloseRegionTrace(); free(hashes); free(profile); return false; }
        if (hashes) {
            videoRect_t bounds=gVID_windowRectTbl[pref.videoSize];
            uLong hash=crc32(0,NULL,0);
            for(uint y=bounds.top;y<bounds.bottom;y++)
                hash=crc32(hash,(const Bytef *)(FE->VID_RT.bmPtr+y*FE->VID_RT.bytesPerRow)+bounds.left*2,(bounds.right-bounds.left)*2);
            hashes[frame]=(uint32)hash;
        }
        if (inputCapture && measureStart && actionMetrics) {
            if (actionCount==128) { free(hashes); free(profile); return false; }
            actions[actionCount].start=measureStart;
            actions[actionCount++].end=frame;
            measureStart=0;
        }
        if (profile && frame>=profileFirst && frame<=profileLast) {
            uint pc=FE->CPU_RT.PC&65535, bank=FE->CPU_RT.PBR;
            /* Attribute mapped ROM by the actual fetch page. Bank-zero
             * language-card RAM must not be mislabeled as Phoenix ROM. */
            const uchar *page=FE->CPU_MAP.sp_PBR_flag ?
                FE->CPU_MAP.sp_fetchRAMPtr[pc>>8] : FE->CPU_MAP.fetchRAMPtr+(pc&0xff00);
            if (bank==0 && page==FE->MEM_RT.bank[0xff]+(pc&0xff00)) bank=0xff;
            profile[(bank<<16)|pc]++;
        }
        if (!inputCapture && frame != 1 && frame != 60 && frame != 300 && frame != 1200 && frame != frameLimit) continue;
        printf("Frame %u: PC %02X:%04X A=%04X X=%04X Y=%04X S=%04X D=%04X DB=%02X MSLOT=%02X\n",
            frame, FE->CPU_RT.PBR, FE->CPU_RT.PC & 65535,
            FE->CPU_RT.C, FE->CPU_RT.X, FE->CPU_RT.Y, FE->CPU_RT.S,
            FE->CPU_RT.D, FE->CPU_RT.DBR, GetSMem8(0, 0x07f8));
        printf("State: I=%u IRQ=%u VBL-enable=$%02X pending=$%02X tick=$%08X busy=$%02X VBL-vector=$%08X native-IRQ=$%04X manager=$%08X\n",
            FE->CPU_RT.i,FE->CPU_RT.IRQ,FE->VID.INTEN,FE->VID.INTFLAG,
            GetSMem32(0xe1,0xdc),GetSMem8(0xe1,0xff),GetSMem32(0xe1,0x30),GetSMem16(0,0xffee),GetSMem32(0xe1,0x10));
        if (getenv("PHOENIX_GSOS_STOP_DIAGNOSTICS")) {
            uint sp=FE->CPU_RT.S&65535;
            printf("Native QD vectors: buffer=%08X pattern=%08X\n",GetSMem32(0xe0,0x1fac),GetSMem32(0xe0,0x1e40));
            printf("Stop diagnostics: last-selector=%04X stack=%04X:",GetSMem16(0xe1,0x102c),sp);
            for(uint i=1;i<=64;i++) printf(" %02X",GetSMem8(0,(sp+i)&65535));
            printf("\n");
            if(FE->CPU_RT.PBR==0 && ((FE->CPU_RT.PC&65535)==0xd0a0 || (FE->CPU_RT.PC&65535)==0xd0a1)) {
                uint pc=GetSMem16(0,(sp+2)&65535), bank=GetSMem8(0,(sp+4)&65535);
                printf("Possible exception origin %02X:%04X:",bank,pc);
                for(int i=-16;i<16;i++)printf(" %02X",GetSMem8(bank,(pc+i)&65535));
                printf("\n");
            }
        }
        if (!CaptureFrame(directory, frame)) { CloseRegionTrace(); free(hashes); free(profile); return false; }
    }
    if (!CloseRegionTrace()) { free(hashes); free(profile); return false; }
    if (getenv("PHOENIX_GSOS_STOP_DIAGNOSTICS")) {
        printf("BRAM RTC/cache:");
        for (uint i=0;i<256;i++) if (i<64 || i>=252) printf(" %02X:%02X/%02X", i, FE->RTC.batteryRam[i],GetSMem8(0xe1,0x02c0+i));
        printf("\n");
    }
    const char *dumpPath=getenv("PHOENIX_GSOS_RAM_DUMP");
    if (dumpPath) {
        FILE *dump=fopen(dumpPath,"wb");
        if (!dump) { free(hashes); free(profile); return false; }
        for(uint bank=0;bank<128;bank++) {
            unsigned char bytes[65536];
            for(uint offset=0;offset<65536;offset++)bytes[offset]=GetSMem8(bank,offset);
            if(fwrite(bytes,1,sizeof bytes,dump)!=sizeof bytes) { fclose(dump); free(hashes); free(profile); return false; }
        }
        if(fclose(dump)) {free(hashes);free(profile);return false;}
    }
    if (hashes) {
        if (bootMetrics) {
            uint first=0, run=0;
            for(uint frame=1;frame<=frameLimit;frame++) {
                run=hashes[frame]==hashes[frameLimit]?run+1:0;
                if(run==30 && !first) first=frame-29;
            }
            printf("Boot visual target: crc=%08X firstStable=%u observedFrames=%u (30 consecutive matches; visual completion, not input readiness)\n",hashes[frameLimit],first,frameLimit);
            bool matches=!targetText || hashes[frameLimit]==targetCRC;
            if (!matches || !first) {
                fprintf(stderr,"Boot visual target not established; do not interpret a static error/loading screen as completed startup.\n");
                free(hashes); free(profile); return false;
            }
        }
        for(uint i=0;i<actionCount;i++) {
            uint start=actions[i].start, end=actions[i].end, first=0, run=0;
            for(uint frame=start;frame<=end;frame++) {
                run=hashes[frame]==hashes[end]?run+1:0;
                if(run==30 && !first) first=frame-29;
            }
            printf("Finder action: start=%u capture=%u firstStable=%u elapsed=%u crc=%08X\n",start,end,first,first?first-start:0,hashes[end]);
            if (!first) { free(hashes); free(profile); return false; }
        }
        free(hashes);
    }
    if (profile) {
        FILE *file=fopen(profilePath,"w");
        if (!file) { perror(profilePath); free(profile); return false; }
        fprintf(file,"pc,frames\n");
        for (uint pc=0;pc<(1u<<24);pc++) if (profile[pc]) fprintf(file,"%06X,%u\n",pc,profile[pc]);
        bool good=!ferror(file);
        if (fclose(file)) good=false;
        free(profile);
        if (!good) return false;
    }
    printf("Observation finished. Check the captured screen and CPU stop before claiming GS/OS startup.\n");
    const char *benchmark=getenv("PHOENIX_GSOS_RENDER_BENCHMARK");
    if (benchmark) return RunRenderBenchmark(benchmark,samples,false);
    benchmark=getenv("PHOENIX_GSOS_SCROLL_BENCHMARK");
    if (benchmark) return RunRenderBenchmark(benchmark,samples,true);
    benchmark=getenv("PHOENIX_GSOS_QD_BENCHMARK");
    if (benchmark) return RunRenderBenchmark(benchmark,samples,2);
    const char *query = getenv("PHOENIX_GSOS_VERSION_QUERY");
    if (query && !QueryGSOSVersion(query, samples)) return false;
    return true;
}
