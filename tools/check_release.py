#!/usr/bin/env python3
"""Check the current release image and its reproducible build."""
from pathlib import Path
import argparse, hashlib, json, struct
ROOT = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('--rom', type=Path, required=True)
a = p.parse_args()
m = json.loads((ROOT/'release/manifest.json').read_text())
data = a.rom.read_bytes()
if len(data) != m['size'] or hashlib.sha256(data).hexdigest() != m['sha256']:
    p.exit(1, 'ROM does not match the documented release 2.0.\n')
if data != (ROOT/'release'/m['file']).read_bytes():
    p.exit(1, 'Rebuilt and bundled ROM images differ.\n')
if data[m['signature_offset']:].split(b'\0', 1)[0] != m['loader_signature'].encode():
    p.exit(1, 'Unexpected loader signature.\n')
if b'Phoenix ROM v2.0' not in data:
    p.exit(1, 'Release banner does not identify version 2.0.\n')
reset, = struct.unpack_from('<H', data, 0x1fffc)
if not 0xd000 <= reset <= 0xffff:
    p.exit(1, 'Reset target is outside the bank-zero ROM window.\n')
print(f"Phoenix ROM 2.0 verified: {len(data)} bytes, SHA-256 {m['sha256']}")
