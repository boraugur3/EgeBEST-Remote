"""Repeatable local Windows build; does not install or publish the result."""
import os
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
tools = Path(os.environ.get('EGEBEST_BUILD_TOOLS', str(Path(os.environ['LOCALAPPDATA']) / 'EgebestBuild')))
cargo = Path.home() / '.cargo' / 'bin'
env = dict(os.environ)
env['PATH'] = os.pathsep.join([str(cargo), str(tools / 'flutter' / 'bin'),
                            str(Path(sys.executable).parent), r'C:\Program Files\LLVM\bin', env['PATH']])
env['VCPKG_ROOT'] = str(tools / 'vcpkg')
env.setdefault('LIBCLANG_PATH', r'C:\Program Files\LLVM\bin')
env['RUSTUP_TOOLCHAIN'] = '1.75.0'
env['CARGO_BUILD_JOBS'] = '4'
env.setdefault('EGEBEST_BUILD_SEQUENCE', '2')
# Device reporting is an explicit build setting. No credentials are embedded.
if env.get('EGEBEST_CONTROL_URL') and not env['EGEBEST_CONTROL_URL'].startswith('https://'):
    raise SystemExit('EGEBEST_CONTROL_URL must use HTTPS')
if env.get('EGEBEST_AUTO_UPDATE') == '1':
    for name in ('EGEBEST_RELEASE_URL', 'EGEBEST_RELEASE_PUBLIC_KEY', 'EGEBEST_BUILD_SEQUENCE'):
        if not env.get(name):
            raise SystemExit('Automatic updates require ' + name)
required = [cargo / 'cargo.exe', tools / 'flutter' / 'bin' / 'flutter.bat',
            root / 'src' / 'bridge_generated.rs', root / 'flutter' / 'lib' / 'generated_bridge.dart']
missing = [str(p) for p in required if not p.is_file()]
if missing:
    raise SystemExit('Missing prerequisites:\n' + '\n'.join(missing))
role = '--egebest-operator' if '--operator' in sys.argv else '--egebest-customer'
extra = [arg for arg in sys.argv[1:] if arg != '--operator']
subprocess.run([sys.executable, str(root / 'build.py'), '--flutter', '--portable',
                role, '--hwcodec', *extra], cwd=root, env=env, check=True)
