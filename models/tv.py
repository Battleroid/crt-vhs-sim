from lib import *

def tube(d, W, H, yd, R, mask='shadow', gun='inline', k=1.0, trans='glass'):
    """Bulb, gun, yoke, rings, neck board. Returns the funnel half width/height as functions of y."""
    rn=.0145; ye=yd+.125; sag=lambda x,z:(x*x+z*z)/(2*R)
    cs = sag(W/2,H/2); yp = cs+.045*max(k,.75)                       # back of the panel skirt
    yf0,yf1 = yp, yd-.010
    u = lambda y: max(0,min(1,(yf1-y)/(yf1-yf0)))
    hw = lambda y: rn+(W/2+.010-rn)*u(y)**.82
    hh = lambda y: rn+(H/2+.010-rn)*u(y)**.82
    def sec(y,o):
        a,b=hw(y)+o,hh(y)+o; return rr(0,0,2*a,2*b, min(a,b)*(1-.80*u(y)**1.2), y, 6)
    d.part('tube_panel', ring([rr(0,0,W+.004,H+.004,.014,.002,6,sag), rr(0,0,W+.020,H+.020,.022,.005,6,sag), rr(0,0,W+.020,H+.020,.026,yp,6), rr(0,0,W+.002,H+.002,.018,yp,6)]),
           'glass','Faceplate skirt glass','tube','tube',(0,-.10*k,0))
    ys=[yf0+(yf1-yf0)*t for t in (0,.12,.28,.45,.6,.74,.85,.93,.98)]+[yd+.004]
    d.part('tube_funnel', ring([sec(y,0) for y in ys]+[sec(y,-.0022) for y in reversed(ys)]),'glass','Funnel glass','tube','tube',(0,0,0))
    yq=[y for y in ys if y<yd-.045*k]
    d.part('tube_aquadag', ring([sec(y,.0009) for y in yq[1:]]+[sec(y,.0002) for y in reversed(yq[1:])]),'dag','Aquadag coating (ground)','tube','tube',(0,0,0))
    d.part('tube_neck', Pi('y',(0,(yd+.004+ye)/2,0),rn,.0125,ye-yd-.004,28),'glass','Neck glass','tube','tube',(0,.0,0))
    b=[rr(0,0,W+.0215,H+.0215,.027,yp-.022*k,4),rr(0,0,W+.0245,H+.0245,.028,yp-.022*k,4),rr(0,0,W+.0245,H+.0245,.028,yp-.003,4),rr(0,0,W+.0215,H+.0215,.027,yp-.003,4)]
    ear=[Bc((sx*(W/2+.016),yp-.018*k,sz*(H/2+.012)),(.022*k,.003,.022*k)) for sx in(-1,1) for sz in(-1,1)]
    d.part('tube_band', join(ring(b),*ear),'steel','Implosion band and ears','tube','tube',(0,-.05*k,0))
    if mask:
        a=yp-.014*k
        m=[rr(0,0,W-.004,H-.004,.012,a,3),rr(0,0,W-.004,H-.004,.012,a+.012,3),rr(0,0,W-.034,H-.034,.008,a+.012,3),rr(0,0,W-.034,H-.034,.008,a+.0105,3),rr(0,0,W-.008,H-.008,.011,a+.0105,3),rr(0,0,W-.008,H-.008,.011,a,3)]
        d.part('mask_frame', ring(m),'steel','Aperture grille frame' if mask=='grille' else 'Shadow mask frame','tube','mask',(0,-.17*k,0))
        if mask=='grille':
            d.part('damper_wires', join(*[C('x',(0,cs+.012,z),.0002,W-.01,4) for z in (-H*.17,H*.17)]),'steel','Damper wires','tube','mask',(0,-.17*k,0))
    # electron gun
    off = [(-.0055,0),(0,0),(.0055,0)] if gun=='inline' else [(0,.0052),(-.0045,-.0026),(.0045,-.0026)] if gun=='delta' else [(0,0)]
    order = ['r','g','b'] if gun!='mono' else ['g']
    def cup(y0,y1,hole):
        y=(y0+y1)/2; h=y1-y0
        base = skin([rr(0,0,.0205,.0105,.005,y0,4),rr(0,0,.0205,.0105,.005,y1,4)]) if gun=='inline' else C('y',(0,y,0),.0095 if gun=='delta' else .0075,h,20)
        return cut(base,*[C('y',(x,y,z),hole,h*3,10) for x,z in off])
    G=lambda n,a,b,h,l,e: d.part(n,cup(yd+a,yd+b,h),'steel',l,'tube','gun',(0,e*k,0))
    G('gun_anode_cup',.046,.064,.0021,'Anode cup (G4)',.14); G('gun_focus',.067,.093,.0021,'Focus electrode (G3)',.17)
    G('gun_g2',.0955,.0975,.0008,'Screen grid (G2)',.20); G('gun_g1',.0995,.1015,.0008,'Control grid (G1)',.215)
    for c,(x,z) in zip(order,off):
        nm={'r':'red','g':'green','b':'blue'}[c]
        d.part('cathode_'+c, cut(C('y',(x,yd+.1075,z),.0019,.010,12),C('y',(x,yd+.112,z),.0014,.008,10)),'steel','Cathode' if gun=='mono' else f'Cathode ({nm})','tube','gun',(0,.235*k,0))
    d.part('gun_heater', join(*[wire([(x-.0007,yd+.119,z),(x-.0007,yd+.108,z),(x,yd+.106,z),(x+.0007,yd+.108,z),(x+.0007,yd+.119,z)],.0003,5,3) for x,z in off]),'heater','Heater filaments','tube','gun',(0,.25*k,0))
    d.part('gun_bead_rods', join(*[B(-.004,.004,yd+.05,yd+.112,s*.0072-.0012,s*.0072+.0012) for s in(-1,1)]),'ceramic','Glass bead rods','tube','gun',(0,.17*k,0))
    d.part('gun_springs', join(*[Bc((sx*.0115 if gun=='inline' else sx*.0107,yd+.044,0),(.0012,.010,.004)) for sx in(-1,1)]),'steel','Snubber springs','tube','gun',(0,.12*k,0))
    d.part('gun_stem', C('y',(0,ye-.002,0),.0126,.004,24),'ceramic','Stem','tube','gun',(0,.27*k,0))
    d.part('gun_pins', join(*[C('y',(.0085*math.cos(a),ye+.003,.0085*math.sin(a)),.0006,.012,6) for a in [2*math.pi*i/12 for i in range(10)]]),'gold','Base pins','tube','gun',(0,.27*k,0))
    # yoke
    kk=max(k,.62); y0,y1=yd-.040*kk,yd+.022*kk
    fr=lambda y,o: max(hw(y),rn)+o
    def saddle(center,o,yy0,yy1,A0,dA,turns):
        L=[]
        for t in range(turns):
            A=A0+dA*t; e=.0021*t*kk; a,b=yy0-e,yy1+e; ps=[]
            for i in range(6): y=a+(b-a)*i/5; ps.append((fr(max(y,yy0),o),center-A,y))
            for i in range(1,6): ps.append((fr(b,o+.001),center-A+2*A*i/6,b))
            for i in range(6): y=b+(a-b)*i/5; ps.append((fr(max(y,yy0),o),center+A,y))
            for i in range(1,8): ps.append((fr(yy0,o),center+A-2*A*i/8,a))
            L.append(loop([(r*math.cos(math.radians(q)),y,r*math.sin(math.radians(q))) for r,q,y in ps],.0011*kk,5))
        return join(*L)
    for n,c,l in (('yoke_coil_h_top',90,'Horizontal coil, top'),('yoke_coil_h_bottom',270,'Horizontal coil, bottom')):
        d.part(n,saddle(c,.0028,y0,y1,44,10,5),'copper',l,'tube','yoke',(0,.10*k,.06*k if c==90 else -.06*k))
    def flare(a,b,oi,oo,n=6,sg=28):
        Y=[a+(b-a)*i/n for i in range(n+1)]
        pts=[(f5(fr(y,oi)),f5(y)) for y in Y]+[(f5(fr(y,oo)),f5(y)) for y in reversed(Y)]; pts.append(pts[0])
        return f'revolve({pts},segs={sg}) | rot(-90,0,0)'  # z -> +y
    fo=flare(y0+.001,y1-.001,.0045,.0062)
    fl=[(f5(fr(y0,.0045)),f5(y0)),(f5(fr(y0,.017*kk)),f5(y0)),(f5(fr(y0,.017*kk)),f5(y0+.002)),(f5(fr(y0,.0045)),f5(y0+.002))]; fl.append(fl[0])
    cl=[(f5(.0165),f5(y1-.003)),(f5(.024),f5(y1-.003)),(f5(.024),f5(y1+.001)),(f5(.0165),f5(y1+.001))]; cl.append(cl[0])
    d.part('yoke_former', join(fo,f'revolve({fl},segs=28) | rot(-90,0,0)',f'revolve({cl},segs=28) | rot(-90,0,0)'),'former','Yoke former','tube','yoke',(0,.10*k,0))
    for n,c,l in (('yoke_coil_v_left',180,'Vertical coil, left'),('yoke_coil_v_right',0,'Vertical coil, right')):
        d.part(n,saddle(c,.0075,y0+.007*kk,y1-.003,42,10,5),'copper',l,'tube','yoke',(.06*k if c==0 else -.06*k,.10*k,0))
    d.part('yoke_ferrite', flare(y0+.013*kk,y1-.006,.0092,.0165*kk+.002),'ferrite','Ferrite ring','tube','yoke',(0,.16*k,0))
    # convergence rings
    n=0
    d.part('ring_carrier',Pi('y',(0,yd+.0445,0),.0165,.01455,.031,24),'black','Ring carrier and clamp','tube','yoke',(0,.24*k,0))
    if gun!='mono':
        for q,l in (('purity','Purity'),('4pole','4-pole convergence'),('6pole','6-pole convergence')):
            for ab in 'ab':
                y=yd+.0325+n*.0044; a=62 if ab=='a' else 118
                tab=f'box(.012,.003,.006) | move(.032,0,0) | rot(0,{-a},0) | move(0,{f5(y)},0)'
                tab2=f'box(.006,.003,.005) | move(-.0295,0,0) | rot(0,{-a},0) | move(0,{f5(y)},0)'
                d.part(f'ring_{q}_{ab}',add(Pi('y',(0,y,0),.028,.0168,.003,28),tab,tab2),'charcoal2' if n%2 else 'gray',f'{l} ring {ab.upper()}','moving','yoke',(0,(.26+.018*n)*k,0),(0,y,0),(0,1,0)); n+=1
    else:
        for i,ab in enumerate('ab'):
            y=yd+.034+i*.005; a=62 if ab=='a' else 118
            d.part(f'ring_centering_{ab}',add(Pi('y',(0,y,0),.026,.0168,.003,28),f'box(.012,.003,.006) | move(.030,0,0) | rot(0,{-a},0) | move(0,{f5(y)},0)'),'gray',f'Centering ring {ab.upper()}','moving','yoke',(0,(.26+.018*i)*k,0),(0,y,0),(0,1,0))
    # neck board
    yb=ye+.012; s=max(k,.7); ex=(0,.42*k,0)
    d.part('neck_board',Bc((0,yb,.004),(.088*s,.0016,.074*s)),'pcb','CRT neck board','electronics','gun',ex)
    d.part('crt_socket',Pi('y',(0,yb-.0065,0),.0155,.0045,.011,20),'ceramic','CRT socket',follow='neck_board')
    d.part('neck_transistors',join(*[Bc((x*s,yb+.009,.026*s),(.010*s,.016,.016*s)) for x in(-.027,0,.027)]),'alu','Video output transistors and heat sinks',follow='neck_board')
    d.part('neck_components',join(*[C('y',(x*s,yb+.005,z*s),.0035*s,.009,10) for x,z in((-.03,-.02),(-.018,-.024),(.02,-.022),(.032,-.012),(.03,.006),(-.032,.004))]),'blue','Neck board capacitors',follow='neck_board')
    return dict(hw=hw,hh=hh,yp=yp,yb=yb,sag=sag,cs=cs,ye=ye,yd=yd,R=R,W=W,H=H,k=k)

