"""Verify every shipped original file and the one intentional Dart UI change."""
import hashlib
import json
from pathlib import Path

root=Path(__file__).resolve().parents[1]
out=root/'artifacts/customer-compat-msi'
records=json.loads((root/'artifacts/customer-package-comparison/comparison.json').read_text())['old10']['files']
def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()
checked=0
for name,record in records.items():
    fid='ClientExe' if name=='EgebestRemoteTest.exe' else 'i'+hashlib.sha256(('file/'+name).encode()).hexdigest()[:24]
    actual=sha(out/'extracted15/File'/fid)
    expected=sha(out/'payload15'/name) if name=='data/app.so' else record['sha256']
    if actual!=expected: raise RuntimeError('MSI payload mismatch: '+name)
    checked+=1
report={'msiVersion':'1.5.15','originalFilesVerified':checked-1,
        'changedOriginalFiles':['data/app.so'],'addedFiles':['LICENCE.txt'],
        'nativeCore':'original build 10, unchanged',
        'sha256':sha(out/'EgeBEST-Destek-Kurulum.msi'),
        'uiSha256':sha(out/'payload15/data/app.so'),
        'installedAcceptance':'pending Windows administrator approval',
        'otherWindows11Acceptance':'not run'}
(out/'verification15.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2))
