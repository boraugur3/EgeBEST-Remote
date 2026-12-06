"""Build the role-specific production MSI. No executable custom actions or secrets."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import shutil
import uuid
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
import argparse
parser=argparse.ArgumentParser()
parser.add_argument('--role',choices=['customer','operator'],required=True)
parser.add_argument('--version',default='1.5.16')
parser.add_argument('--output-name')
args=parser.parse_args()
role=args.role
app='EgebestRemote' if role=='customer' else 'EgebestTechnician'
label='EgeBEST Destek' if role=='customer' else 'EgeBEST Teknisyen'
source=root/'artifacts'/('customer-bundle' if role=='customer' else 'operator-bundle')
if not (source/(app+'.exe')).is_file(): raise SystemExit('Production bundle is missing')
out=root/'artifacts'/(args.output_name or ('production-msi-'+role))
if out.resolve().parent!=(root/'artifacts').resolve(): raise SystemExit('Output must stay in artifacts')
out.mkdir(parents=True,exist_ok=True)
records={f.relative_to(source).as_posix():{} for f in source.rglob('*') if f.is_file()}
subprocess.run([os.sys.executable,str(root/'scripts/installer-branding.py')],check=True)
shutil.copytree(root/'artifacts/customer-compat-msi/brand',out/'brand',dirs_exist_ok=True)

ns = 'http://schemas.microsoft.com/wix/2006/wi'
ET.register_namespace('', ns)
def add(parent, tag, **attributes):
    return ET.SubElement(parent, '{'+ns+'}'+tag, attributes)
def ident(label):
    return 'i'+hashlib.sha256(label.encode()).hexdigest()[:24]

doc = ET.Element('{'+ns+'}Wix')
product_code='{'+str(uuid.uuid5(uuid.NAMESPACE_URL,'egebest/production/'+role+'/'+args.version)).upper()+'}'
product = add(doc, 'Product', Id=product_code, Name=label,
    Language='1055', Version=args.version, Manufacturer='EgeBEST', UpgradeCode='{'+('5A93FAEC-3B6F-5E11-9E90-5DE13B909AA7' if role=='customer' else '5C092704-D910-5AAC-AF71-2ED7D2DD9D3F')+'}')
add(product, 'Package', InstallerVersion='500', Compressed='yes', InstallScope='perMachine', Platform='x64', SummaryCodepage='1254', Comments='EgeBEST Remote tam müşteri kurulumu')
add(product, 'MajorUpgrade', DowngradeErrorMessage='Daha yeni bir EgeBEST kurulu.', Schedule='afterInstallInitialize')
add(product, 'MediaTemplate', EmbedCab='yes', CompressionLevel='high')
add(product, 'Property', Id='ARPNOREPAIR', Value='1')
add(product, 'Icon', Id='EgebestIcon', SourceFile=str(root/'flutter/windows/runner/resources/egebest_icon.ico'))
add(product, 'Property', Id='ARPPRODUCTICON', Value='EgebestIcon')
add(product, 'Property', Id='WIXUI_EXITDIALOGOPTIONALTEXT', Value='Uygulamayı açmak için masaüstündeki EgeBEST kısayolunu kullanın.')
add(product, 'Condition', Message='64 bit Windows gereklidir.').text = 'Installed OR VersionNT64'
target = add(product, 'Directory', Id='TARGETDIR', Name='SourceDir')
pf = add(target, 'Directory', Id='ProgramFiles64Folder')
install = add(pf, 'Directory', Id='INSTALLDIR', Name=app)
feature = add(product, 'Feature', Id='Complete', Title=label, Level='1')
def component(directory, label):
    cid = ident('component/'+label)
    c = add(directory, 'Component', Id=cid, Guid=str(uuid.uuid5(uuid.NAMESPACE_URL, 'egebest/production/'+role+'/'+label)), Win64='yes')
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
    fid = 'ClientExe' if name == app+'.exe' else ident('file/'+name)
    add(c, 'File', Id=fid, Name=Path(name).name, Source=str(source/name), KeyPath='yes')
    if fid == 'ClientExe':
        add(c, 'ServiceInstall', Id='CustomerService', Name=app, DisplayName=label,
            Description='EgeBEST uzaktan destek ve güncelleme hizmeti', Type='ownProcess', Start='auto', ErrorControl='normal', Arguments='--service', Vital='yes', Account='LocalSystem')
        add(c, 'ServiceControl', Id='CustomerServiceControl', Name=app, Start='install', Stop='both', Remove='both', Wait='yes')

# Windows Installer owns the production files. MajorUpgrade removes superseded
# components transactionally; normal updates preserve device identity/settings.
if role=='customer':
    upgrade=add(product,'Upgrade',Id='{16674267-D2BD-4709-8D63-9C1E1CDBBAA1}')
    add(upgrade,'UpgradeVersion',Minimum='0.0.0',IncludeMinimum='yes',Maximum='99.0.0',IncludeMaximum='yes',Property='OLD_CUSTOMER_MSI',OnlyDetect='no')
    old=component(install,'old-test-service')
    add(old,'ServiceControl',Id='OldTestService',Name='EgebestRemoteTest',Stop='install',Remove='install',Wait='yes')
    add(old,'RegistryValue',Root='HKLM',Key='Software\\EgeBEST\\Production',Name='CustomerMigrated',Type='integer',Value='1',KeyPath='yes')

if role=='operator':
    olddir=add(pf,'Directory',Id='OldOperatorTest',Name='EgebestTechnicianTest')
    old=component(olddir,'old-operator-test-service')
    add(old,'ServiceControl',Id='OldOperatorTestService',Name='EgebestTechnicianTest',Stop='install',Remove='install',Wait='yes')
    add(old,'RegistryValue',Root='HKLM',Key='Software\\EgeBEST\\Production',Name='OperatorMigrated',Type='integer',Value='1',KeyPath='yes')
    for relative in sorted({str(Path(name).parent).replace('\\','/') for name in records}|{'.'}):
        d=directory_tree(olddir,'old-operator-test',relative)
        c=component(d,'old-operator-files/'+relative)
        add(c,'RemoveFile',Id=ident('old-operator-remove/'+relative),Name='*',On='install')
        add(c,'RemoveFolder',Id=ident('old-operator-folder/'+relative),On='install')
        add(c,'RegistryValue',Root='HKLM',Key='Software\\EgeBEST\\Production',Name=ident(relative),Type='integer',Value='1',KeyPath='yes')

metadata = component(install, 'installation-metadata')
state = 'Software\\'+app+'\\InstallState\\'+app
for name, value, kind in [('InstallLocation','[INSTALLDIR]','string'),('WindowsInstaller','1','integer'),('MsiProductCode',product_code,'string'),('UninstallString','MsiExec.exe /X'+product_code,'string')]:
    add(metadata,'RegistryValue',Root='HKLM',Key=state,Name=name,Type=kind,Value=value,KeyPath='yes' if name=='InstallLocation' else 'no')
desktop = add(target,'Directory',Id='DesktopFolder')
shortcut = component(desktop,'desktop-shortcut')
add(shortcut,'Shortcut',Id='SupportShortcut',Name=label,Target='[INSTALLDIR]'+app+'.exe',WorkingDirectory='INSTALLDIR')
add(shortcut,'RegistryValue',Root='HKCU',Key='Software\\EgeBEST\\Production\\'+role,Name='Desktop',Type='integer',Value='1',KeyPath='yes')
add(product,'UIRef',Id='WixUI_Minimal')
license_file = out/'brand/terms-tr.rtf'
add(product,'WixVariable',Id='WixUILicenseRtf',Value=str(license_file))
add(product,'WixVariable',Id='WixUIDialogBmp',Value=str(out/'brand/dialog.bmp'))
add(product,'WixVariable',Id='WixUIBannerBmp',Value=str(out/'brand/banner.bmp'))
wxs=out/'customer.wxs'
ET.indent(doc)
ET.ElementTree(doc).write(wxs,encoding='utf-8',xml_declaration=True)
wix=Path(os.environ.get('EGEBEST_BUILD_TOOLS', str(Path(os.environ['LOCALAPPDATA'])/'EgebestBuild')))/'wix3141'
subprocess.run([str(wix/'candle.exe'),'-nologo','-arch','x64','-out',str(out/'customer.wixobj'),str(wxs)],check=True)
msi=out/('EgeBEST-Destek-Kurulum.msi' if role=='customer' else 'EgeBEST-Teknisyen-Kurulum.msi')
subprocess.run([str(wix/'light.exe'),'-nologo','-ext',str(wix/'WixUIExtension.dll'),'-cultures:tr-tr','-out',str(msi),str(out/'customer.wixobj')],check=True)
print(msi)