def chassis(d, T, z, y0, y1, w, k=1.0, color=True, anode=.42):
    """Main board with parts on it; z is the board top, w its width."""
    ex=(0,.06*k,-.24*k); D=y1-y0; X=lambda u:u*w/2; Y=lambda v:y0+v*D
    el=lambda n,e,m,l,gr,kd='electronics',dz=0,**q: d.part(n,e,m,l,kd,gr,(0,ex[1],ex[2]+dz*k),**q)
    el('main_board',B(-w/2,w/2,y0,y1,z-.0016,z),'pcb','Main chassis board','supply')
    b=lambda u,v,sx,sy,h,bv=0: Bc((X(u),Y(v),z+h*k/2-.0002),(sx*k,sy*k,h*k),bv*k)
    c=lambda u,v,r,h,n=14: C('z',(X(u),Y(v),z+h*k/2-.0002),r*k,h*k,n)
    fx,fy=X(.62),Y(.62)
    el('flyback',add(b(.62,.62,.042,.040,.052,.004),c(.62,.62,.019,.070,20)),'black','Flyback transformer','supply',dz=.10)
    fz=lambda h:z+h*k
    el('flyback_core',join(Bc((fx+.026*k,fy,fz(.03)),(.010*k,.012*k,.058*k)),Bc((fx+.012*k,fy,fz(.063)),(.036*k,.012*k,.010*k))),'ferrite','Flyback core',None,follow='flyback')
    el('flyback_focus_knob',C('y',(fx-.008*k,fy+.023*k,fz(.036)),.005*k,.008*k,12),'pwhite','Focus control','supply','knob',.10,pivot=(fx-.008*k,fy+.023*k,fz(.036)),axis=(0,1,0))
    el('flyback_screen_knob',C('y',(fx-.008*k,fy+.023*k,fz(.018)),.005*k,.008*k,12),'pwhite','Screen (G2) control','supply','knob',.10,pivot=(fx-.008*k,fy+.023*k,fz(.018)),axis=(0,1,0))
    # anode cap on the funnel top right and its lead
    ya=T['yp']+(T['yd']-T['yp'])*anode; za=T['hh'](ya); sl=math.degrees(math.atan2(T['hh'](ya-.01)-T['hh'](ya+.01),.02)); xa=T['hw'](ya)*.35
    s=max(k,.7)
    d.part('anode_cap',f'revolve([(0,-.002),({.016*s},-.002),({.015*s},.002),({.007*s},.006),({.005*s},.011),(0,.011)],segs=20) | rot({f5(-sl)},0,0) | move({f5(xa)},{f5(ya)},{f5(za)})','rubber','Anode cap','electronics','supply',(.05*k,.03*k,.12*k))
    q=.010*s; cy,cz=ya+q*math.sin(math.radians(sl)),za+q*math.cos(math.radians(sl))
    side=T['hw'](ya)+.02*k
    d.part('anode_lead',wire([(xa,cy,cz-.002),(xa+.03*k,cy+.012*k,cz+.004*k),(side*.85,ya+.03*k,za*.55),(max(side,fx)*.98,(ya+fy)/2,-za*.35),(fx+.004*k,fy,(fz(.069)*.6-za*.4)),(fx,fy,fz(.069))],.0025*s,7),'red','Anode lead (EHT)','cable','supply',(.05*k,.03*k,.06*k))
    d.parts[-1]['kind']='electronics'
    el('horizontal_output',b(.18,.86,.016,.006,.024),'black','Horizontal output transistor','supply')
    el('heatsinks',join(b(.18,.80,.050,.004,.045),b(-.72,.60,.004,.050,.045),*[b(.18+o*.09,.77,.002,.012,.043) for o in(-2,-1,0,1,2)]),'alu','Heat sinks','supply')
    el('smps_transformer',add(b(-.52,.62,.036,.034,.034,.003),b(-.52,.62,.040,.016,.040)),'ferrite','Power transformer','supply')
    el('smps_tape',b(-.52,.62,.037,.030,.028),'yellow','Transformer winding tape',None,follow='smps_transformer')
    el('main_filter_cap',c(-.80,.30,.015,.045,20),'black','Main filter capacitor','supply')
    el('electrolytics',join(*[c(u,v,r,h,10) for u,v,r,h in((-.28,.58,.006,.018),(-.28,.70,.006,.018),(-.18,.62,.005,.014),(.02,.60,.005,.016),(.36,.52,.008,.022),(.36,.70,.006,.016),(.86,.36,.005,.014),(.72,.36,.005,.014),(-.42,.34,.005,.012),(-.10,.42,.004,.012))]),'blue','Electrolytic capacitors','supply')
    el('film_caps',join(*[b(u,v,.018,.008,.014) for u,v in((.36,.86),(.52,.90),(.86,.80),(-.10,.86))]),'orange','Film capacitors','supply')
    el('resistors',join(*[C('x',(X(u),Y(v),z+.002*k),.0016*k,.010*k,6) for u,v in[(-.4+.12*i,.46+.05*(i%2)) for i in range(8)]+[(-.05+.13*i,.12+.05*(i%2)) for i in range(7)]]),'tan','Resistors','supply')
    el('decoder_ic',b(.10,.28,.044,.014,.005),'black','Color decoder and sync IC' if color else 'Video and sync IC','decoder')
    el('deflection_ic',b(.10,.72,.022,.008,.018),'black','Vertical deflection IC','yoke')
    if color:
        el('crystal_burst',b(.36,.28,.011,.005,.012),'zinc','Subcarrier crystal','decoder')
        el('delay_line',b(.44,.16,.030,.008,.024),'ceramic','Chroma delay line','decoder')
        el('comb_filter',b(.62,.28,.026,.020,.010),'black','Comb filter','decoder')
        el('degauss_ptc',b(-.80,.52,.014,.010,.018),'black','Degauss thermistor','supply')
    el('tuner_can',b(-.42,.16,.062,.040,.018,.001),'zinc','Tuner can','tuner')
    el('if_coils',join(*[b(-.12+.09*i,.22,.009,.009,.012) for i in range(2)],b(.24,.14,.009,.009,.012)),'zinc','IF transformers','tuner')
    el('sound_ic',b(.80,.18,.020,.006,.018),'black','Audio amplifier IC','audio')
    if color:
        W,H,yp=T['W'],T['H'],T['yp']; o=.040*max(k,.8)
        d.part('degauss_coil',loop([(x,y,zz) for x,y,zz in rr(0,0,W+o,H+o,.05*k,yp+.012*k,5)],.0055*max(k,.7),8),'rubber','Degaussing coil','electronics','mask',(0,.05*k,0))
    d.part('yoke_leads',wire([(.022*k,T['yd']+.01*k,-.03*k),(.04*k,T['yd']+.03*k,-.07*k),(X(.25),Y(.6),z+.03*k),(X(.25),Y(.6),z)],.0022*k,6),'copper','Yoke leads','electronics','yoke',(0,.08*k,-.10*k))
    d.part('neck_leads',wire([(.02*k,T['yb']+.002,-.02*k),(.03*k,T['yb']+.008*k,-.07*k),(X(.05),Y(.8),z+.03*k),(X(.05),Y(.72),z)],.0025*k,6),'gray','RGB drive leads','electronics','decoder',(0,.24*k,-.10*k))

