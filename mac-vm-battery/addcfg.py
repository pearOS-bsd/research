import plistlib, shutil, sys
p = '/Volumes/OPENCORE/EFI/OC/config.plist'
shutil.copy(p, '/Volumes/OPENCORE/EFI/OC/config.plist.before-battery')
c = plistlib.load(open(p, 'rb'))
acpi = c['ACPI']['Add']
if not any(e.get('Path') == 'SSDT-BATT.aml' for e in acpi):
    acpi.append({'Comment': 'pearOS: battery + AC adapter for SMCBatteryManager', 'Enabled': True, 'Path': 'SSDT-BATT.aml'})
add = c['Kernel']['Add']
def kext(name, exe):
    return {'Arch': 'x86_64', 'BundlePath': name + '.kext', 'Comment': name, 'Enabled': True, 'ExecutablePath': 'Contents/MacOS/' + exe, 'MaxKernel': '', 'MinKernel': '', 'PlistPath': 'Contents/Info.plist'}
names = [e.get('BundlePath') for e in add]
new = [kext(n, n) for n in ('Lilu', 'VirtualSMC', 'SMCBatteryManager') if n + '.kext' not in names]
c['Kernel']['Add'] = new + add if new and new[0]['BundlePath'] == 'Lilu.kext' else add + new
plistlib.dump(c, open(p, 'wb'))
print([e['BundlePath'] for e in c['Kernel']['Add']], [e['Path'] for e in c['ACPI']['Add']])
c = plistlib.load(open(p, 'rb'))
g = '7C436110-AB2A-4BBB-A880-FE41995C9F82'
ba = c['NVRAM']['Add'][g].get('boot-args', '')
for a in ('-vsmccomp', '-v'):
    if a not in ba.split(): ba = (ba + ' ' + a).strip()
c['NVRAM']['Add'][g]['boot-args'] = ba
dl = c['NVRAM'].setdefault('Delete', {}).setdefault(g, [])
if 'boot-args' not in dl: dl.append('boot-args')
plistlib.dump(c, open(p, 'wb'))
print('boot-args:', ba)
