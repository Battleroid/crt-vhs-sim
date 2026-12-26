"""Shared helpers: devices are lists of named parts, written as Bob scripts, evaluated, and exported."""
import json, math, os, struct, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ASSETS = os.path.join(ROOT, 'web', 'assets')

def P(base, c, r=None, m=None, extra=''):
    s = f'mat("{base}",color="{c}"'
    if r is not None: s += f',roughness={r}'
    if m is not None: s += f',metallic={m}'
    return s + extra + ')'
MATS = {
 'charcoal': P('charcoal_plastic', '#2b2c2f', .55, 0), 'charcoal2': P('charcoal_dark', '#1b1c1e', .6, 0),
 'black': P('black_plastic', '#121214', .45, 0), 'rubber': P('black_rubber', '#17171a', .85, 0),
 'silver': P('silver_paint', '#a4a8ad', .4, .3), 'silver2': P('silver_dark', '#74787e', .45, .3),
 'gray': P('gray_paint', '#6d7276', .5, .2), 'beige': P('beige_abs', '#cfc4a8', .6, 0), 'beige2': P('beige_dark', '#8d8369', .6, 0),
 'white': P('white_abs', '#e8e6df', .45, 0), 'orange': P('orange_abs', '#e8641b', .4, 0),
 'walnut': 'mat("walnut")', 'wood': 'mat("wood")', 'brass': 'mat("brass")', 'gold': 'mat("gold")',
 'steel': P('steel', '#b9bcc0', .35, 1), 'zinc': P('zinc_can', '#a9adb0', .45, 1), 'chrome': 'mat("chrome")',
 'alu': P('aluminum', '#c9ccd0', .3, 1), 'copper': P('copper_wire', '#b8622d', .35, 1), 'ferrite': P('ferrite', '#3a3b3e', .75, .1),
 'glass': 'mat("glass")', 'dag': P('aquadag', '#1d1e20', .9, 0), 'glass_dark': P('display_glass', '#0c1210', .08, 0),
 'pcb': P('pcb_brown', '#8a6236', .6, 0), 'pcbg': P('pcb_green', '#1e5a38', .5, 0), 'red': P('red_plastic', '#c4231f', .4, 0),
 'yellow': P('yellow_plastic', '#f0c21c', .4, 0), 'pwhite': P('white_plastic', '#f0f0ec', .4, 0), 'blue': P('blue_film', '#24489a', .4, 0),
 'green': P('green_plastic', '#2f8f4e', .4, 0), 'tan': P('resistor_tan', '#c9a878', .6, 0), 'ceramic': P('ceramic_white', '#ddd8c8', .5, 0),
 'former': P('former_nylon', '#cfc9b6', .55, 0), 'belt': P('belt_rubber', '#0e0e0f', .8, 0), 'tape': P('tape_oxide', '#2a1a14', .25, 0),
 'label': P('label_paper', '#f2efe4', .9, 0), 'cloth': P('grille_cloth', '#4a4234', .95, 0), 'led': P('led_red', '#ff2a1a', .3, 0),
 'clear': P('window_clear', '#30343a', .1, 0), 'heater': P('heater_glow', '#ff7a2a', .5, 0),
}
f5 = lambda v: round(float(v), 5)
def g(p): return [f5(p[0]), f5(p[2]), f5(-p[1])]          # Bob Z-up to glTF Y-up
def rr(cx, cz, w, h, r, y, n=4, sag=None):
    """A rounded rectangle loop facing -Y. sag(x,z) adds depth."""
    r = min(r, w/2-1e-5, h/2-1e-5); p = []
    for sx, sz, a0 in ((1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)):
        for i in range(n+1):
            a = math.radians(a0+90*i/n)
            x = cx+sx*(w/2-r)+r*math.cos(a); z = cz+sz*(h/2-r)+r*math.sin(a)
            p.append((f5(x), f5(y+(sag(x,z) if sag else 0)), f5(z)))
    return p