def bezel(d, T, w, h, cz, yfr, yb, mat, r=.018, oy=.012, cuts=(), frame=.018, t=.003, lens=.004, fmat=None, label='Front bezel'):
    W,H,sag=T['W'],T['H'],T['sag']; lip=lambda x,z:sag(x,z)-.0012
    s=[rr(0,cz,w,h,r,yb,5),rr(0,cz,w,h,r,yfr+.006,5),rr(0,cz,w-.008,h-.008,r*.8,yfr,5),
       rr(0,0,W+.004+2*frame,H+.004+2*frame,.018,yfr,5),rr(0,0,W+.004,H+.004,oy,yfr+min(.010,frame*.6),5),rr(0,0,W+.004,H+.004,oy,0,5,lip),
       rr(0,0,W+.012,H+.012,oy+.003,0,5,lip),rr(0,0,W+.03+2*frame,H+.03+2*frame,.02,yfr+t+.009,5) if W+.03+2*frame<w-2*t-.004 and H+.03+2*frame<2*min(cz+h/2,-(cz-h/2))-2*t-.004 else None,
       rr(0,cz,w-2*t,h-2*t,r-t,yfr+t+.006,5),rr(0,cz,w-2*t,h-2*t,r-t,yb,5)]
    d.part('front_bezel',cut(ring([q for q in s if q]),*cuts),mat,label,'shell','cabinet',(0,-.32*T['k'],0))

