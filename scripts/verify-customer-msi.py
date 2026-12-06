"""Read the generated MSI database without executing installer actions."""
import ctypes as c
from ctypes import wintypes as w
import json
from pathlib import Path
import sys

msi=c.WinDLL('msi')
msi.MsiOpenDatabaseW.argtypes=[w.LPCWSTR,w.LPCWSTR,c.POINTER(w.UINT)]
msi.MsiDatabaseOpenViewW.argtypes=[w.UINT,w.LPCWSTR,c.POINTER(w.UINT)]
msi.MsiViewExecute.argtypes=[w.UINT,w.UINT]
msi.MsiViewFetch.argtypes=[w.UINT,c.POINTER(w.UINT)]
msi.MsiRecordGetStringW.argtypes=[w.UINT,w.UINT,w.LPWSTR,c.POINTER(w.DWORD)]

def check(result):
    if result: raise RuntimeError('MSI error '+str(result))

def string(record,index):
    size=w.DWORD(32768)
    buf=c.create_unicode_buffer(size.value)
    check(msi.MsiRecordGetStringW(record,index,buf,c.byref(size)))
    return buf.value

db=w.UINT();view=w.UINT()
check(msi.MsiOpenDatabaseW(str(Path(sys.argv[1]).resolve()),None,c.byref(db)))
check(msi.MsiDatabaseOpenViewW(db,'SELECT `Dialog_`, `Control`, `Text` FROM `Control`',c.byref(view)))
check(msi.MsiViewExecute(view,0))
rows=[]
while True:
    record=w.UINT()
    result=msi.MsiViewFetch(view,c.byref(record))
    if result==259: break
    check(result)
    dialog,control,text=(string(record,i) for i in (1,2,3))
    if dialog in ('WelcomeEulaDlg','ExitDialog','ProgressDlg'):
        rows.append(dict(dialog=dialog,control=control,text=text[:180]))
    msi.MsiCloseHandle(record)
msi.MsiCloseHandle(view);msi.MsiCloseHandle(db)
print(json.dumps(rows,ensure_ascii=True,indent=2))
