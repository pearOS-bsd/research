#!/usr/bin/env python3
"""Decode the Plugin records of a Launch Services store (csstore.py): strings (immediate and units), arrays.  usage: lsplugins.py [N] with lsmac.csstore in the current directory."""
import sys, struct; sys.path.insert(0,'/home/alxb421/pearOS/research/tools/launchservices')
import csstore
st=csstore.Store(open('lsmac.csstore','rb').read())
U={}
for t in ['<string>','<array>','ExtensionPoint','Bundle','PropertyList','Plugin','<dictionary>']:
    U[t]={uid:p for uid,h,p in st.units(t)}
AL='\0 abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
def s(i):
    if i==0: return None
    if i&1:
        v=i>>2; out=''
        while v: out=AL[v&63]+out; v>>=6
        return out
    p=U['<string>'].get(i); return p.decode('utf8','replace') if p is not None else None
def what(i):
    for t,d in U.items():
        if i in d: return t
    return '?'
def arr(i):
    p=U['<array>'].get(i)
    if p is None: return None
    h=struct.unpack_from('<I',p,0)[0]; n=h&0xffffff
    return list(struct.unpack_from('<%dH'%n,p,4)) if h>>24==0x20 else list(struct.unpack_from('<%dI'%n,p,4))
if __name__=='__main__':
    for uid,p in list(U['Plugin'].items())[:int(sys.argv[1]) if len(sys.argv)>1 else 3]:
        w=struct.unpack_from('<53I',p)
        print('plugin %#x'%uid, s(w[38]), 'EP?', s(w[40]))
        for k,o in enumerate(range(148,212,4)):
            v=w[o//4]
            if v: print('   %d: %#x %s %s'%(o,v,what(v), s(v) or arr(v) or ''))
