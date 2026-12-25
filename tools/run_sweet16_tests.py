#!/usr/bin/env python3
"""Run Phoenix's guest tests with a separately licensed Sweet16 macOS checkout."""
from pathlib import Path
import argparse, hashlib, json, os, platform, shutil, subprocess, sys
ROOT = Path(__file__).resolve().parents[1]
PIN = 'bec9242d781201e1be3e6075a94e8bb8e677082a'

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--sweet16', type=Path, required=True)
    p.add_argument('--ca65', default='ca65')
    p.add_argument('--ld65', default='ld65')
    p.add_argument('--probe-only', action='store_true', help='Build the optional disk bootstrap observation probe')
    a = p.parse_args()
    if platform.system() != 'Darwin':
        p.exit(1, 'The optional Sweet16 integration driver requires macOS and Xcode.\n')
    sweet16 = a.sweet16.resolve()
    if not (sweet16/'src/core/fasteddie.h').is_file():
        p.exit(1, '--sweet16 must identify an existing Sweet16 source checkout.\n')
    version = subprocess.check_output(['git', '-C', str(sweet16), 'rev-parse', 'HEAD'], text=True).strip()
    if version != PIN:
        p.exit(1, f'This release integration driver is validated with Sweet16 {PIN}; use a checkout at that revision.\n')
    # Make prerequisites and targets cannot safely encode whitespace here.
    if any(c.isspace() for c in str(ROOT)+str(sweet16)):
        p.exit(1, 'Integration checkout paths must not contain whitespace.\n')
    build = ROOT/'build/integration'
    build.mkdir(parents=True, exist_ok=True)
    app = build/'Sweet16Test.app'
    rom = ROOT/'release/Sweet16PhoenixROM01.bin'
    before = hashlib.sha256(rom.read_bytes()).hexdigest()
    env = dict(os.environ)
    subprocess.run(['make', '-C', str(sweet16), 'all', f'APP={app}', f'PHOENIX_ROM={rom}'], env=env, check=True)
    goal = 'firmware-gsos-probe' if a.probe_only else 'test-firmware'
    command = ['make', '-f', 'tests/sweet16.mk', goal, f'SWEET16_DIR={sweet16}',
               f'FIRMWARE_DIR={ROOT/"firmware"}', f'FIRMWARE_BUILD={build/"firmware"}',
               f'PHOENIX_ROM={rom}', f'APP={app}', f'CA65={a.ca65}', f'LD65={a.ld65}']
    log = build/('probe-build.log' if a.probe_only else 'tests.log')
    with log.open('w') as out:
        completed = subprocess.run(command, cwd=ROOT, env=env, stdout=out, stderr=subprocess.STDOUT)
    if completed.returncode:
        sys.stderr.write('\n'.join(log.read_text().splitlines()[-35:])+'\n')
        p.exit(completed.returncode, f'Integration test failed; see {log}.\n')
    assert hashlib.sha256(rom.read_bytes()).hexdigest() == before
    if a.probe_only:
        shutil.copy2(rom, build/'firmware/Sweet16PhoenixROM01.bin')
        print('Bootstrap observation probe:', build/'firmware/gsos-probe')
        return
    rebuilt = build/'firmware/Sweet16PhoenixROM01.bin'
    if rebuilt.read_bytes() != rom.read_bytes():
        p.exit(1, 'Integration linker output differs from the current ROM release.\n')
    record = {'project':'Phoenix ROM Project', 'version':'2.0', 'suite':'Sweet16 firmware integration',
              'sweet16_commit':version, 'rom_sha256':before, 'ram_kib':[512,8192],
              'result':'passed', 'platform':platform.system()+' '+platform.machine(),
              'successful_test_output_lines':sum('passed' in line or 'ROM 01, 3600 frames' in line for line in log.read_text().splitlines())}
    (build/'result.json').write_text(json.dumps(record, indent=2)+'\n')
    print(json.dumps(record, indent=2))
if __name__ == '__main__':
    main()