def rear(d, secs, mat, cuts=(), t=.003, r=.02, name='rear_shell', label='Rear shell', ex=.62, k=1):
    o=[rr(cx,cz,w,h,r,y,5) for y,w,h,cx,cz in secs]
    i=[rr(cx,cz,w-2*t,h-2*t,max(r-t,.002),y,5) for y,w,h,cx,cz in secs]
    i[-1]=[(x,f5(y-t),z) for x,y,z in i[-1]]
    d.part(name,cut(skin(list(reversed(i))+o),*cuts),mat,label,'shell','cabinet',(0,ex*k,0))

def rearjacks(d, y, z, x0, k, mat='black', sv=True, cuts=None):
    ex=(0,.52*k,-.10*k)
    d.part('rear_jack_panel',B(x0-.105,x0+.105,y-.0125,y-.0095,z-.024,z+.024),mat,'Rear jack panel','electronics','cable',ex)
    fjack(d,'jack_rf_75',(x0-.085,y,z),1,'Antenna 75 ohm (F)','antenna',ex)
    for i,s in enumerate('ab'):
        d.part(f'jack_300ohm_{s}',cut(add(C('y',(x0-.058+.016*i,y-.005,z),.0045,.004,14),C('y',(x0-.058+.016*i,y-.008,z),.002,.006,8)),Bc((x0-.058+.016*i,y-.003,z),(.0012,.002,.012))),'brass',f'Antenna 300 ohm screw {s.upper()}','plug','antenna',ex,axis=(0,1,0))
    if sv: svideo(d,'jack_svideo',(x0-.014,y,z),1,'S-Video in','cable',ex)
    rca(d,'jack_video',(x0+.016,y,z),1,'yellow','Composite video in','cable',ex)
    rca(d,'jack_audio_l',(x0+.046,y,z),1,'pwhite','Audio in, left','audio',ex)
    rca(d,'jack_audio_r',(x0+.076,y,z),1,'red','Audio in, right','audio',ex)

