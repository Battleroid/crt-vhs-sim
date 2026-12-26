"""python models/build.py [names...]: writes web/assets/*.glb, parts.json and previews."""
import sys, json, os
from lib import *
import tv
R={'tv_consumer':(lambda:tv.set20('tv_consumer','charcoal','charcoal2',1.0,'HEMATRON'),[((-.55,-1.0,.35),(0,.15,-.03),36,()),((.7,1.0,.5),(0,.22,-.05),36,('rear_shell',)),]),
 'tv_grille':(lambda:tv.set20('tv_grille','silver','silver2',4.0,'HEMATRON FLAT',True),[((-.55,-1.0,.35),(0,.15,-.03),36,())]),
 'tv_broadcast':(tv.broadcast,[((-.5,-.8,.3),(0,.15,-.03),34,())]),'tv_wood60s':(tv.wood60s,[((-.5,-1.1,.35),(.08,.15,-.06),38,())]),
 'tv_portable':(tv.portable,[((-.4,-.7,.3),(0,.1,.06),38,())]),'terminal_green':(tv.terminal,[((-.5,-.8,.3),(0,.12,-.04),34,())])}
try:
    import vcr; R.update(vcr.R)
    import bench; R.update(bench.R)
except ImportError as e: print(e)
if __name__=='__main__':
    pj=os.path.join(ASSETS,'parts.json'); J=json.load(open(pj)) if os.path.exists(pj) else {}
    for n in sys.argv[1:] or R:
        f,c=R[n]; J[n+'.glb']=f().build(c)
    json.dump(J,open(pj,'w'),indent=1)
