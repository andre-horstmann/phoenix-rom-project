#!/usr/bin/env python3
"""Rounded shapes from an independent pixel-center integer geometry oracle."""
from pathlib import Path
import argparse
parser=argparse.ArgumentParser(description=__doc__)
group=parser.add_mutually_exclusive_group()
group.add_argument("--small",action="store_true")
group.add_argument("--circles",action="store_true")
args=parser.parse_args()
out=[]
def words(name,values):out.append(name+': .word '+','.join(f'${x&65535:04x}' for x in values))
def data(name,values):out.append(name+': .byte '+','.join(f'${x:02x}' for x in values))
initial=bytes((i*73+27)&255 for i in range(128))
pattern=bytes((i*39+17)&255 for i in range(32))
back=bytes(x^255 for x in pattern)
data('initial',initial);data('pattern',pattern);data('back',back)
def inside(x,y,r,w,h):
 t,l,b,e=r
 if not(l<=x<e and t<=y<b):return False
 w=min(max(w,0),e-l);h=min(max(h,0),b-t)
 if not w or not h:return True
 dx=max(0,w-1-2*min(x-l,e-1-x));dy=max(0,h-1-2*min(y-t,b-1-y))
 return dx*dx*h*h+dy*dy*w*w<=w*w*h*h
cases=[]
for mode in [128,0]:
 bits=2 if mode else 4;mask=(1<<bits)-1;imagewidth=64//bits
 for origin in [(0,0),(-3,-5)]:
  top,left=origin
  shapes=[((top+1,left+1,top+15,left+imagewidth-1),8,8),((top-2,left-2,top+12,left+imagewidth+3),5,11),((top,left,top+16,left+imagewidth),0,7),((top-2,left-160,top+198,left+160),320,200),((-16000,-16000,16000,16000),32000,32000)]
  if args.small:
   shapes=[((top-2,left-3,top+18,left+imagewidth+2),w,h)
           for w,h in [(26,8),(20,6),(36,12),(30,10),(22,8),(64,64),(2,63),(63,2)]]
  if args.circles:
   shapes=[((top,left,top+d,left+d),d,d) for d in [10,38,54,64]]
  for ri,(rect,w,h) in enumerate(shapes):
   for selector in ([0x5d,0x5e,0x61] if args.small or args.circles else range(0x5d,0x62)):
    n=len(cases);pen=[0,1,2,3,0x8000,0x8001,0x8002,0x8003][n%8];pw,ph=(1,1) if n%3 else (2,3)
    result=bytearray(initial)
    for iy in range(16):
     for ix in range(imagewidth):
      x,y=left+ix,top+iy
      yes=inside(x,y,rect,w,h)
      if selector==0x5d:
       t,l,b,e=rect
       yes &= not inside(x,y,(t+ph,l+pw,b-ph,e-pw),max(0,w-2*pw),max(0,h-2*ph))
      if not yes:continue
      i=iy*8+ix*bits//8;shift=8-bits-(ix*bits%8);old=result[i]>>shift&mask
      pat=back if selector==0x5f else pattern
      bpr=2 if mode else 4
      value=pat[(y%8)*bpr+(x%8)*bits//8]>>(8-bits-(x*bits%8))&mask
      if selector==0x60:value=old^mask
      elif selector in (0x5d,0x5e):
       if pen&0x8000:value^=mask
       value=(value,old|value,old^value,old&~value)[pen&3]
      result[i]=(result[i]&~(mask<<shift))|value<<shift
    words(f'rect{n}',rect);data(f'pixels{n}',result)
    cases.append(f'    .word {mode},{top&65535},{left&65535},rect{n},{w},{h},${selector*256+4:04x},{pen},{pw},{ph},pixels{n}')
out+=['cases:',*cases,'cases_end:']
Path(__file__).with_name('circle-round-rect-fixtures.inc' if args.circles else 'small-round-rect-fixtures.inc' if args.small else 'round-rect-fixtures.inc').write_text('\n'.join(out)+'\n')
