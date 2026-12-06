"""Package original build-10 native binaries with the updated customer Dart UI.

No executable custom actions, security exceptions, signing claims or live deploy.
"""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import shutil
import uuid
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
source = root / 'artifacts/customer-package-comparison/old10'
out = root / 'artifacts/customer-compat-msi'
out.mkdir(parents=True, exist_ok=True)
records = json.loads((source.parent / 'comparison.json').read_text())['old10']['files']
for name, record in records.items():
    if hashlib.sha256((source / name).read_bytes()).hexdigest() != record['sha256']:
        raise SystemExit('Original client changed: ' + name)

# Keep the native executable, Flutter engine, bridge and DLLs unchanged.
payload = out / 'payload15'
shutil.copytree(source, payload, dirs_exist_ok=True)
ui = root / 'flutter/build/windows/x64/runner/Release/data/app.so'
shutil.copy2(ui, payload / 'data/app.so')
shutil.copy2(root / 'LICENCE', payload / 'LICENCE.txt')
records['LICENCE.txt'] = {}
source = payload
subprocess.run([os.sys.executable, str(root / 'scripts/installer-branding.py')], check=True)

ns = 'http://schemas.microsoft.com/wix/2006/wi'
ET.register_namespace('', ns)
def add(parent, tag, **attributes):
    return ET.SubElement(parent, '{'+ns+'}'+tag, attributes)
def ident(label):
    return 'i'+hashlib.sha256(label.encode()).hexdigest()[:24]

doc = ET.Element('{'+ns+'}Wix')
product_code = '{569C5D73-3B48-4E19-83EB-7240D552C015}'
product = add(doc, 'Product', Id=product_code, Name='EgeBEST Remote',
    Language='1055', Version='1.5.15', Manufacturer='EgeBEST', UpgradeCode='{16674267-D2BD-4709-8D63-9C1E1CDBBAA1}')
add(product, 'Package', InstallerVersion='500', Compressed='yes', InstallScope='perMachine', Platform='x64', SummaryCodepage='1254', Comments='EgeBEST Remote tam müşteri kurulumu')
add(product, 'MajorUpgrade', DowngradeErrorMessage='Daha yeni bir EgeBEST kurulu.', Schedule='afterInstallInitialize')
add(product, 'MediaTemplate', EmbedCab='yes', CompressionLevel='high')
add(product, 'Property', Id='ARPNOREPAIR', Value='1')
add(product, 'Icon', Id='EgebestIcon', SourceFile=str(root/'flutter/windows/runner/resources/egebest_icon.ico'))
add(product, 'Property', Id='ARPPRODUCTICON', Value='EgebestIcon')
add(product, 'Property', Id='WIXUI_EXITDIALOGOPTIONALTEXT', Value='Desteği açmak için masaüstündeki EgeBEST Destek kısayolunu kullanın.')
add(product, 'Condition', Message='64 bit Windows gereklidir.').text = 'Installed OR VersionNT64'
target = add(product, 'Directory', Id='TARGETDIR', Name='SourceDir')
pf = add(target, 'Directory', Id='ProgramFiles64Folder')
install = add(pf, 'Directory', Id='INSTALLDIR', Name='EgebestRemoteTest')
feature = add(product, 'Feature', Id='Complete', Title='EgeBEST Destek', Level='1')
def component(directory, label):
    cid = ident('component/'+label)
    c = add(directory, 'Component', Id=cid, Guid=str(uuid.uuid5(uuid.NAMESPACE_URL, 'egebest/compat-msi/'+label)), Win64='yes')
    add(feature, 'ComponentRef', Id=cid)
    return c
directories = {}
def directory_tree(parent, prefix, relative):
    if not relative or relative == '.': return parent
    current = parent
    part_path = ''
    for part in relative.split('/'):
        part_path += '/'+part
        key = prefix+part_path
        if key not in directories:
            directories[key] = add(current, 'Directory', Id=ident(key), Name=part)
        current = directories[key]
    return current

for name in sorted(records):
    directory = directory_tree(install, 'payload', str(Path(name).parent).replace('\\','/'))
    c = component(directory, 'payload/'+name)
    fid = 'ClientExe' if name == 'EgebestRemoteTest.exe' else ident('file/'+name)
    add(c, 'File', Id=fid, Name=Path(name).name, Source=str(source/name), KeyPath='yes')
    if fid == 'ClientExe':
        add(c, 'ServiceInstall', Id='CustomerService', Name='EgebestRemoteTest', DisplayName='EgeBEST Destek',
            Description='EgeBEST uzaktan destek ve güncelleme hizmeti', Type='ownProcess', Start='auto', ErrorControl='normal', Arguments='--service', Vital='yes', Account='LocalSystem')
        add(c, 'ServiceControl', Id='CustomerServiceControl', Name='EgebestRemoteTest', Start='install', Stop='both', Remove='both', Wait='yes')