def ring(s): return f'loft({s}, closed=true)'
def skin(s): return f'loft({s})'
def B(x0,x1,y0,y1,z0,z1, bev=0, seg=1):
    s = f'box({f5(x1-x0)},{f5(y1-y0)},{f5(z1-z0)})'
    if bev: s += f' | bevel(all,{bev},segs={seg})'
    return s + f' | move({f5((x0+x1)/2)},{f5((y0+y1)/2)},{f5((z0+z1)/2)})'
def Bc(c, s, bev=0, seg=1): return B(c[0]-s[0]/2,c[0]+s[0]/2,c[1]-s[1]/2,c[1]+s[1]/2,c[2]-s[2]/2,c[2]+s[2]/2,bev,seg)
def C(ax, c, r, h, seg=20): return f'cyl({f5(r)},{f5(h)},axis={ax},segs={seg}) | move({f5(c[0])},{f5(c[1])},{f5(c[2])})'
def Pi(ax, c, ro, ri, h, seg=24): return f'pipe({f5(ro)},{f5(ri)},{f5(h)},axis={ax},segs={seg}) | move({f5(c[0])},{f5(c[1])},{f5(c[2])})'
def add(a, *bs): return a + ''.join(f' | add({b})' for b in bs)
def cut(a, *bs): return a + ''.join(f' | cut({b})' for b in bs)
def join(*bs): return bs[0] if len(bs)==1 else f'join({bs[0]}, [{", ".join(bs[1:])}])'
def circ(r, n=6): return [(f5(r*math.cos(2*math.pi*i/n)), f5(r*math.sin(2*math.pi*i/n))) for i in range(n)]
def loop(path, r, n=6): return f'sweep({circ(r,n)}, {[tuple(map(f5,p)) for p in path]}, closed=true)'
def wire(pts, r, n=6, sp=6): return f'tube(spline({[tuple(map(f5,p)) for p in pts]},{sp}), r={r}, segs={n})'
def belt(ax, c1, r1, c2, r2, w=.002, t=.0012):
    """A flat open belt round two pulleys in the XY plane."""
    (x1,y1,z),(x2,y2,_) = c1,c2; a = math.atan2(y2-y1,x2-x1); d = math.hypot(x2-x1,y2-y1); b = math.acos((r1-r2)/d)
    o=[]
    for (x,y,r,s,e) in ((x1,y1,r1,a+b,a+2*math.pi-b),(x2,y2,r2,a-b,a+b)):
        o += [(x+r*math.cos(s+(e-s)*i/10), y+r*math.sin(s+(e-s)*i/10)) for i in range(11)]
    return f'sweep([({-t/2},{-w/2}),({t/2},{-w/2}),({t/2},{w/2}),({-t/2},{w/2})], {[(f5(x),f5(y),f5(z)) for x,y in o]}, closed=true)'
def txt(s, size, at, depth=.0008): return f'text3d("{s}",size={size},depth={depth}) | rot(90,0,0) | move({f5(at[0])},{f5(at[1])},{f5(at[2])})'

