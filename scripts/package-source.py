"""Build a local source archive only after a redacted credential preflight.

This is a conservative pattern gate, not proof of absence of every secret.
Nothing is uploaded. Tracked files are checked even when Git ignores them.
"""
import argparse
import hashlib
from pathlib import Path, PurePosixPath
import re
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
TEST_KEY = 'libs/hbb_common/tests/data/websocket-key.pem'
TEST_KEY_SHA = 'abae151e8e9cb2bc10a932608e767382d653038111cdf2cbd9194530fb627ebe'
PATTERNS = {
    'private-key': re.compile(rb'-----BEGIN (?:[A-Z ]+ )?PRIVATE KEY-----'),
    'provider-token': re.compile(rb'(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|AKIA[A-Z0-9]{16}|sk-proj-[A-Za-z0-9_-]{35,})'),
    'credential-literal': re.compile(rb'''(?im)\b(?:password|passwd|secret|deploy[_-]?key|api[_-]?key|session[_-]?key)\s*[=:]\s*["'](?=[A-Za-z0-9+/=_@!.-]{24,}["'])(?=[^"'\r\n]*[0-9])(?=[^"'\r\n]*[A-Za-z])[A-Za-z0-9+/=_@!.-]+["']'''),
}


def inspect_entry(name, data):
    path = PurePosixPath(name)
    base = path.name.lower()
    problems = []
    if (path.is_absolute() or '..' in path.parts or '\\' in name
            or any(part in {'.git', '.ssh'} for part in path.parts)):
        problems.append((name, 0, 'unsafe-path'))
    if (base == '.env' or (base.startswith('.env.') and base != '.env.example')
            or base in {'id_ed25519', 'id_rsa', 'deploy.key', 'secrets.json', 'credentials.json'}
            or base.endswith(('.pfx', '.p12', '.sqlite', '.sqlite-wal', '.log', '-private.pem', '_private.pem'))):
        problems.append((name, 0, 'sensitive-filename'))
    for kind, pattern in PATTERNS.items():
        for match in pattern.finditer(data):
            if (kind == 'private-key' and name == TEST_KEY
                    and hashlib.sha256(data).hexdigest() == TEST_KEY_SHA):
                continue
            problems.append((name, data[:match.start()].count(b'\n') + 1, kind))
    return problems


def source_files():
    files = set()
    for directory in (ROOT, ROOT / 'libs/hbb_common'):
        listing = subprocess.check_output(
            ['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=directory)
        for name in listing.decode('utf-8').split('\0'):
            path = directory / name
            if name and path.is_file():
                if path.is_symlink() or not path.resolve().is_relative_to(ROOT.resolve()):
                    raise ValueError('Source file escapes repository or is a symlink')
                files.add(path.relative_to(ROOT))
    for name in ('src/bridge_generated.rs', 'src/bridge_generated.io.rs',
                 'flutter/lib/generated_bridge.dart', 'flutter/lib/generated_bridge.freezed.dart',
                 'flutter/windows/runner/bridge_generated.h'):
        path = ROOT / name
        if path.is_file():
            if path.is_symlink() or not path.resolve().is_relative_to(ROOT.resolve()):
                raise ValueError('Generated file escapes repository or is a symlink')
            files.add(Path(name))
    return sorted(files)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check-only', action='store_true')
    parser.add_argument('--output-name', default='Egebest-Remote-Kaynak.zip')
    args = parser.parse_args()
    if Path(args.output_name).name != args.output_name or not args.output_name.endswith('.zip'):
        parser.error('--output-name must be a ZIP filename, not a path')
    # Snapshot exactly the bytes checked; never read unchecked bytes into the ZIP.
    entries = [(name.as_posix(), (ROOT / name).read_bytes()) for name in source_files()]
    problems = [p for name, data in entries for p in inspect_entry(name, data)]
    if problems:
        for name, line, kind in problems:
            print(f'BLOCKED {name}:{line}: {kind} (value redacted)')
        raise SystemExit('Source packaging stopped; review candidates before publishing.')
    print(f'Credential preflight passed: {len(entries)} files. Nothing published.')
    if not args.check_only:
        target = ROOT / 'artifacts' / args.output_name
        target.parent.mkdir(exist_ok=True)
        temporary = target.with_suffix('.zip.tmp')
        with zipfile.ZipFile(temporary, 'w', zipfile.ZIP_DEFLATED) as archive:
            for name, data in entries:
                archive.writestr(name, data)
        temporary.replace(target)
        print(f'Local source archive: {target}')


if __name__ == '__main__':
    main()
