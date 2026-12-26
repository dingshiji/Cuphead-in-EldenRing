"""Read-only verification. Does not extract files, launch the game or access saves."""
import hashlib
import json
from pathlib import Path
import sys
import zipfile

root = Path(__file__).resolve().parent

def require(ok, name):
    if not ok:
        raise SystemExit(f"Mismatch: {name}")

def check(path):
    expected, name = (root / 'SHA256SUMS').read_text().split()
    with path.open('rb') as stream:
        require(hashlib.file_digest(stream, 'sha256').hexdigest() == expected, 'ZIP SHA256')
    prefix = Path(name).stem + '/'
    with zipfile.ZipFile(path) as archive:
        data = lambda key: archive.read(prefix + key)
        manifest = json.loads(data('package.json'))
        version = (root / 'VERSION').read_text().strip()
        require(manifest['version'] == version and name == f'CupheadER-{version}.zip', 'version')
        files = manifest['files']
        expected_names = {prefix + row['path'] for row in files} | {prefix+'package.json',prefix+'GamePath.txt'}
        require(sorted(expected_names) == sorted(archive.namelist()), 'inventory')
        require(data('GamePath.txt') == b'', 'blank GamePath')
        for row in files:
            require(hashlib.sha256(data(row['path'])).hexdigest() == row['sha256'], row['path'])
        for item in (root/'launcher').rglob('*'):
            if item.is_file():
                require(data(item.relative_to(root/'launcher').as_posix()) == item.read_bytes(), item.name)
        require(data('AGENTS.md') == (root/'AGENTS.md').read_bytes(), 'AGENTS.md')
        controller = data('support/controller.txt')
        marker = b'-- CUPHEAD LOCAL ENCOUNTER BUILD'
        require(controller[controller.index(marker):] == (root/'src/runtime77.lua').read_bytes(), 'controller')
        print(f'OK: {len(files)} manifest entries, launcher, controller and AGENTS.md')

if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Usage: python verify_release.py PATH_TO_PLAYER_ZIP')
    check(Path(sys.argv[1]))
