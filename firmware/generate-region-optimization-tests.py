#!/usr/bin/env python3
"""Generate exact regions/pixels from independent sets of integer coordinates."""
from pathlib import Path
import argparse
import re
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--palette", action="store_true", help="native logical icon palette mapping")
parser.add_argument("--copy", action="store_true", help="complex clipped packed pixel copies")
parser.add_argument("--aligned", action="store_true", help="simple icon spans with word interiors and odd byte tails")
args=parser.parse_args()
palette=args.palette
copy=args.copy

out=[]
def words(label,values):
    out.append(label+': .word '+','.join(f'${v & 65535:04x}' for v in values))
def data(label,values):
    out.append(label+': .byte '+','.join(f'${v:02x}' for v in values))
def rect(r):
    t,l,b,e=r
    return {(x,y) for y in range(t,b) for x in range(l,e)}
def region(points,split=False):
    if not points:return [10,0,0,0,0]
    xs=[x for x,y in points];ys=[y for x,y in points]
    t,l,b,r=min(ys),min(xs),max(ys)+1,max(xs)+1
    header=[0,t,l,b,r]
    if len(points)==(b-t)*(r-l) and not split:return [10,t,l,b,r]
    stream=[];previous=set()
    for y in range(t,b+1):
        current={x for x in range(l,r) if (x,y) in points}
        changes=current^previous
        if changes:
            edges=[];inside=False
            for x in range(l,r+1):
                value=x in changes
                if value!=inside:edges.append(x);inside=value
            if split:
                for i in range(0,len(edges),2):
                    if edges[i+1]-edges[i]>=2:
                        m=(edges[i]+edges[i+1])//2
                        edges[i+1:i+1]=[m,m]
                        break
            stream.extend([y,*edges,0x3fff])
        previous=current
    result=header+stream+[0x3fff];result[0]=len(result)*2
    return result

pairs=[((0,0,8,16),(2,3,6,11)),((0,0,4,8),(2,4,7,12)),
       ((0,0,4,4),(4,4,8,8)),((0,0,4,4),(0,4,4,8)),
       ((-4,-6,3,7),(-2,-3,5,10)),((0,0,8,16),(0,0,8,16)),
       ((0,0,0,0),(1,2,4,7)),((0,0,8,16),(0,0,0,0)),
       ((0,0,0,0),(0,0,0,0)),((0,0,2,4),(4,8,6,12)),
       ((0,0,8,4),(2,0,6,8)),((0,0,8,16),(0,4,8,12))]
boolean=[]
for pair in pairs:
    a,b=map(rect,pair)
    for op in range(4):
        i=len(boolean);name=f'b{i}'
        words(name+'a',region(a));words(name+'b',region(b))
        result=(a&b,a|b,a-b,a^b)[op]
        words(name+'e',region(result))
        boolean.append(f'    .word {name}a,{name}b,{name}e,${0x7104+op*0x100:04x},{i%3*4}')
# Exercise the general bounded sweep, signed coordinates and non-rectangular rows.
for shift in (-16370,-9,0,16370):
    a={(shift+x,y) for y in range(-3,6) for x in range(10) if x<3 or (y%3 and x>5)}
    b={(shift+x,y) for y in range(-1,8) for x in range(2,12) if y<3 or x>7}
    for op in range(4):
        i=len(boolean);name=f'b{i}'
        words(name+'a',region(a));words(name+'b',region(b));words(name+'e',region((a&b,a|b,a-b,a^b)[op]))
        boolean.append(f'    .word {name}a,{name}b,{name}e,${0x7104+op*0x100:04x},{i%3*4}')
# Near-boundary rectangle pairs specifically exercise the allocation-free path.
for shift in (-16384,16370):
    a={(shift+x,y) for y in range(4) for x in range(8)}
    b={(shift+x,y) for y in range(2,6) for x in range(4,12)}
    for op in range(4):
        i=len(boolean);name=f'b{i}'
        words(name+'a',region(a));words(name+'b',region(b));words(name+'e',region((a&b,a|b,a-b,a^b)[op]))
        boolean.append(f'    .word {name}a,{name}b,{name}e,${0x7104+op*0x100:04x},{i%3*4}')
