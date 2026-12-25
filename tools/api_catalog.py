#!/usr/bin/env python3
"""Describe the current ROM dispatch tables, using linked debug symbols."""
from pathlib import Path
import argparse, re, struct

def fields(line):
    return {m[1]: m[2] if m[2] is not None else m[3]
            for m in re.finditer(r'(\w+)=(?:"([^"]*)"|([^,\s]+))', line)}

def catalog(rom, debug):
    segments = {}
    symbols = {}
    for line in debug.splitlines():
        if line.startswith('seg\t'):
            row = fields(line)
            if 'ooffs' in row:
                segments[row['id']] = row
        elif line.startswith('sym\t'):
            row = fields(line)
            if row.get('type') == 'lab' and 'seg' in row and 'val' in row:
                symbols.setdefault(row['name'], []).append(row)
    def offset(sym):
        seg = segments[sym['seg']]
        return int(seg['ooffs'], 0) + int(sym['val'], 0) - int(seg['start'], 0)
    def address(sym):
        pos = offset(sym)
        return (0xfe0000 if pos < 65536 else 0xff0000) + pos % 65536
    def lookup(name):
        rows = symbols[name]
        if len(rows) != 1:
            raise ValueError(f'Ambiguous symbol: {name}')
        return rows[0]
    def word(pos):
        return struct.unpack_from('<I', rom, pos)[0]
    def filepos(addr):
        bank = addr >> 16
        if bank not in (0xfe, 0xff):
            raise ValueError(f'Non-ROM table address: {addr:06X}')
        return (bank - 0xfe) * 65536 + (addr & 65535)
    reverse = {}
    for name, rows in symbols.items():
        if name.startswith('@'):
            continue
        for row in rows:
            if row['seg'] in segments:
                reverse.setdefault(address(row), []).append(name)
    bad = address(lookup('unsupported_tool'))
    absent_version = address(lookup('unavailable_tool_version'))
    names = {1:'Tool Locator', 2:'Memory Manager', 3:'Miscellaneous Tools',
             4:'QuickDraw II', 5:'Desk Manager', 6:'Event Manager', 7:'Scheduler',
             8:'Sound Tools', 9:'ADB Tools', 10:'SANE', 11:'Integer Math',
             12:'Text Tools', 13:'Serial I/O', 14:'Window Manager'}
    tpt = offset(lookup('rom_tpt'))
    lines = ['# ROM API status — version 2.0', '',
             'Generated from the linked ROM tables with `make api-status`.', '',
             'This is the initial ROM dispatch inventory. An entry with a handler',
             'may implement only a subset or a status query. It is not evidence of',
             'complete Apple Toolbox semantics. GS/OS can install additional or',
             'replacement RAM toolsets through the public Tool Locator.', '',
             'A selector is written as `$functiontool`, for example `$0902`.', '',
             '| Toolset | ROM slots with handlers | Unsupported ROM slots | Unavailable version queries |',
             '|---|---:|---:|---:|']
    details = []
    for tool in range(1, word(tpt)):
        ptr = word(tpt + 4*tool)
        name = names.get(tool, f'Toolset {tool:02X}')
        if not ptr:
            lines.append(f'| ${tool:02X} {name} | No initial ROM table | — | — |')
            continue
        pos = filepos(ptr)
        count = word(pos)
        if not 1 <= count <= 257:
            raise ValueError(f'Invalid FPT count: {count}')
        rows = []
        missing = []
        unavailable = []
        for function in range(1, count):
            raw = word(pos + 4*function)
            addr = raw+1 if raw else 0
            selector = f'${function:02X}{tool:02X}'
            if not raw or addr == bad:
                missing.append(selector)
                status = 'Unsupported ROM slot'
            elif addr == absent_version:
                unavailable.append(selector)
                status = 'Version unavailable'
            else:
                status = 'ROM handler; scope is partial'
            targets = ', '.join(f'`{n}`' for n in sorted(set(reverse.get(addr, [])))) or '—'
            rows.append(f'| {selector} | {targets} | {status} |')
        lines.append(f'| ${tool:02X} {name} | {count-1-len(missing)-len(unavailable)} | {len(missing)} | {len(unavailable)} |')
        details += ['', f'## ${tool:02X} {name}', '']
        if missing:
            details += ['Unsupported selectors: '+', '.join(f'`{s}`' for s in missing)+'.', '']
        details += ['| Selector | Linked handler | Initial ROM status |', '|---|---|---|']+rows
    lines += ['', 'Toolsets numbered $0F and above have no slot in the initial ROM TPT.',
              'This includes disk-supplied managers used by GS/OS. A missing initial',
              'ROM table does not mean the corresponding System 6 RAM tool cannot run.',
              '', 'Unsupported version/status calls normally return `funcNotFoundErr`',
              '($0002). Other unknown parameter frames can enter a diagnostic stop.',
              'Unadvertised function numbers are also unsupported. See',
              '[known incompatibilities](INCOMPATIBILITIES.md) for behavioral limits.']
    return '\n'.join(lines+details)+'\n'

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--rom', type=Path, required=True)
    p.add_argument('--debug', type=Path, required=True)
    p.add_argument('--output', type=Path, required=True)
    p.add_argument('--check', action='store_true')
    a = p.parse_args()
    text = catalog(a.rom.read_bytes(), a.debug.read_text())
    if a.check:
        if not a.output.exists() or a.output.read_text() != text:
            p.exit(1, 'ROM API inventory is stale; run make api-status.\n')
        print('Current ROM API inventory verified.')
    else:
        a.output.write_text(text)
        print(f'Wrote {a.output}')
if __name__ == '__main__':
    main()