class Dev:
    def __init__(s, name): s.name = name; s.parts = []; s.extra = {}
    def part(s, name, expr, mat, label=None, kind='electronics', group='cabinet', explode=(0,0,0), pivot=None, axis=(0,0,1), follow=None):
        if follow and follow != name:
            q = next(p for p in s.parts if p['name']==follow)
            explode, kind, group = q['explode'], q['kind'], q['group']
            pivot = pivot or q['pivot'] or follow
            axis = q['axis']
        s.parts.append(dict(name=name, expr=expr, mat=mat, label=label or name.replace('_',' ').capitalize(), kind=kind, group=group,
                            explode=explode, pivot=pivot, axis=axis, follow=follow))
    def lines(s, prefix='', post=''):
        return [f"{prefix}{p['name']} = {p['expr']} | smooth(35){post} | {MATS[p['mat']]}" for p in s.parts]
    def build(s, cam=None, png=True, hide=(), size='1100x800'):
        pipe = os.path.join(HERE, s.name+'.pipe'); glb = os.path.join(ASSETS, s.name+'.glb')
        open(pipe,'w').write(f'# Generated by models/build.py: {s.name}\n' + '\n'.join(s.lines())+'\n')
        r = subprocess.run(['bob','eval','--json','--scene','--out',glb,pipe],capture_output=True,text=True)
        try: j = json.loads(r.stdout)
        except Exception: raise SystemExit(f'{s.name}: {r.stdout[:3000]} {r.stderr[:3000]}')
        if not j.get('ok'): raise SystemExit(f'{s.name}: {j}')
        bb = {n:([ (a+b)/2 for a,b in zip(v['bbox_min'],v['bbox_max'])]) for n,v in j['parts'].items()}
        bad = [n for n,v in j['parts'].items() if not v['watertight']]
        d = open(glb,'rb').read(); n = struct.unpack('<I',d[12:16])[0]; gj = json.loads(d[20:20+n])
        tri = sum(gj['accessors'][p['indices']]['count']//3 for m in gj['meshes'] for p in m['primitives'])
        names = {x['name'] for x in gj['nodes']}; miss = [p['name'] for p in s.parts if p['name'] not in names]
        print(f"{s.name}: parts={len(s.parts)} tris={tri} leaky={bad} missing={miss}"); 
        for w in j.get('warnings',[]): print('  W', w)
        out = {}
        for p in s.parts:
            pv = p['pivot']
            while isinstance(pv,str): pv = next(q for q in s.parts if q['name']==pv)['pivot'] or bb[pv]
            out[p['name']] = dict(label=p['label'], kind=p['kind'], pivot=g(pv or bb[p['name']]), axis=g(p['axis']), explode=g(p['explode']), group=p['group'])
            o={'front_door':80,'cassette_flap':80,'top_cover':-70,'microwave_door':-100,'door':95}.get(p['name'])
            if o: out[p['name']]['open_degrees'] = o
            if p['follow']: out[p['name']]['with'] = p['follow']
        out.update(s.extra)
        for i,c in enumerate(cam or []):
            at,look,fov,hd = c
            t = pipe.replace('.pipe','_v.tmp.pipe')
            L = [l for l in s.lines() if not any(l.startswith(h) for h in hd)]
            open(t,'w').write('\n'.join(L)+f'\ncamera({at},{look},fov={fov})\n')
            r = subprocess.run(['bob','eval','-q','--render',os.path.join(HERE,'previews',f'{s.name}_{i}.png'),'--size',size,'--spp','16',t],capture_output=True,text=True); os.remove(t)
            if r.returncode: print(r.stdout[-800:], r.stderr[-800:])
        s.info = dict(tris=tri, bb=bb)
        return out

def rca(d, name, c, n, color, label, group, explode, kind='plug'):
    """An RCA jack. c is the mating plane center; n is +1 (faces +Y) or -1."""
    x,y,z = c; ax=(0,n,0)
    d.part(name, add(Pi('y',(x,y-n*.004,z),.0042,.0034,.008,18), Pi('y',(x,y-n*.0085,z),.0062,.0034,.0015,18)), 'zinc', label, kind, group, explode, c, ax)
    d.part(name+'_ring', cut(join(Pi('y',(x,y-n*.0055,z),.0062,.0044,.0046,18), C('y',(x,y-n*.0055,z),.0032,.006,14)), C('y',(x,y,z),.0013,.03,8)), color, label+' color ring', follow=name)
def fjack(d, name, c, n, label, group, explode):
    x,y,z = c
    e = cut(add(C('y',(x,y-n*.0045,z),.0047,.009,20), C('y',(x,y-n*.0095,z),.007,.003,6)), C('y',(x,y,z),.0011,.012,8))
    d.part(name, e, 'zinc', label, 'plug', group, explode, c, (0,n,0))
def svideo(d, name, c, n, label, group, explode):
    x,y,z = c
    d.part(name, Pi('y',(x,y-n*.004,z),.0062,.0048,.008,20), 'zinc', label, 'plug', group, explode, c, (0,n,0))
    pins = [C('y',(x+a,y,z+b),.0006,.012,6) for a,b in ((-.0025,.0015),(.0025,.0015),(-.0016,-.002),(.0016,-.002))]
    d.part(name+'_insert', cut(C('y',(x,y-n*.0055,z),.0047,.005,20), *pins), 'black', label+' insert', follow=name)
