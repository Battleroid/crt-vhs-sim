"""python models/sheet.py: writes models/sheet.png, every model in two scenes."""
import os, subprocess
from PIL import Image
from lib import *
import tv, vcr, bench
def place(d,x,y,z,rz=0,keep=None,pre=''):
    out=[]
    for p in d.parts:
        root=p['name']
        while keep and next(q for q in d.parts if q['name']==root)['follow']: root=next(q for q in d.parts if q['name']==root)['follow']
        if keep and root not in keep: continue
        out.append(f"{pre}{p['name']} = {p['expr']} | smooth(35) | rot(0,0,{rz}) | move({x},{y},{z}) | {MATS[p['mat']]}")
    return out
def render(L,cam,out,size):
    t=os.path.join(HERE,'sheet.tmp.pipe'); open(t,'w').write('\n'.join(L)+'\n'+cam+'\n')
    r=subprocess.run(['bob','eval','-q','--render',out,'--size',size,'--spp','24',t],capture_output=True,text=True); os.remove(t); print(r.stdout[-600:],r.stderr[-600:])
def man(x,y):
    return [f'man = revolve(spline([(0,0),(.10,.0),(.11,.40),(.15,.85),(.14,1.05),(.20,1.38),(.09,1.47),(.06,1.52),(.095,1.62),(.07,1.73),(0,1.75)],5),segs=24) | scale(1,.65,1) | smooth(50) | move({x},{y},0) | mat(color="#7f8fa6",roughness=.9)']
L=[]; H=0
rows=[(tv.set20('tv_consumer','charcoal','charcoal2',1.0,'HEMATRON'),-1.30,.272),(tv.set20('tv_grille','silver','silver2',4.0,'HEMATRON FLAT',True),-.68,.272),(tv.wood60s(),-.04,.319),(tv.broadcast(),.70,.2085),(tv.terminal(),1.13,.205),(tv.portable(),1.50,.150)]
for i,(d,x,z) in enumerate(rows): L+=place(d,x,0,z,-8 if x<0 else 8,pre=f't{i}_')
L+=man(-1.85,.1)
L+=place(vcr.vcr(),-.75,-.75,0,-8,pre='v_'); 
o=vcr.vcr(); o.parts=[p for p in o.parts if p['name'] not in('top_cover','top_cover_screws','cassette_holder','psu_can','back_plate_lip')]; L+=place(o,-.20,-.75,0,-8,pre='o_')
L+=place(vcr.cassette(),.22,-.80,0,-12,pre='c_')
c=vcr.cassette(); c.parts=[p for p in c.parts if not (p['name'].startswith(('shell_upper','window','label','reel_springs')))]; L+=place(c,.50,-.80,0,168,pre='d_')
b=tv.set20('tv_consumer','charcoal','charcoal2',1.0,'HEMATRON'); b.parts=[p for p in b.parts if not p['name'].startswith('rear_shell')]; L+=place(b,1.05,-.85,.272,150,pre='b_')
a=os.path.join(HERE,'previews','sheet_a.png'); render(L,'camera((-.10,-4.4,2.6),(-.10,-.15,.50),fov=31)',a,'1800x1000')
B_=bench.bench(); L=place(B_,0,0,0,0,['table'])
pl=dict(rabbit_ears_base=(-.70,.20),rabbit_ear_l=(-.70,.20),rabbit_ear_r=(-.70,.20),yagi=(-.42,.05),speaker_unshielded=(-.14,.22),microwave=(.22,.19),microwave_door=(.22,.19),lamp_desk=(.62,.20),lamp_desk_arm=(.62,.20),lamp_desk_head=(.62,.20),degauss_wand=(-.68,-.13),magnet_ring=(-.50,-.28),magnet_bar=(-.40,-.32),drill=(-.27,-.15),drill_chuck=(-.27,-.15),phone_gsm=(-.13,-.24),dimmer=(0,-.24),dimmer_knob=(0,-.24),cb_radio=(.17,-.22),screwdriver=(.40,-.22),cleaning_swab=(.46,-.25),rca_plug_yellow=(.52,-.29),rca_plug_white=(.55,-.29),rca_plug_red=(.58,-.29),svideo_plug=(.62,-.29),f_plug=(.66,-.29))
for n,(x,y) in pl.items(): L+=place(B_,x,y,.0013 if 'plug' not in n else .0082,0,[n],pre='')
L+=[l for l in man(-1.15,.15)]; L[-1]=L[-1].replace('move(-1.15,0.15,0)','move(-1.15,.15,-.88)')
b2=os.path.join(HERE,'previews','sheet_b.png'); render(L,'camera((.0,-1.65,1.15),(-.05,-.0,.06),fov=50)',b2,'1800x1000')
im=Image.new('RGB',(1800,2000)); im.paste(Image.open(a),(0,0)); im.paste(Image.open(b2),(0,1000)); im.save(os.path.join(HERE,'sheet.png'))