# Remove stale payload files before writing the unmodified original bundle. These
# are fixed application directories, not a recursive user-controlled custom action.
relative_dirs = {str(Path(name).parent).replace('\\','/') for name in records} | {'.'}
for app, parent, prefix in [('EgebestRemoteTest', install, 'payload'),('EgebestRemote', add(pf,'Directory',Id='OLDINSTALL',Name='EgebestRemote'),'oldpayload')]:
    for relative in sorted(relative_dirs):
        directory = directory_tree(parent,prefix,relative)
        c = component(directory,'cleanup/'+app+'/'+relative)
        add(c, 'RemoveFile', Id=ident('remove/'+app+'/'+relative), Name='*', On='install')
        add(c, 'RemoveFolder', Id=ident('folder/'+app+'/'+relative), On='both')
        add(c, 'RegistryValue', Root='HKLM', Key='Software/EgeBEST/Compat13'.replace('/','\\'), Name=ident(app+'/'+relative), Type='integer', Value='1', KeyPath='yes')
        if relative == '.':
            add(c, 'RemoveRegistryKey', Root='HKLM', Key='Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\'+app, Action='removeOnInstall')
            if app == 'EgebestRemote':
                add(c, 'ServiceControl', Id='OldCustomerServiceControl', Name=app, Stop='both', Remove='both', Wait='yes')

# Reset only current-user customer configuration. Do not touch technician state.
roaming = add(target, 'Directory', Id='AppDataFolder')
for app in ['EgebestRemote', 'EgebestRemoteTest']:
    d = add(roaming, 'Directory', Id=ident('settings/'+app), Name=app)
    for relative in ['.', 'config']:
        child = directory_tree(d, 'settings/'+app, relative)
        c = component(child,'settings/'+app+'/'+relative)
        add(c,'RemoveFile',Id=ident('reset/'+app+'/'+relative),Name='*',On='install')
        add(c,'RemoveFolder',Id=ident('resetfolder/'+app+'/'+relative),On='both')
        add(c,'RegistryValue',Root='HKCU',Key='Software\\EgeBEST\\Compat13',Name=ident(app+relative),Type='integer',Value='1',KeyPath='yes')

# The SYSTEM server uses a separate configuration. hbb_common::config::patch
# redirects systemprofile to LocalService; clearing only AppDataFolder leaves
# stop-service=Y in the server and synchronizes it back into the user's file.
windows = add(target, 'Directory', Id='WindowsFolder')
for profile in ['ServiceProfiles/LocalService', 'System32/config/systemprofile']:
    for app in ['EgebestRemote', 'EgebestRemoteTest']:
        relative = profile+'/AppData/Roaming/'+app+'/config'
        d = directory_tree(windows, 'service-profile', relative)
        c = component(d, 'reset-service-options/'+profile+'/'+app)
        add(c,'RemoveFile',Id=ident('reset-service-options/'+profile+'/'+app),Name=app+'2.toml',On='install')
        add(c,'RegistryValue',Root='HKLM',Key='Software\\EgeBEST\\Compat14',Name=ident(profile+'/'+app),Type='integer',Value='1',KeyPath='yes')

metadata = component(install, 'installation-metadata')
state = 'Software\\EgebestRemoteTest\\InstallState\\EgebestRemoteTest'
for name, value, kind in [('InstallLocation','[INSTALLDIR]','string'),('WindowsInstaller','1','integer'),('MsiProductCode',product_code,'string'),('UninstallString','MsiExec.exe /X'+product_code,'string')]:
    add(metadata,'RegistryValue',Root='HKLM',Key=state,Name=name,Type=kind,Value=value,KeyPath='yes' if name=='InstallLocation' else 'no')
desktop = add(target,'Directory',Id='DesktopFolder')
shortcut = component(desktop,'desktop-shortcut')
add(shortcut,'Shortcut',Id='SupportShortcut',Name='EgeBEST Destek',Target='[INSTALLDIR]EgebestRemoteTest.exe',WorkingDirectory='INSTALLDIR')
add(shortcut,'RegistryValue',Root='HKCU',Key='Software\\EgeBEST\\Compat13',Name='Desktop',Type='integer',Value='1',KeyPath='yes')
add(product,'UIRef',Id='WixUI_Minimal')
license_file = out/'brand/terms-tr.rtf'
add(product,'WixVariable',Id='WixUILicenseRtf',Value=str(license_file))
add(product,'WixVariable',Id='WixUIDialogBmp',Value=str(out/'brand/dialog.bmp'))
add(product,'WixVariable',Id='WixUIBannerBmp',Value=str(out/'brand/banner.bmp'))
wxs=out/'customer.wxs'
ET.indent(doc)
ET.ElementTree(doc).write(wxs,encoding='utf-8',xml_declaration=True)
wix=Path(os.environ['LOCALAPPDATA'])/'EgebestBuild/wix3141'
subprocess.run([str(wix/'candle.exe'),'-nologo','-arch','x64','-out',str(out/'customer.wixobj'),str(wxs)],check=True)
msi=out/'EgeBEST-Destek-Kurulum.msi'
subprocess.run([str(wix/'light.exe'),'-nologo','-ext',str(wix/'WixUIExtension.dll'),'-cultures:tr-tr','-out',str(msi),str(out/'customer.wixobj')],check=True)
print(msi)