def speaker(d, c, r, k, n=-1, side=False, label='Speaker'):
    x,y,z=c; ex=(-.10*k,-.14*k,-.08*k)
    rv=lambda pts:f'revolve({pts},segs=24) | rot({"0,90,0" if side else "90,0,0"}) | move({f5(x)},{f5(y)},{f5(z)})'
    d.part('speaker_frame',rv([(r*.86,0),(r,0),(r,-.002),(r*.9,-.002),(r*.45,-r*.45),(0,-r*.45),(0,-r*.45+.0015),(r*.43,-r*.43),(r*.86,-.0015),(r*.86,0)]),'steel',label+' frame','electronics','audio',ex)
    d.part('speaker_cone',rv([(0,-r*.20),(r*.25,-r*.25),(r*.30,-r*.36),(r*.80,-.003),(r*.86,-.0005),(r*.86,-.0016),(r*.80,-.0045),(r*.31,-r*.385),(0,-r*.385)]),'black',label+' cone','moving','audio',ex,(x,y,z),(1,0,0) if side else (0,-1,0))
    d.part('speaker_magnet',rv([(0,-r*.45),(r*.5,-r*.45),(r*.5,-r*.72),(0,-r*.72)]),'ferrite',label+' magnet',follow='speaker_frame')

def btn(d,name,c,s,mat,label,ex,bev=.001,kind='button',group='cabinet'):
    d.part(name,Bc(c,s,bev),mat,label,kind,group,ex,axis=(0,-1,0))
def knob(d,name,c,r,h,mat,label,ex,group='cabinet',seg=20,tick='pwhite'):
    x,y,z=c
    d.part(name,cut(f'revolve([(0,0),({f5(r)},0),({f5(r*.88)},{f5(h)}),(0,{f5(h)})],segs={seg}) | rot(90,0,0) | move({f5(x)},{f5(y)},{f5(z)})',Bc((x,y-h,z+r*.62),(r*.12,h*.3,r*.5))),mat,label,'knob',group,ex,c,(0,-1,0))

def meta(d,T,**kw):
    d.extra['_tube']=dict(screen=[T['W'],T['H']],face_radius=T['R'],face_center_z_gltf=0,corner_sag=f5(T['cs']),deflection_center=g((0,T['yd'],0)),
      neck_outer_radius=.0145,neck_inner_radius=.0125,neck_end=g((0,T['ye'],0)),cathode_z=f5(-(T['yd']+.1025)),focus_z=[f5(-(T['yd']+.067)),f5(-(T['yd']+.093))],anode_cup_z=[f5(-(T['yd']+.046)),f5(-(T['yd']+.064))],
      yoke_z=[f5(-(T['yd']-.040*max(T['k'],.62))),f5(-(T['yd']+.022*max(T['k'],.62)))],panel_back_z=f5(-T['yp']),**kw)

def slots(xs,y,z,s): return f'box({s[0]},{s[1]},{s[2]},at={[(f5(x),f5(y),f5(z)) for x in xs]})'

