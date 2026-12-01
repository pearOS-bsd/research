import lldb, re
res = lldb.SBCommandReturnObject(); ci = lldb.debugger.GetCommandInterpreter()
def po(e):
    ci.HandleCommand('expression -l objc -O -- ' + e, res); return (res.GetOutput() or res.GetError() or '').strip()
out = open('/tmp/dock-filter.txt', 'w')
L = 0x6000003ad060
f = '[(NSArray*)[(CALayer*)%d filters] objectAtIndex:0]' % L
out.write('filter: ' + po('(id)' + f) + '\n')
keys = po('(id)[(id)%s inputKeys]' % f); out.write('inputKeys: ' + re.sub(r'\s+', ' ', keys) + '\n')
for k in re.findall(r'"?([A-Za-z0-9_]+)"?,?', keys):
    if k in ('<__NSArrayI', 'nil'): continue
    v = po('(id)[(id)%s valueForKey:@"%s"]' % (f, k)); out.write('%s = %s\n' % (k, re.sub(r'\s+', ' ', v)))
# vibrantColorMatrix filter and the element layers' properties through KVC
for lid in (0x6000003ad280,):
    f2 = '[(NSArray*)[(CALayer*)%d filters] objectAtIndex:0]' % lid
    out.write('vibrant: ' + re.sub(r'\s+', ' ', po('(id)' + f2)) + '\n')
    keys2 = po('(id)[(id)%s inputKeys]' % f2)
    for k in re.findall(r'"?([A-Za-z0-9_]+)"?,?', keys2):
        if k in ('<__NSArrayI', 'nil'): continue
        out.write('  %s = %s\n' % (k, re.sub(r'\s+', ' ', po('(id)[(id)%s valueForKey:@"%s"]' % (f2, k)))))
out.close()
