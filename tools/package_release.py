#!/usr/bin/env python3
"""Create a deterministic current-source release archive without Git history."""
from pathlib import Path
import hashlib, subprocess, zipfile
ROOT = Path(__file__).resolve().parents[1]
VERSION = (ROOT/'VERSION').read_text().strip()
output = ROOT/'dist'
output.mkdir(exist_ok=True)
archive = output/f'phoenix-rom-project-{VERSION}.zip'
if (ROOT/'.git').exists():
    names = subprocess.check_output(['git', 'ls-files', '-z'], cwd=ROOT).decode().split('\0')
else:
    names = (ROOT/'release/source-files.txt').read_text().splitlines()
files = []
for name in filter(None, names):
    relative = Path(name)
    if relative.is_absolute() or '..' in relative.parts or any(part in {'.git','build','dist','.local','__pycache__'} for part in relative.parts):
        raise ValueError(f'Invalid release path: {name}')
    path = ROOT/relative
    if not path.is_file() or path.is_symlink():
        raise ValueError(f'Release path must be a regular file: {name}')
    files.append(path)
if not files or ROOT/'LICENSE' not in files:
    raise ValueError('Stage/commit the current source files before packaging.')

with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as out:
    for path in sorted(files):
        if path.is_symlink():
            raise ValueError(f'Release cannot include a symbolic link: {path}')
        info = zipfile.ZipInfo(f'phoenix-rom-project-{VERSION}/'+path.relative_to(ROOT).as_posix(), date_time=(1980,1,1,0,0,0))
        info.external_attr = 0o100644 << 16
        info.compress_type = zipfile.ZIP_DEFLATED
        out.writestr(info, path.read_bytes(), compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
(output/'SHA256SUMS').write_text(hashlib.sha256(archive.read_bytes()).hexdigest()+'  '+archive.name+'\n')
print(f'Prepared {archive.name}: {len(files)} current files, no Git history.')
