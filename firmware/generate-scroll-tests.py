#!/usr/bin/env python3
"""Independent per-coordinate ScrollRect oracle; emits assembly fixtures only."""
from pathlib import Path
p=Path(__file__).with_name('scroll-test.s')
s=p.read_text().split('; Cases below are maintained by generate-scroll-tests.py.')[0]
initial=bytes.fromhex('1be4728d459acf10a35c69b2de81047f56a9f03ce1278bd439c65aa5700f96eb')
cases=[]
for mode in (0x80,0):
    for dx,dy,kind in [(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(2,2,0),(-3,-2,0),(0,32767,0),(-32768,0,0),(1,1,1),(-1,-1,3),(1,-2,2),(0,0,1),(0,1,2),(4,0,2),(0,-1,1),(0,2,0x300),(2,-2,0),(-2,2,0),(32767,0,0),(0,-32768,0),(1,1,0x8000),(-1,-1,0x4000),(1,-2,0x8002)]:
        background=(kind>>8)&0x3f
        clip_kind=kind&255
        bits=2 if mode else 4
        width=32//bits
        mask=(1<<bits)-1
        source=[[initial[y*4+x*bits//8]>>(8-bits-(x*bits%8))&mask for x in range(width)] for y in range(8)]
        area={(x,y) for y in range(8) for x in range(width) if (clip_kind not in (1,3) or x<3 or x>=5) and (clip_kind!=2 or 1<=x<7 and 1<=y<7)}
        output=[row[:] for row in source];exposed=set()
        for x,y in area:
            if (x-dx,y-dy) in area:output[y][x]=source[y-dy][x-dx]
            else:output[y][x]=background;exposed.add((x,y))
        packed=bytearray(32)
        for y,row in enumerate(output):
            for x,v in enumerate(row):packed[y*4+x*bits//8]|=v<<(8-bits-x*bits%8)
        updates=[sum(1<<x for x in range(width) if (x,y) in exposed) for y in range(8)]
        cases.append(f'    .word ${mode:04x},${dx&65535:04x},${dy&65535:04x},{kind}\n    .byte '+','.join(f'${v:02x}' for v in packed)+'\n    .word '+','.join(f'${v:04x}' for v in updates))
p.write_text(s+'; Cases below are maintained by generate-scroll-tests.py.\ncase_count = '+str(len(cases))+'\ncases:\n'+'\n'.join(cases)+'\n')