# Force the stack-output overflow retry and the wide-span heap fallback.
for a,b in [({(x,y) for y in range(20) for x in range(12) if (x+y)%4<2},
             {(5,y) for y in range(20)}),
            ({(x,y) for y in range(3) for x in (0,1,2046,2047)},
             {(x,y) for y in range(1,4) for x in (1,2,2045,2046)})]:
    for op in range(4):
        i=len(boolean);name=f'b{i}'
        words(name+'a',region(a));words(name+'b',region(b))
        words(name+'e',region((a&b,a|b,a-b,a^b)[op]))
        boolean.append(f'    .word {name}a,{name}b,{name}e,${0x7104+op*0x100:04x},{i%3*4}')
if copy:
    # Algebra has its full independent suite; keep this guest focused on all
    # packed-copy phases within the runner's 20-KiB program limit.
    out=[line for line in out if not (m:=re.match(r'b(\d+)[abe]:',line)) or int(m[1])<4]
    boolean=boolean[:4]
out.extend(['boolean_cases:',*boolean,'boolean_cases_end:'])
initial=bytes.fromhex('1be4728d459acf10a35c69b2de81047f56a9f03ce1278bd439c65aa5700f96eb')
pattern=bytes.fromhex('e41b936c5aa5f00f3cc396692dd2b44787d816e9a55aff00c33c6996d22d4bb4')
data('initial',initial);data('pattern',pattern)
constant=bytes.fromhex('3ca5')*16;data('constant_pattern',constant)
pen_mask=bytes.fromhex('a53cff005a817e18');data('pen_mask',pen_mask)
graphics=[]
for mode in (0x80,0):
    bits=2 if mode else 4;width=32//bits;mask=(1<<bits)-1
    for origin in (0,-3):
        left=origin;top=origin//2
        domain={(left+x,top+y) for y in range(8) for x in range(width)}
        clip={(x,y) for x,y in domain if x-left<3 or x-left>=5 or y-top in (0,7)}
        vis={(x,y) for x,y in domain if y-top<6 or x-left<width-2}
        if args.aligned:
            clip=domain
            vis={(x,y) for x,y in domain if x-left<width-8//bits}
        shape={(x,y) for x,y in domain if (y-top)%3 and ((x-left)%5<3)}
        group=f'g{mode}_{-origin}'
        words(group+'c',region(clip));words(group+'v',region(vis));words(group+'s',region(shape))
        words(group+'f',region(clip,split=True)) # Valid point renderer fallback.
        operations=[(0x7d04,0),(0x7a04,0),(0x7a04,1),(0x7a04,2),(0x7a04,3),(0x7a04,0x8000),(0x7b04,0),(0x7c04,0),(0x5704,0),(0x5704,0x4000),(0x7a04,0x4000),(0x5304,0x4000),*( (0x5304,p) for p in (0,1,2,3,0x8000) ),*( (kind,f) for kind in (0xfffe,0xffff) for f in (0xf000,1,2,3,4,5,6,7) )]
        if copy:operations=[(kind,tm) for kind in (0xfffa,0xfffb,0xfffc,0xfffe,0xffff) for tm in (0,1,2,3,0x8000,0x8001,0x8002,0x8003)]
        if args.aligned:operations=[(kind,f)for kind in (0xfffe,0xffff)for f in (0xf000,1,2,3,4,5,6,7)]
        for selector,pen in operations:
            if palette and selector>=0xfffe:pen=(pen&7)|0xa500
            partial=origin!=0 and selector<0xfffe and selector in (0x7a04,0x7b04,0x7c04,0x7d04,0x5304,0x5704)
            empty_pen=partial and mode==0x80 and selector==0x7a04 and pen==3
            output=bytearray(initial)
            if copy:
                delta={0xfffa:3,0xfffb:2,0xfffc:1}.get(selector,0)
                target={(x,y) for x,y in domain if x>=left+delta}
            elif selector>=0xfffe:
                icon_left=left+(selector==0xfffe)
                target={(x,y) for x,y in domain if x>=icon_left}
            elif selector==0x5304:
                target={(x,y) for x,y in domain if x in (left,left+width-1) or y in (top,top+7)}
            else:target=domain if selector==0x5704 else shape
            area=clip&vis&target
            if empty_pen:area=set()
            elif partial:area={p for p in area if pen_mask[p[1]%8]&(0x80>>(p[0]%8))}
            for x,y in area:
                byte=(y-top)*4+(x-left)*bits//8;shift=8-bits-((x-left)*bits%8)
                old=initial[byte]>>shift&mask
                row_bytes=2 if mode else 4
                active_pattern=constant if pen==0x4000 else pattern
                value=active_pattern[(y%8)*row_bytes+(x%8)*bits//8]>>(8-bits-(x*bits%8))&mask
                if copy:
                    sx=x-left-delta
                    source=initial if selector==0xffff else pattern
                    si=(y-top)*4+sx*bits//8;ss=8-bits-(sx*bits%8)
                    value=source[si]>>ss&mask
                    if pen&0x8000:value^=mask
                    value=(value,old|value,old^value,old&~value)[pen&3]
                elif selector>=0xfffe:
                    sx=x-icon_left
                    logical_x=sx if bits==4 else sx//2
                    si=(y-top)*4+logical_x//2;ss=4-(logical_x%2)*4
                    color=initial[si]>>ss&15;imask=pattern[si]>>ss&15
                    gray=0 if logical_x%4==(2 if y%2==0 else 0) else 15
                    if pen&2:color=3
                    if pen&4:color&=gray
                    if pen&1:color=0 if color else 15
                    if palette:color=(color&10)|((~color)&5)
                    if bits==2:
                        component=2 if sx%2==0 else 0
                        color=color>>component&3;imask=imask>>component&3
                    value=(old&~imask)|(color&imask)
                elif selector==0x7c04:value=old^mask
                elif selector in (0x7a04,0x5304):
                    if pen&0x8000:value^=mask
                    value=(value,old|value,old^value,old&~value)[pen&3]
                output[byte]=(output[byte]&~(mask<<shift))|((value&mask)<<shift)
            expected=f'pixels{len(graphics)}';data(expected,output)
            clip_label=group+('f' if selector==0x5704 or (selector==0x5304 and pen==3) else 'c')
            graphics.append(f'    .word ${mode:04x},${top&65535:04x},${left&65535:04x},{clip_label},{group}v,{group}s,${selector:04x},${(pen|(0x3000 if empty_pen else 0x2000) if partial else pen):04x},{expected}')
out.extend(['graphics_cases:',*graphics,'graphics_cases_end:'])
for face,label in ((0,'font_pixels'),(4,'underline_pixels')):
    output=bytearray(initial)
    glyph={(x,y) for y in range(-2,1) for x in range(3)}
    if face:glyph|={(x,1) for x in range(3)}
    for x,y in glyph&clip&vis:
        byte=(y-top)*4+(x-left)//2;shift=4-((x-left)%2)*4
        output[byte]&=~(15<<shift)
    data(label,output)
Path(__file__).with_name(('aligned-palette-icon-fixtures.inc' if palette else 'aligned-icon-fixtures.inc') if args.aligned else 'copy-spans-fixtures.inc' if copy else 'palette-icon-fixtures.inc' if palette else 'region-optimization-fixtures.inc').write_text('; Generated by generate-region-optimization-tests.py; do not edit.\n'+'\n'.join(out)+'\n')
print(f'{len(boolean)} region algebra and {len(graphics)} pixel cases')