def set20(name, body, dark, R, title, flat=False):
    d=Dev(name); W,H=.400,.300; T=tube(d,W,H,.275,R,'grille' if flat else 'shadow','inline'); F=-.014; ex=(0,-.36,0)
    cz=.197-.23; bot=-.263
    chassis(d,T,-.243,.10,.405,.38)
    cuts=[slots([-.225+.0062*i for i in range(20)],F,-.209,(.003,.06,.062)),B(-.075,.045,F-.02,F+.03,-.243,-.203)]
    if flat: cuts=[slots([s*(.215)+.0 for s in(-1,1)],F,0,(.0001,.0001,.0001))] and [slots([-.17+.0062*i for i in range(56)],F,-.243,(.003,.06,.016)),B(-.075,.045,F-.02,F+.03,-.227,-.192)]
    bezel(d,T,.50,.46,cz,F,.06,body,cuts=cuts,frame=.016)
    zd=-.223 if not flat else -.2095; hd=.040 if not flat else .035
    d.part('speaker_grille',B(-.230,-.100,F+.012,F+.013,-.245,-.173) if not flat else B(-.18,.18,F+.012,F+.013,-.253,-.233),'cloth','Speaker grille cloth','shell','audio',ex)
    speaker(d,(-.165,F+.016,-.209) if not flat else (-.17,F+.030,-.209),.036,1)
    d.part('front_door',B(-.0745,.0445,F-.001,F+.0015,zd-hd/2+.0005,zd+hd/2-.0005,.0008),body,'Front control door','lid','cabinet',(0,-.42,-.04),(-.015,F,zd-hd/2),(1,0,0))
    d.part('front_door_grip',B(-.030,0,F-.003,F,zd+hd/2-.005,zd+hd/2-.003),dark,'Door grip',follow='front_door')
    d.part('pot_panel',B(-.0745,.0445,F+.014,F+.016,zd-hd/2-.002,zd+hd/2+.002),dark,'Control panel','shell','cabinet',(0,-.36,0))
    for i,(n,l,gr) in enumerate((('brightness','Brightness','gun'),('contrast','Contrast','decoder'),('color','Color','decoder'),('tint','Tint','decoder'),('sharpness','Sharpness','decoder'),('v_hold','Vertical hold','yoke'))):
        knob(d,'pot_'+n,(-.063+.0192*i,F+.0135,zd),.0055,.009,'gray',l,(0,-.39,0),gr,14)
    zb=-.215 if not flat else -.205
    for i,(n,l,gr) in enumerate((('ch_down','Channel down','tuner'),('ch_up','Channel up','tuner'),('vol_down','Volume down','audio'),('vol_up','Volume up','audio'))):
        btn(d,'btn_'+n,(.072+.026*i,F-.001,zb),(.021,.006,.009),dark,l,ex,group=gr)
    btn(d,'btn_power',(.205,F-.001,zb),(.026,.007,.016),dark,'Power',ex,group='supply')
    d.part('led_power',C('y',(.205,F,zb+.018),.002,.003,10),'led','Power LED','button','supply',ex)
    d.part('ir_window',Bc((.176,F,zb),(.012,.002,.010)),'glass_dark','Remote sensor window','shell','cabinet',ex)
    d.part('badge',txt(title,.010,(0,F+.0003,-.182 if not flat else -.178)),'charcoal' if flat else 'silver','Badge','shell','cabinet',ex)
    S=[(.062,.50,.46,0,cz),(.105,.492,.452,0,cz-.003),(.16,.47,.425,0,-.047),(.30,.43,.345,0,-.0865),(.345,.42,.325,0,-.0965),(.455,.405,.305,0,-.1065)]
    vt=[slots([-.13+.010*i for i in range(27)],.25,.12,(.004,.09,.12)),slots([-.10+.010*i for i in range(21)],.455,-.02,(.004,.03,.07)),B(-.107,.107,.43,.50,-.241,-.189)]
    rear(d,S,body,vt)
    d.part('rear_shell_screws',join(*[C('y',(sx*.215,.10+.0,z),.004,.012,10) for sx in(-1,1) for z in(.10,)]) if False else join(*[C('y',(sx*.135,.455,z),.0045,.003,10) for sx in(-1,1) for z in(.03,-.17)]),'steel','Rear shell screws',follow='rear_shell')
    d.part('chassis_tray',B(-.196,.196,.09,.41,-.257,-.2535),'steel','Chassis tray','electronics','supply',(0,.06,-.28))
    d.part('feet',join(*[Bc((sx*.19,y,-.267),(.05,.03,.010),.002) for sx in(-1,1) for y in(.03,.36)]),'rubber','Feet','shell','cabinet',(0,0,-.36))
    rearjacks(d,.463,-.215,0,1)
    d.part('power_cord',wire([(.13,.440,-.235),(.13,.475,-.237),(.14,.50,-.255),(.17,.52,-.268),(.21,.53,-.268)],.0035,7),'rubber','Power cord','prop','supply',(0,.60,-.1))
    meta(d,T,standard_gun='inline',mask='aperture_grille' if flat else 'shadow'); return d

def broadcast():
    d=Dev('tv_broadcast'); W,H,k=.280,.210,.72; T=tube(d,W,H,.200,.85,'shadow','inline',k); F=-.012; ex=(0,-.30,0)
    w,h=.36,.33; cz=.13-h/2; chassis(d,T,-.182,.075,.30,.31,k)
    bezel(d,T,w,h,cz,F,.05,'charcoal2',r=.006,frame=.012,label='Front panel')
    names=(('volume','Volume','audio'),('aperture','Aperture','decoder'),('brightness','Brightness','gun'),('chroma','Chroma','decoder'),('phase','Phase','decoder'),('contrast','Contrast','decoder'))
    for i,(n,l,gr) in enumerate(names): knob(d,'knob_'+n,(-.140+.030*i,F,-.150),.009,.014,'gray',l,ex,gr)
    for i,(n,l,gr) in enumerate((('underscan','Underscan','yoke'),('h_delay','Horizontal delay','yoke'),('v_delay','Vertical delay','yoke'),('blue_only','Blue only','decoder'),('sync_ext','External sync','decoder'),('degauss','Degauss','mask'))):
        btn(d,'btn_'+n,(.046+.017*i,F-.002,-.142),(.013,.006,.008),'silver',l,ex,.0008,group=gr)
    btn(d,'btn_power',(.142,F-.002,-.172),(.018,.007,.014),'charcoal','Power',ex,group='supply')
    d.part('led_power',C('y',(.122,F,-.172),.002,.003,10),'led','Power LED','button','supply',ex)
    d.part('badge',txt('HEMATRON PVM',.007,(-.09,F+.0003,-.120)),'silver','Badge','shell','cabinet',ex)
    for s,n in((-1,'l'),(1,'r')):
        d.part('rack_handle_'+n,wire([(s*.170,F+.001,.085),(s*.170,F-.030,.085),(s*.170,F-.034,.07),(s*.170,F-.034,-.07),(s*.170,F-.030,-.085),(s*.170,F+.001,-.085)],.0045,8,3),'chrome','Rack handle','shell','cabinet',ex)
    vt=[slots([-.13+.0135*i for i in range(20)],.21,.13,(.005,.13,.05)),slots([-.13+.0135*i for i in range(20)],.375,.02,(.005,.05,.09)),B(-.107,.107,.35,.40,-.176,-.124)]
    rear(d,[(.052,w,h,0,cz),(.375,w,h,0,cz)],'gray',vt,t=.002,r=.004,label='Metal cover',ex=.75,k=k)
    d.part('chassis_tray',B(-.17,.17,.055,.33,-.193,-.190),'steel','Chassis tray','electronics','supply',(0,.05,-.20))
    d.part('feet',join(*[C('z',(sx*.15,y,-.204),.012,.009,14) for sx in(-1,1) for y in(.03,.33)]),'rubber','Feet','shell','cabinet',(0,0,-.26))
    speaker(d,(.166,.13,-.11),.030,k,side=True); rearjacks(d,.383,-.150,0,k)
    meta(d,T,standard_gun='inline',mask='shadow'); return d

