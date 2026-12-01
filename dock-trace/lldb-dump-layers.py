import lldb, sys, re
res = lldb.SBCommandReturnObject(); ci = lldb.debugger.GetCommandInterpreter()
def po(e):
    ci.HandleCommand('expression -l objc -O -- ' + e, res); return (res.GetOutput() or res.GetError() or '').strip()
def num(e):
    ci.HandleCommand('expression -l objc -- (long)(' + e + ')', res)
    t = res.GetOutput() or ''
    try: return int(t.split('=')[-1].strip(), 0)
    except Exception: return 0
KEYS = '@"frame",@"cornerRadius",@"cornerCurve",@"opacity",@"shadowOpacity",@"shadowRadius",@"shadowOffset",@"shadowColor",@"hidden",@"backgroundColor",@"borderWidth",@"masksToBounds",@"filters",@"compositingFilter",@"backgroundFilters",@"contentsScale"'
out = open('/tmp/dock-layers.txt', 'w')
def walk(a, d):
    cls = po('(id)[(id)%d class]' % a).split('\n')[-1]
    props = po('(id)[(id)%d dictionaryWithValuesForKeys:@[%s]]' % (a, KEYS))
    props = re.sub(r'\s+', ' ', props)
    out.write('  ' * d + '%x %s %s\n' % (a, cls, props)); out.flush()
    n = num('[(NSArray*)[(CALayer*)%d sublayers] count]' % a)
    for i in range(n): walk(num('(long)[(NSArray*)[(CALayer*)%d sublayers] objectAtIndex:%d]' % (a, i)), d + 1)
for ctxaddr in sys.argv[1:]:
    root = num('[(CAContext*)%s layer]' % ctxaddr)
    out.write('== context %s root %x\n' % (ctxaddr, root)); walk(root, 0)
out.close()
