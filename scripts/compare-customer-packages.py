"""Inspect the embedded portable payload without running either installer."""
import hashlib
import json
from pathlib import Path
import brotli

root = Path(__file__).resolve().parents[1]
downloads = Path.home() / 'Downloads'
out = root / 'artifacts' / 'customer-package-comparison'
packages = {
    'old10': downloads / 'EgeBEST-Test-11/EgeBEST-Destek-install.exe',
    'new12': downloads / 'EgeBEST-Test-12/EgeBEST-Destek-Tam-Kurulum-install.exe',
}

def payload(binary):
    offset = 0
    while True:
        start = binary.find(b'rustdesk', offset)
        if start < 0:
            raise ValueError('No valid embedded package')
        offset = start + 8
        at = offset
        files = {}
        try:
            while binary[at:at+8] != b'rustdesk':
                size = int.from_bytes(binary[at:at+4], 'big'); at += 4
                if not 0 < size < 1024: raise ValueError('path length')
                name = binary[at:at+size].decode('utf8').replace('\\', '/'); at += size
                if name.startswith('./'): name = name[2:]
                if not name or name.startswith('/') or ':' in name or '..' in name.split('/'): raise ValueError('path')
                size = int.from_bytes(binary[at:at+4], 'big'); at += 4
                if not 0 < size < len(binary)-at: raise ValueError('file length')
                data = brotli.decompress(binary[at:at+size]); at += size
                expected = binary[at:at+32]; at += 32
                if hashlib.md5(data).hexdigest().encode() != expected: raise ValueError('payload checksum')
                files[name] = data
                if len(files) > 10000: raise ValueError('file count')
            if 'librustdesk.dll' in files: return files
        except (ValueError, UnicodeError, brotli.error):
            pass

records = {}
for version, path in packages.items():
    raw = path.read_bytes()
    files = payload(raw)
    records[version] = {'packageSha256': hashlib.sha256(raw).hexdigest(), 'files': {}}
    for name, data in files.items():
        target = out / version / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        records[version]['files'][name] = {'size':len(data),'sha256':hashlib.sha256(data).hexdigest()}
old, new = records['old10']['files'], records['new12']['files']
records['changed'] = [name for name in sorted(old.keys() | new.keys()) if old.get(name) != new.get(name)]
(out / 'comparison.json').write_text(json.dumps(records, indent=2), encoding='utf8')
print(json.dumps({'counts': {v:len(r['files']) for v,r in records.items() if v != 'changed'}, 'changed':records['changed']}, indent=2))