def wood60s():
    d=Dev('tv_wood60s'); W,H=.400,.300; T=tube(d,W,H,.275,.62,'shadow','delta'); ex=(0,-.36,0); F=-.016
    # wide cabinet: tube left, control column right; origin stays at the screen center
    w,h,cx,cz=.65,.44,.080,-.02; chassis(d,T,-.215,.10,.385,.40)
    sag=T['sag']; lip=lambda x,z:sag(x,z)-.0012
    def r2(cx_,cz_,w_,h_,r,y,s=None): return rr(cx_,cz_,w_,h_,r,y,5,s)
    s=[r2(cx,cz,w-.030,h-.030,.004,.02),r2(cx,cz,w-.030,h-.030,.004,F+.004),r2(0,0,W+.040,H+.040,.04,F+.004),r2(0,0,W+.004,H+.004,.03,F+.012),r2(0,0,W+.004,H+.004,.03,0,lip),r2(0,0,W+.014,H+.014,.032,0,lip),r2(cx,cz,w-.036,h-.036,.003,F+.016),r2(cx,cz,w-.036,h-.036,.003,.02)]
    sl=slots([.262+.0085*i for i in range(12)],F,-.150,(.004,.06,.085))
    d.part('front_bezel',cut(ring(s),sl),'beige','Front mask','shell','cabinet',(0,-.32,0))
    d.part('cabinet_wood',ring([r2(cx,cz,w,h,.006,.36),r2(cx,cz,w,h,.006,F-.002),r2(cx,cz,w-.006,h-.006,.004,F-.006),r2(cx,cz,w-.028,h-.028,.004,F-.006),r2(cx,cz,w-.028,h-.028,.004,.36)]),'walnut','Walnut cabinet','shell','cabinet',(0,0,.55))
    d.part('trim_screen',loop(r2(0,0,W+.044,H+.044,.042,F+.003),.003,6),'brass','Brass screen trim','shell','cabinet',ex)
    d.part('trim_panel',join(loop(r2(.309,-.02,.120,.396,.006,F+.003),.0022,6),C('x',(.309,F+.003,-.088),.0018,.118,6)),'brass','Brass control trim','shell','cabinet',ex)
    for n,l,z,num in(('vhf','VHF channel dial',.125,12),('uhf','UHF channel dial',.020,14)):
        d.part(f'dial_{n}_plate',f'revolve([(0,0),(.046,0),(.044,.004),(0,.004)],segs=36) | rot(90,0,0) | move(.309,{F+.004},{z})','brass',l+' plate','shell','tuner',ex)
        d.part('dial_'+n,cut(f'revolve([(0,0),(.036,0),(.034,.008),(.021,.010),(.018,.026),(0,.026)],segs={num*2}) | rot(90,0,0) | move(.309,{F-.0005},{z})',Bc((.309,F-.027,z+.010),(.003,.006,.014)),*[C('y',(.309+.030*math.sin(6.2832*i/num),F-.009,z+.030*math.cos(6.2832*i/num)),.0016,.004,6) for i in range(num)]),'charcoal2',l,'knob','tuner',(0,-.42,0),(.309,F,z),(0,-1,0))
    for i,(n,l,gr) in enumerate((('volume','Volume and power','audio'),('brightness','Brightness','gun'),('contrast','Contrast','decoder'),('v_hold','Vertical hold','yoke'),('color','Color','decoder'),('tint','Tint','decoder'))):
        knob(d,'knob_'+n,(.277+.032*(i%3),F+.004,-.050-.024*(i//3)),.0085,.014,'brass',l,(0,-.40,0),gr)
    d.part('speaker_grille',B(.255,.363,.004,.005,-.200,-.100),'cloth','Speaker cloth','shell','audio',ex); speaker(d,(.309,.008,-.150),.042,1)
    d.part('badge',txt('HEMATRON COLOR',.010,(0,F+.0035,-.196)),'brass','Badge','shell','cabinet',ex)
    vt=[slots([-.18+.02*i for i in range(27)],.37,.12,(.006,.10,.08)),slots([-.18+.02*i for i in range(27)],.37,-.07,(.006,.10,.06)),B(-.107,.107,.36,.50,-.196,-.144)]
    rear(d,[(.362,w-.004,h-.004,cx,cz),(.40,w-.03,h-.03,cx,cz),(.418,.40,.36,.03,-.03),(.45,.30,.32,0,-.045)],'cloth',vt,t=.003,r=.006,label='Pressboard back',ex=.6)
    d.part('chassis_tray',B(-.205,.205,.09,.39,-.224,-.220),'steel','Chassis tray','electronics','supply',(0,.06,-.28))
    d.part('feet',join(*[f'cone(.007,.012,.075,segs=16) | rot({"8" if y<.1 else "-8"},{-sx*8},0) | move({f5(cx+sx*.26)},{y},-.274)' for sx in(-1,1) for y in(.03,.32)]),'walnut','Feet','shell','cabinet',(0,0,-.35))
    d.part('feet_tips',join(*[f'cyl(.0085,.012,segs=14) | move({f5(cx+sx*(.26+.0055))},{f5(y+(-.0055 if y<.1 else .0055))},-.313)' for sx in(-1,1) for y in(.03,.32)]),'brass','Brass foot tips',follow='feet')
    rearjacks(d,.458,-.170,0,1); meta(d,T,standard_gun='delta',mask='shadow'); return d

def portable():
    d=Dev('tv_portable'); W,H,k=.180,.135,.5; T=tube(d,W,H,.135,.5,'shadow','inline',k); F=-.012; ex=(0,-.22,0)
    w,h=.268,.236; cz=.092-h/2; chassis(d,T,-.127,.055,.215,.22,k)
    bezel(d,T,w,h,cz,F,.045,'white',r=.03,oy=.014,frame=.013,cuts=[slots([-.110+.0065*i for i in range(13)],F,-.112,(.003,.05,.030))])
    d.part('speaker_grille',B(-.114,-.028,F+.0125,F+.0135,-.130,-.094),'orange','Speaker cloth','shell','audio',ex); speaker(d,(-.071,F+.015,-.113),.024,k)
    knob(d,'dial_channel',(.085,F,-.112),.019,.016,'orange','Channel',ex,'tuner',24)
    knob(d,'knob_volume',(.036,F,-.104),.008,.012,'orange','Volume',ex,'audio'); knob(d,'knob_brightness',(.012,F,-.104),.008,.012,'orange','Brightness',ex,'gun')
    btn(d,'btn_power',(.024,F-.001,-.127),(.018,.006,.008),'orange','Power',ex,group='supply')
    d.part('led_power',C('y',(.048,F,-.127),.0018,.003,10),'led','Power LED','button','supply',ex)
    vt=[slots([-.06+.010*i for i in range(13)],.17,.09,(.004,.06,.08)),B(-.107,.107,.26,.34,-.119,-.067)]
    rear(d,[(.047,w,h,0,cz),(.09,w-.004,h-.004,0,cz-.001),(.20,.236,.190,0,-.045),(.285,.226,.166,0,-.053)],'white',vt,t=.0025,r=.028,k=k,ex=.8)
    d.part('trim_band',ring([rr(0,cz,w+.004,h+.004,.031,.0415,5),rr(0,cz,w+.004,h+.004,.031,.0505,5),rr(0,cz,w-.001,h-.001,.029,.0505,5),rr(0,cz,w-.001,h-.001,.029,.0415,5)]),'orange','Orange band','shell','cabinet',(0,-.10,0))
    d.part('handle',wire([(-.085,.060,.088),(-.085,.060,.118),(-.070,.060,.130),(.070,.060,.130),(.085,.060,.118),(.085,.060,.088)],.007,8,4),'orange','Carry handle','shell','cabinet',(0,0,.12),(0,.06,.09),(1,0,0))
    ax,ay,az=.10,.12,.078; dx,dz=math.sin(.35),math.cos(.35); q=lambda t:(f5(ax+dx*t),ay,f5(az+dz*t))
    d.part('antenna_base',f'sphere(.010,segs=16) | move({ax},{ay},{az})','black','Antenna swivel','moving','antenna',(0,.02,.12),(ax,ay,az))
    for i,(a,b,r) in enumerate(((0,.13,.0030),(.125,.25,.0023),(.245,.37,.0016))):
        d.part(f'antenna_{i+1}',f'tube([{q(a)},{q(b)}],r={r},segs=10)'+(f' | add(sphere(.004,segs=12) | move{q(b)})' if i==2 else ''),'chrome',f'Telescoping antenna section {i+1}','moving','antenna',(0,.02,.12+.05*i),(ax,ay,az),(dx,0,dz))
    d.part('chassis_tray',B(-.115,.115,.05,.225,-.134,-.1315),'steel','Chassis tray','electronics','supply',(0,.05,-.16))
    d.part('feet',join(*[Bc((sx*.09,y,-.146),(.03,.02,.008),.0015) for sx in(-1,1) for y in(.02,.20)]),'rubber','Feet','shell','cabinet',(0,0,-.2))
    rearjacks(d,.293,-.093,0,k); meta(d,T,standard_gun='inline',mask='shadow'); return d

def terminal():
    d=Dev('terminal_green'); W,H,k=.240,.180,.62; T=tube(d,W,H,.175,.55,None,'mono',k); F=-.030; ex=(0,-.26,0)
    w,h=.33,.29; cz=.125-h/2; chassis(d,T,-.150,.07,.265,.245,k,color=False)
    bezel(d,T,w,h,cz,F,.05,'beige',r=.014,frame=.028,cuts=[slots([-.13+.007*i for i in range(12)],F,-.145,(.003,.06,.016))])
    knob(d,'knob_brightness',(.070,F,-.140),.009,.012,'beige2','Brightness',ex,'gun'); knob(d,'knob_contrast',(.100,F,-.140),.009,.012,'beige2','Contrast',ex,'decoder')
    btn(d,'btn_power',(.138,F-.001,-.140),(.018,.007,.012),'beige2','Power',ex,group='supply')
    d.part('led_power',C('y',(.047,F,-.140),.002,.003,10),'green','Power LED','button','supply',ex)
    d.part('badge',txt('VT-86',.009,(-.02,F+.0003,-.142)),'beige2','Badge','shell','cabinet',ex)
    vt=[slots([-.10+.011*i for i in range(19)],.20,.10,(.005,.10,.09)),B(-.107,.107,.31,.40,-.146,-.094)]
    rear(d,[(.052,w,h,0,cz),(.13,w-.01,h-.012,0,cz-.005),(.25,.27,.21,0,-.057),(.335,.24,.175,0,-.0735)],'beige',vt,r=.014,k=k,ex=.8)
    d.part('chassis_tray',B(-.127,.127,.06,.27,-.158,-.1555),'steel','Chassis tray','electronics','supply',(0,.05,-.20))
    d.part('swivel_base',f'revolve([(0,-.205),(.115,-.205),(.112,-.196),(.06,-.190),(.055,-.166),(0,-.166)],segs=36) | move(0,.12,0)','beige2','Swivel base','shell','cabinet',(0,0,-.2),(0,.12,-.165),(0,0,1))
    speaker(d,(-.092,F+.022,-.140),.020,k); rearjacks(d,.343,-.120,0,k)
    meta(d,T,standard_gun='mono',mask='none'); return d
