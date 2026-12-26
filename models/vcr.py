from lib import *
import math
X0=-.045                 # transport center line
YC=-.0995; ZC=.026       # seated cassette base center y, base z
Z0=ZC+.0125              # tape centerline height
RD=.031; TILT=6.0; WRAP=186.0; LEAD=5.9667
REEL=.04625; YREEL=-.005 # reel centers in the cassette frame (+Y is the door)
sys_=(('CW',-1),('CCW',1))

def tangent(a,b):
    """Straight run leaving circle a (x,y,r,s) and meeting circle b; s=+1 CCW, -1 CW."""
    dx,dy=b[0]-a[0],b[1]-a[1]; D=math.hypot(dx,dy); th=math.atan2(dy,dx)
    # the center lies to the left of travel for CCW: center = point + s*r*left
    be=math.asin(max(-1,min(1,(a[3]*a[2]-b[3]*b[2])/D))); u=th+be   # heading
    # solve heading so that b's offset matches: rotate until consistent
    for _ in range(20):
        lx,ly=-math.sin(u),math.cos(u)
        ax,ay=a[0]-a[3]*a[2]*lx,a[1]-a[3]*a[2]*ly; bx,by=b[0]-b[3]*b[2]*lx,b[1]-b[3]*b[2]*ly
        u2=math.atan2(by-ay,bx-ax)
        if abs(u2-u)<1e-12: break
        u=u2
    return (ax,ay),(bx,by),u

def on_leg(a,b,f,r,s,push):
    """A roller at fraction f of the leg a->b, side s, pressed `push` into the tape."""
    p,q,u=tangent(a,b); lx,ly=-math.sin(u),math.cos(u)
    return (p[0]+(q[0]-p[0])*f+s*(r-push)*lx, p[1]+(q[1]-p[1])*f+s*(r-push)*ly, r, s)

SUP=(-REEL,YC+YREEL,.036,-1); TAK=(REEL,YC+YREEL,.021,-1)
CL=(-.082,YC+.0435,.0032,-1); CR=(.082,YC+.0435,.0032,-1)
GS=(-.0329,.021,.003,-1); GT=(.0329,.021,.003,-1); DR=(0,0,RD,1)
TEN=on_leg(CL,GS,.20,.0025,-1,.0015); FE=on_leg(CL,GS,.46,.0065,1,.0015); IS=on_leg(CL,GS,.72,.0045,-1,.0008)
CAP=(.0785,-.036,.0021,-1)
IT=on_leg(GT,CAP,.24,.0045,-1,.0006); AC=on_leg(GT,CAP,.58,.0065,1,.0016)
CHAIN=[('reel_supply',SUP),('cassette_roller_l',CL),('tension_pole',TEN),('erase_head',FE),('impedance_supply',IS),('guide_supply',GS),('drum',DR),('guide_takeup',GT),('impedance_takeup',IT),('ac_head',AC),('capstan',CAP),('cassette_roller_r',CR),('reel_takeup',TAK)]

def drum_pt(th,h):
    """Drum frame (angle, height along its axis) to device coordinates (tilted about Y, entry side low)."""
    t=math.radians(-TILT); x,y,z=RD*math.cos(th),RD*math.sin(th),h
    return (X0+x*math.cos(t)+z*math.sin(t), y, Z0-x*math.sin(t)+z*math.cos(t))

def path():
    """The tape centerline: list of (x,y,z) and named contact ranges."""
    c=[k[1] for k in CHAIN]; runs=[tangent(c[i],c[i+1]) for i in range(len(c)-1)]
    P2=[]; marks={}
    climb=RD*math.radians(WRAP)*math.tan(math.radians(LEAD))
    zi=drum_pt(math.radians(270-WRAP/2),climb/2)[2]; zo=drum_pt(math.radians(270+WRAP/2),-climb/2)[2]
    pts=[]
    for i,(n,k) in enumerate(CHAIN):
        x,y,r,s=k; arc=[]
        if n=='drum':
            st=len(pts)
            for j in range(41):
                f=j/40; pts.append(drum_pt(math.radians(270-WRAP/2+WRAP*f),climb*(.5-f)))
            marks[n]=[st,len(pts)-1]; continue
        if i==0: p,q=None,runs[0][0]; arc=[q]; 
        elif i==len(CHAIN)-1: arc=[runs[-1][1]]
        else:
            p,q=runs[i-1][1],runs[i][0]; a0=math.atan2(p[1]-y,p[0]-x); a1=math.atan2(q[1]-y,q[0]-x); da=(a1-a0)*s%(2*math.pi)
            if da>math.pi*1.2: da=0; print('  tape path: no wrap on',n)
            m=max(2,int(math.degrees(da)/18)+1) if da else 1
            arc=[(x+r*math.cos(a0+s*da*j/max(1,m-1)),y+r*math.sin(a0+s*da*j/max(1,m-1))) for j in range(m)]
        ds=[k2[0] for k2 in CHAIN].index('drum')
        z = Z0
        if n in('guide_supply',): z=zi
        if n in('guide_takeup',): z=zo
        if n=='impedance_supply': z=Z0+(zi-Z0)*.6
        if n=='impedance_takeup': z=Z0+(zo-Z0)*.7
        st=len(pts); pts+=[(X0+a,b,z) for a,b in arc]; marks[n]=[st,len(pts)-1]
    return pts,marks,climb

def guide_track(s):
    """Guide center line from inside the cassette mouth to its loaded V-stop, transport frame."""
    e=(s*.0329,.021); return spline2([(s*.0305,YC+.0385),(s*.036,-.047),(s*.0455,-.030),(s*.0475,-.012),(s*.0440,.008),e],4)
def spline2(P,n):
    out=[]; Q=[P[0]]+P+[P[-1]]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]
        for j in range(n):
            t=j/n; out.append(tuple(.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t**3) for k in range(2)))
    return out+[P[-1]]
def fat(line,w):
    L,Rr=[],[]
    for i,(x,y) in enumerate(line):
        a=line[max(0,i-1)]; b=line[min(len(line)-1,i+1)]; u=math.atan2(b[1]-a[1],b[0]-a[0]); nx,ny=-math.sin(u)*w,math.cos(u)*w
        L.append((f5(x+nx),f5(y+ny))); Rr.append((f5(x-nx),f5(y-ny)))
    return L+Rr[::-1]

def vcr():
    d=Dev('vcr'); W,H,D=.43,.09,.33; yf,yr=-D/2,D/2
    up=lambda z:(0,0,z)
    # case
    pan=cut(B(-.212,.212,yf+.014,yr,.005,.075),B(-.2108,.2108,yf+.0152,yr-.0012,.0062,.10),B(-.1365,-.0695,yr-.01,yr+.01,.0295,.0625),B(.035,.150,yr-.01,yr+.01,.026,.066),B(-.3,.3,yf,yf+.03,.045,.1),
            f'box(.006,.05,.004,at={[(f5(x),f5(y),.0055) for x in(.08,.095,.11,.125,.14,.155,.17,.185) for y in(-.06,.03)]})')
    d.part('chassis_pan',pan,'zinc','Chassis pan','shell','cabinet',up(-.10))
    t=.0012; T0=[(-.2145,.012),(-.2145,.0895),(.2145,.0895),(.2145,.012),(.2145-t,.012),(.2145-t,.0895-t),(-.2145+t,.0895-t),(-.2145+t,.012)]
    lid=f'extrude2d({T0},h={D-.0135}) | rot(90,0,0) | move(0,{yr+.0005},0)'
    lid=cut(lid,slots3([-.205+.008*i for i in range(7)],.10,.09,(.003,.07,.02)),slots3([.10+.009*i for i in range(11)],.09,.09,(.003,.08,.02)),slots3([-.10+.009*i for i in range(14)],.13,.09,(.003,.03,.02)))
    d.part('top_cover',lid,'charcoal','Top cover','lid','cabinet',up(.20),(0,yr,.0895),(1,0,0))
    d.part('top_cover_screws',join(*[C('x',(sx*.2152,y,.050),.004,.002,10) for sx in(-1,1) for y in(-.05,.12)]),'steel','Cover screws',follow='top_cover')
    d.part('back_plate_lip',B(-.2125,.2125,yr-.0008,yr+.0002,.0755,.088),'zinc','Rear lip','shell','cabinet',up(.20))
    slot=(X0-.0985,X0+.0985,.0505,.0815)
    fp=cut(B(-W/2,W/2,yf,yf+.0135,.006,H,.0022,2),B(-.2115,.2115,yf+.0035,yf+.02,.0095,.0865),B(slot[0],slot[1],yf-.01,yf+.02,slot[2],slot[3]),B(.066,.206,yf-.001,yf+.0015,.047,.079),B(.070,.202,yf-.01,yf+.02,.050,.076))
    ex=(0,-.14,0)
    d.part('front_panel',fp,'charcoal2','Front panel','shell','cabinet',ex)
    d.part('front_trim',B(-W/2+.004,W/2-.004,yf-.0006,yf+.001,.0405,.0420),'silver','Trim line',follow='front_panel')
    d.part('cassette_flap',add(B(slot[0]+.0007,slot[1]-.0007,yf+.0004,yf+.0022,slot[2]+.0006,slot[3]-.0006,.0005),B(X0-.03,X0+.03,yf-.0004,yf+.001,slot[2]+.002,slot[2]+.004)),'charcoal','Cassette flap','lid','cabinet',(0,-.17,.02),(X0,yf+.0013,slot[3]-.0006),(1,0,0))
    d.part('flap_label',txt('VHS',.007,(X0,yf+.0006,.066)),'silver','Flap lettering',follow='cassette_flap')
    d.part('display',B(.067,.205,yf+.0008,yf+.003,.048,.078,.0004),'glass_dark','Fluorescent display','electronics','vcr_electronics',(0,-.18,0))
    bt=lambda n,l,x,z,w,h,m='silver2',gr='transport': d.part('btn_'+n,B(x-w/2,x+w/2,yf-.002,yf+.004,z-h/2,z+h/2,.0009),m,l,'button',gr,(0,-.17,0),axis=(0,-1,0))
    bt('power','Power',-.190,.066,.026,.012,'red','vcr_electronics'); bt('eject','Eject',-.190,.030,.026,.010)
    for i,(n,l) in enumerate((('rew','Rewind'),('play','Play'),('ff','Fast forward'),('stop_eject','Stop / eject'))): bt(n,l,.080+.033*i,.031,.030,.011,'silver' if n=='play' else 'silver2')
    for i,(n,l) in enumerate((('rec','Record'),('pause','Pause'),('tracking_down','Tracking down'),('tracking_up','Tracking up'))): bt(n,l,.080+.033*i,.016,.030,.009,'red' if n=='rec' else 'silver2','heads' if 'track' in n else 'transport')
    d.part('btn_icons',join(f'extrude2d([(-.003,-.0025),(.003,0),(-.003,.0025)],h=.0006) | rot(90,0,0) | move(.113,{yf-.0019},.031)',
        *[f'extrude2d([({-s*.003},-.0022),({s*.001},0),({-s*.003},.0022)],h=.0006) | rot(90,0,0) | move({f5(x+dx)},{yf-.0019},.031)' if s>0 else f'extrude2d([({-s*.003},.0022),({s*.001},0),({-s*.003},-.0022)],h=.0006) | rot(90,0,0) | move({f5(x+dx)},{yf-.0019},.031)' for s,x in((-1,.080),(1,.146)) for dx in(-.002,.003)],
        Bc((.179,yf-.0021,.031),(.005,.0006,.005)),Bc((.111,yf-.0021,.016),(.0015,.0006,.005)),Bc((.115,yf-.0021,.016),(.0015,.0006,.005))),'pwhite','Button symbols','shell','transport',(0,-.17,0))
    for n,x,l in(('jack_front_video',-.128,'Front video in'),('jack_front_audio_l',-.106,'Front audio in, left')):
        rca(d,n,(x,yf-.003,.025),-1,'yellow' if 'video' in n else 'pwhite',l,'cable' if 'video' in n else 'audio',(0,-.17,0))
    d.part('feet',join(*[C('z',(sx*.17,y,.003),.011,.006,16) for sx in(-1,1) for y in(-.12,.12)]),'rubber','Feet','shell','cabinet',up(-.13))
    d.part('front_board',B(.064,.208,yf+.0075,yf+.009,.012,.078),'pcbg','Display and key board','electronics','vcr_electronics',(0,-.10,0))
    # rear jacks
    exr=(0,.10,0); yj=yr+.0085
    d.part('rear_jack_plate',B(.033,.152,yr-.0008,yr+.0004,.024,.068),'black','Jack plate','electronics','cable',exr)
    J=[('jack_video_in','Video in','yellow','cable',.050,.056),('jack_video_out','Video out','yellow','cable',.050,.036),('jack_audio_in_l','Audio in, left','pwhite','audio',.080,.056),('jack_audio_out_l','Audio out, left','pwhite','audio',.080,.036),('jack_audio_in_r','Audio in, right','red','audio',.110,.056),('jack_audio_out_r','Audio out, right','red','audio',.110,.036)]
    for n,l,m,gr,x,z in J: rca(d,n,(x,yj,z),1,m,l,gr,exr)
    svideo(d,'jack_svideo_out',(.138,yj,.046),1,'S-Video out','cable',exr)
    fjack(d,'jack_rf_in',(-.118,yr+.0095,.046),1,'RF in (antenna)','antenna',(0,.08,.12)); fjack(d,'jack_rf_out',(-.088,yr+.0095,.046),1,'RF out (channel 3/4)','antenna',(0,.08,.12))
    d.part('power_cord',wire([(-.18,yr-.01,.03),(-.18,yr+.03,.03),(-.17,yr+.06,.012),(-.13,yr+.085,.0035)],.0032,7),'rubber','Power cord','prop','supply',(0,.10,0))
    # transport plate with tracks for the guides
    ZP=.018; et=up(.05); m=lambda x:X0+x
    tr=[f'extrude2d({fat(guide_track(s),.0028)},z0={ZP-.01},z1={ZP+.01}) | move({X0},0,0)' for s in(-1,1)]
    d.part('transport_plate',cut(B(m(-.093),m(.093),-.150,.055,ZP-.0016,ZP),*tr,C('z',(m(0),0,ZP),.021,.02,24)),'steel','Transport plate','electronics','transport',up(.02))
    # drum: built upright, tilted about Y, moved to its center
    tl=f' | rot(0,{-TILT},0) | move({X0},0,{f5(Z0)})'; ta=math.radians(-TILT); ax=(math.sin(ta),0,math.cos(ta)); dc=(X0,0,Z0)
    dz=lambda h:(ax[0]*h,0,ax[2]*h)
    gap=.0006
    lead=[]
    for j in range(25):
        f=j/24; th=math.radians(270-WRAP/2+WRAP*f); lead.append((f5((RD-.0002)*math.cos(th)),f5((RD-.0002)*math.sin(th)),f5(RD*math.radians(WRAP)*math.tan(math.radians(LEAD))*(.5-f)-.0066)))
    zlow=-.0170
    d.part('drum_lower',f'revolve([(.006,{zlow}),(.0306,{zlow}),({RD},{zlow+.0006}),({RD},{-gap-.0004}),(.0306,{-gap}),(.006,{-gap}),(.006,{zlow})],segs=48)'+tl,'alu','Lower drum (fixed)','electronics','drum',dz(.05),dc,ax)
    d.part('drum_ruler',f'tube({lead},r=.00035,segs=5)'+tl,'steel','Tape guide edge',follow='drum_lower')
    slotc=[f'box(.012,.0042,.0075) | move(.031,0,0) | rot(0,0,{a})' for a in(0,180,8,188)]
    dup=f'revolve([(.004,{gap}),(.0306,{gap}),({RD},{gap+.0004}),({RD},.0150),(.0302,.0158),(.022,.0158),(.021,.0140),(.009,.0140),(.008,.0165),(.004,.0165),(.004,{gap})],segs=48)'
    d.part('drum_upper',cut(dup,f'cyl(.0013,.04,segs=8,at={[(f5(.014*math.cos(a)),f5(.014*math.sin(a)),.0) for a in(.8,.8+math.pi)]})',*slotc)+tl,'alu','Upper drum (rotating)','moving','drum',dz(.10),dc,ax)
    d.part('drum_shaft',f'cyl(.0042,.040,segs=16) | move(0,0,-.001)'+tl,'steel','Drum shaft','moving','drum',dz(.10),dc,ax)
    d.part('drum_motor',f'cyl(.019,.0060,segs=28) | move(0,0,{zlow-.0025})'+tl,'black','Drum motor','electronics','drum',dz(-.03),dc,ax)
    for n,a,l in(('head_a',0,'Video head A (SP)'),('head_b',180,'Video head B (SP)'),('head_a2',8,'Video head A2 (EP)'),('head_b2',188,'Video head B2 (EP)')):
        d.part(n,f'box(.0085,.0030,.0011) | add(box(.0024,.0007,.0009) | move(.0043,0,0)) | move(.02555,0,.0002) | rot(0,0,{a})'+tl,'brass' if '2' not in n else 'copper',l,'moving','heads',dz(.075),dc,ax)
    # guides
    pts,marks,climb=path()
    for n,k,s in(('guide_supply',GS,-1),('guide_takeup',GT,1)):
        x,y,r,_=k; th=math.radians(270-WRAP/2 if s<0 else 270+WRAP/2); u=math.atan2(0-y,0-x)
        zc=pts[marks[n][0]][2]
        sx,sy=x+s*(-.0004),y-.0085
        # the slanted post sits on the same side of the drum run as the roller
        e=join(f'revolve([(0,{ZP}),(.0050,{ZP}),(.0050,{ZP+.004}),(.0013,{ZP+.004}),(.0013,{f5(zc-.0083)}),(.0043,{f5(zc-.0083)}),(.0043,{f5(zc-.00645)}),(.0030,{f5(zc-.0064)}),(.0030,{f5(zc+.0064)}),(.0043,{f5(zc+.00645)}),(.0043,{f5(zc+.0085)}),(.0015,{f5(zc+.0085)}),(.0015,{f5(zc+.0105)}),(0,{f5(zc+.0105)})],segs=18) | move({f5(m(x))},{y},0)',
               B(m(x)-(.0045 if s<0 else .0010),m(x)+(.0010 if s<0 else .0045),y-.013,y+.002,ZP+.0002,ZP+.0036,.0006),
               f'cyl(.0016,.026,segs=10) | rot({"-7" if s<0 else "7"},{-s*9},0) | move({f5(m(x-s*.0007))},{f5(y-.0095)},{f5(zc-.004)})')
        d.part(n,e,'chrome','Supply guide roller and slant post' if s<0 else 'Take-up guide roller and slant post','moving','transport',up(.09),(m(x),y,zc))
    d.part('guide_stops',join(*[Bc((m(s*.0345),.0285,ZP+.004),(.014,.005,.0085),.0008) for s in(-1,1)]),'zinc','Guide V-stops','electronics','transport',up(.05))
    roller=lambda k,r,z,h=.0066:f'revolve([(0,{ZP-.001}),(.0014,{ZP-.001}),(.0014,{f5(z-h-.0015)}),({r+.0012},{f5(z-h-.0015)}),({r+.0012},{f5(z-h)}),({r},{f5(z-h)}),({r},{f5(z+h)}),({r+.0012},{f5(z+h)}),({r+.0012},{f5(z+h+.0015)}),(.0014,{f5(z+h+.0015)}),(.0014,{f5(z+h+.003)}),(0,{f5(z+h+.003)})],segs=18) | move({f5(m(k[0]))},{f5(k[1])},0)'
    d.part('impedance_supply',roller(IS,.0045,Z0+.001),'chrome','Impedance roller, supply','moving','transport',up(.09)); d.part('impedance_takeup',roller(IT,.0045,Z0-.001),'chrome','Impedance roller, take-up','moving','transport',up(.09))
    def head(n,k,l,gr,toward,mt,w=.013):
        x,y,r,s=k; # body behind a rounded face of radius r centered at (x,y)
        a=math.degrees(math.atan2(toward[1]-y,toward[0]-x))
        d.part(n,add(f'cyl({r},.0145,segs=28)',Bc((-.005,0,0),(.011,w,.0145)))+f' | rot(0,0,{f5(a)}) | move({f5(m(x))},{f5(y)},{f5(Z0)})',mt,l,'electronics',gr,up(.09))
        d.part(n+'_mount',join(f'box(.016,.018,.0016) | move(-.006,0,0) | rot(0,0,{f5(a)}) | move({f5(m(x))},{f5(y)},{f5(Z0-.0082)})',f'cyl(.0022,{f5(Z0-.0085-ZP+.001)},segs=10) | move(-.008,0,0) | rot(0,0,{f5(a)}) | move({f5(m(x))},{f5(y)},{f5((Z0-.0085+ZP-.001)/2)})'),'zinc',l+' mount',follow=n)
        return a
    mid=lambda n:(lambda a:(a[0]-X0,a[1]))([sum(v)/2 for v in zip(pts[marks[n][0]],pts[marks[n][1]])])
    head('erase_head',FE,'Full erase head','heads',mid('erase_head'),'black'); a=head('ac_head',AC,'Audio and control head stack','heads',mid('ac_head'),'steel')
    d.part('ac_head_gaps',join(*[f'box(.0006,.0045,{h}) | move(.0063,0,{z}) | rot(0,0,{f5(a)}) | move({f5(m(AC[0]))},{f5(AC[1])},{f5(Z0)})' for z,h in((.0056,.0010),(.0044,.0008),(-.0058,.0009))]),'brass','Audio and control tracks',follow='ac_head')
    # tension arm
    x,y,_,_=TEN; px,py=-.088,-.030
    d.part('tension_arm',join(f'cyl(.0025,.021,segs=12) | move({f5(m(x))},{f5(y)},{f5(Z0-.0015)})',B2((m(px),py),(m(x),y),.006,ZP+.0055,ZP+.0075),C('z',(m(px),py,ZP+.0035),.004,.009,14)),'steel','Tension arm','moving','transport',up(.09),(m(px),py,ZP+.006))
    d.part('tension_spring',f'cyl(.0018,.022,axis=y,segs=8) | move({f5(m(px))},{f5(py+.016)},{f5(ZP+.0055)})','brass','Tension spring','electronics','transport',up(.09))
    # capstan, pinch
    cx,cy,cr,_=CAP; dirx=math.atan2(runs_dir()[1],runs_dir()[0]); nx,ny=-math.sin(dirx),math.cos(dirx)   # left of travel: the oxide side
    pr=.0085; pcx,pcy=cx+nx*(cr+pr+.0001),cy+ny*(cr+pr+.0001)
    d.part('capstan',C('z',(m(cx),cy,.0325),cr,.038,18),'chrome','Capstan','moving','transport',up(.09),(m(cx),cy,Z0))
    d.part('capstan_sleeve',C('z',(m(cx),cy,ZP+.003),.0055,.008,18),'brass','Capstan bearing','electronics','transport',up(.05))
    d.part('capstan_flywheel',C('z',(m(cx),cy,.0118),.021,.0055,32),'zinc','Capstan flywheel','moving','transport',up(-.05),(m(cx),cy,Z0))
    d.part('pinch_roller',cut(C('z',(m(pcx),pcy,Z0),pr,.0140,24),C('z',(m(pcx),pcy,Z0),.0024,.03,12)),'rubber','Pinch roller','moving','transport',up(.11),(m(pcx),pcy,Z0))
    apx,apy=pcx+.004,pcy+.030
    d.part('pinch_arm',join(B2((m(pcx),pcy),(m(apx),apy),.008,Z0+.0078,Z0+.0096),C('z',(m(pcx),pcy,Z0),.0023,.019,12),C('z',(m(apx),apy,(ZP+Z0+.0096)/2),.004,Z0+.0096-ZP,14)),'steel','Pinch roller arm','moving','transport',up(.11),(m(apx),apy,Z0))
    # spindles, idler
    for n,k,l in(('spindle_supply',SUP,'Supply spindle'),('spindle_takeup',TAK,'Take-up spindle')):
        e=f'revolve([(0,{ZP+.0004}),(.019,{ZP+.0004}),(.019,{ZP+.0034}),(.012,{ZP+.0034}),(.012,{ZP+.0050}),(.0062,{ZP+.0050}),(.0062,{ZP+.0170}),(.0035,{ZP+.0200}),(0,{ZP+.0200})],segs=28) | move({f5(m(k[0]))},{f5(k[1])},0)'
        d.part(n,add(e,*[f'box(.0030,.0016,.011) | move(.0068,0,{ZP+.0105}) | rot(0,0,{a}) | move({f5(m(k[0]))},{f5(k[1])},0)' for a in(0,120,240)]),'black',l,'moving','transport',up(.07),(m(k[0]),k[1],ZP))
    d.part('idler_gear',f'gear(20,module=.0012,h=.003,bore=.0025) | move({f5(m(-.0135))},{f5(YC+YREEL+.0)},{ZP+.0020})','pwhite','Reel idler','moving','transport',up(.07))
    # loading drive
    d.part('loading_motor',C('y',(m(-.066),.062,ZP+.011),.0095,.024,18),'zinc','Loading motor','electronics','transport',up(.07))
    d.part('loading_worm',join(C('y',(m(-.066),.0455,ZP+.011),.0012,.012,8),f'cyl(.0035,.008,axis=y,segs=12) | move({f5(m(-.066))},.0445,{ZP+.011})'),'brass','Loading motor pulley','moving','transport',up(.07),axis=(0,1,0))
    d.part('loading_belt',belt('z',(m(-.066),.0445,0),.0036,(m(-.046),.0445,0),.0075,.003,.0010)[:-14]+f', closed=true) | move(0,-.0445,0) | rot(90,0,0) | move(0,.0445,{ZP+.011})','belt','Loading belt','moving','transport',up(.07),axis=(0,1,0))
    d.part('loading_pulley',C('y',(m(-.046),.0445,ZP+.011),.0071,.006,20),'pwhite','Loading pulley','moving','transport',up(.07),axis=(0,1,0))
    for n,x,s in(('loading_gear_l',-.0135,-1),('loading_gear_r',.0135,1)):
        d.part(n,f'gear(18,module=.0015,h=.0025,bore=.003) | rot(0,0,{10 if s>0 else 0}) | move({f5(m(x))},.0,.0128)' if False else f'gear(18,module=.0015,h=.0025,bore=.003) | rot(0,0,{10 if s>0 else 0}) | move({f5(m(x))},.0420,{ZP+.0020})','pwhite','Loading gear','moving','transport',up(.06))
    d.part('capstan_motor',C('z',(m(.030),-.020,.0098),.012,.006,24),'black','Capstan motor','electronics','transport',up(-.05))
    d.part('capstan_belt',belt('z',(m(.030),-.020,.0142),.006,(m(cx),cy,.0142),.0214,.003,.0010),'belt','Capstan belt','moving','transport',up(-.05))
    d.part('capstan_motor_pulley',C('z',(m(.030),-.020,.0138),.0056,.0035,16),'brass','Capstan motor pulley','moving','transport',up(-.05))
    # cassette holder
    hx=.0955; hz0,hz1=ZC-.0012,ZC+.0262
    d.part('cassette_holder',cut(B(m(-hx),m(hx),-.1505,-.060,hz0+.004,hz1+.001),B(m(-hx+.001),m(hx-.001),-.2,.0,hz0-.01,hz1),B(m(-.066),m(.066),-.138,-.076,hz1-.01,hz1+.01)),'zinc','Cassette holder (lift cage)','moving','transport',up(.14))
    d.part('holder_side_plates',join(*[cut(B(m(s*.0985)-.0006,m(s*.0985)+.0006,-.149,-.052,ZP-.0004,.080),B(m(s*.0985)-.01,m(s*.0985)+.01,-.125,-.075,.036,.066)) for s in(-1,1)]),'zinc','Lift side plates','electronics','transport',up(.05))
    # electronics
    eb=up(.03); zb=.0125; G='vcr_electronics'
    d.part('main_board',B(.066,.206,-.148,.150,zb-.0016,zb),'pcb','Main board','electronics',G,eb)
    ics=[(.10,-.09,.030,.012),(.15,-.10,.036,.013),(.12,-.03,.044,.014),(.17,-.02,.014,.028),(.10,.03,.030,.010),(.16,.05,.030,.012)]
    d.part('luma_chroma_ic',Bc((.12,-.03,zb+.0025),(.044,.014,.005),.0006),'black','Luma and chroma processor','electronics',G,up(.06))
    d.part('servo_ic',Bc((.15,-.10,zb+.0025),(.036,.013,.005),.0006),'black','Servo IC','electronics',G,up(.06))
    d.part('system_ic',Bc((.105,-.095,zb+.0025),(.030,.012,.005),.0006),'black','System controller','electronics',G,up(.06))
    d.part('audio_ic',Bc((.105,.045,zb+.0025),(.026,.010,.005),.0006),'black','Audio IC','electronics','audio',up(.06))
    d.part('ccd_delay_ic',Bc((.165,-.025,zb+.0025),(.012,.022,.005),.0006),'black','Dropout and comb delay line','electronics',G,up(.06))
    d.part('crystal_burst',Bc((.090,-.050,zb+.006),(.011,.005,.012),.0006),'zinc','3.58 MHz crystal','electronics',G,up(.06))
    d.part('capacitors',join(*[C('z',(x,y,zb+h/2-.0002),r,h,10) for x,y,r,h in((.08,-.12,.004,.011),(.09,.02,.004,.011),(.13,.02,.005,.013),(.15,.03,.004,.011),(.19,-.07,.005,.014),(.19,-.05,.005,.014),(.14,-.065,.003,.008),(.19,.05,.006,.018),(.17,.09,.004,.011),(.12,.09,.004,.011),(.085,.08,.004,.011))]),'blue','Electrolytic capacitors','electronics',G,up(.06))
    d.part('trimmers',join(*[Bc((x,y,zb+.003),(.007,.007,.006),.0006) for x,y in((.13,-.005),(.145,-.005),(.16,.02),(.09,-.005))]),'orange','Trimmers','electronics',G,up(.06))
    d.part('resistors',join(*[C('x',(.078+.013*(i%9),-.128+.075*(i//9)+.004*(i%2),zb+.0018),.0013,.0075,6) for i in range(27)]),'tan','Resistors','electronics',G,up(.06))
    d.part('filter_cans',join(*[Bc((x,y,zb+.006),(.009,.009,.012),.0006) for x,y in((.18,.0),(.18,.013),(.145,.075))]),'zinc','Filter cans','electronics',G,up(.06))
    d.part('head_amp_can',B(m(-.028),m(.036),.058,.092,.030,.044,.0008),'zinc','Head preamplifier can','electronics','heads',up(.10))
    d.part('head_amp_posts',join(*[C('z',(m(x),y,.018),.002,.0245,8) for x in(-.024,.032) for y in(.062,.088)]),'brass','Preamplifier posts',follow='head_amp_can')
    d.part('head_cable',f'tube(spline({[(f5(m(.004)),.060,.037),(f5(m(.004)),.048,.026),(f5(m(.004)),.034,.0195)]},6), r=.0018, segs=6)','gray','Head cable','electronics','heads',up(.08))
    psx=(-.209,-.147); 
    d.part('psu_board',B(psx[0],psx[1],-.03,.150,zb-.0016,zb),'pcb','Power supply board','electronics','supply',(-.06,0,.03))
    d.part('psu_can',cut(B(psx[0]+.001,psx[1]-.001,.02,.148,zb,.066,.001),B(psx[0]+.002,psx[1]-.002,.021,.147,zb-.01,.065),slots3([-.198+.008*i for i in range(6)],.085,.066,(.003,.09,.01)),C('y',(-.18,.148,.03),.005,.02,12)),'zinc','Power supply shield can','lid','supply',(-.06,0,.13))
    d.part('psu_transformer',add(Bc((-.178,.085,zb+.017),(.034,.032,.030),.002),Bc((-.178,.085,zb+.018),(.040,.014,.036),.001)),'ferrite','Switching transformer','electronics','supply',(-.06,0,.05))
    d.part('psu_filter_cap',C('z',(-.178,.045,zb+.0165),.012,.033,20),'black','Mains filter capacitor','electronics','supply',(-.06,0,.05))
    d.part('psu_heatsink',B(-.206,-.152,.118,.121,zb-.0002,.055),'alu','Power supply heat sink','electronics','supply',(-.06,0,.05))
    d.part('psu_output_caps',join(*[C('z',(x,y,zb+.009),.005,.0185,12) for x in(-.19,-.17) for y in(-.015,.004)]),'blue','Output capacitors','electronics','supply',(-.06,0,.05))
    d.part('tuner_can',B(-.138,-.068,.106,yr-.0015,.028,.064,.001),'zinc','Tuner and modulator can','electronics','tuner',(0,.08,.12))
    d.part('tuner_board',B(-.140,.060,.100,.160,zb-.0016,zb),'pcb','Tuner and IF board','electronics','tuner',(0,.08,.03))
    d.part('tuner_posts',join(*[B(x-.002,x+.002,y-.002,y+.002,zb-.0002,.0285) for x in(-.132,-.074) for y in(.112,.150)]),'zinc','Tuner can legs',follow='tuner_can')
    d.part('if_block',B(-.05,.02,.112,.148,zb-.0002,.034,.001),'zinc','IF and hi-fi module','electronics','tuner',(0,.08,.07))
    # tape ribbon between the reels
    hw=.00635; rows=[[(f5(x),f5(y),f5(z-hw)) for x,y,z in pts],[(f5(x),f5(y),f5(z+hw)) for x,y,z in pts]]
    d.part('tape_loaded',f'sheet(rows={rows},t=.00012)','tape','Tape (loaded path)','tape','tape',up(.09))
    L=0; s=[0]
    for a,b in zip(pts,pts[1:]): L+=math.dist(a,b); s.append(f5(L))
    d.extra['_tape_path']=dict(points=[g(p) for p in pts],arc_length=s,contacts={k:v for k,v in marks.items()},tape_width=.01265,note='Centerline, supply to take-up. contacts are first and last point index on each element.')
    mm=[ZP+.001]
    gp={}
    for n,sg,k in(('guide_supply',-1,GS),('guide_takeup',1,GT)):
        z=pts[marks[n][0]][2]; tr=guide_track(sg)
        gp[n]=dict(start=g((m(tr[0][0]),tr[0][1],z)),end=g((m(k[0]),k[1],z)),points=[g((m(a),b,z)) for a,b in tr],offset_start=[f5(v) for v in [tr[0][0]-k[0],0,-(tr[0][1]-k[1])]])
    d.extra['_guide_paths']=gp
    d.extra['_drum']=dict(center=g(dc),axis=[f5(v) for v in g(ax)],radius=RD,wrap_degrees=WRAP,helix_angle_degrees=LEAD,tilt_degrees=TILT,helix_climb=f5(climb),rotation='counterclockwise seen from above (positive about axis)',head_angles_degrees=dict(head_a=0,head_b=180,head_a2=8,head_b2=188))
    d.extra['_reels']=dict(supply=dict(center=g((m(SUP[0]),SUP[1],Z0)),pack_radius=SUP[2]),takeup=dict(center=g((m(TAK[0]),TAK[1],Z0)),pack_radius=TAK[2]),hub_radius=.013,max_pack_radius=.0425,play_rotation='clockwise seen from above (negative about +Y)')
    d.extra['_cassette_slot']=dict(center=g((X0,yf,(slot[2]+slot[3])/2)),width=f5(slot[1]-slot[0]),height=f5(slot[3]-slot[2]))
    d.extra['_capstan']=dict(center=g((m(cx),cy,Z0)),radius=cr,pinch_center=g((m(pcx),pcy,Z0)),pinch_radius=pr,pinch_open_offset=g((nx*.006,ny*.006,0)))
    return d
def runs_dir():
    a=tangent(AC,CAP)[2]; b=tangent(CAP,CR)[2]; return (math.cos((a+b)/2),math.sin((a+b)/2))
def slots3(xs,y,z,s): return f'box({s[0]},{s[1]},{s[2]},at={[(f5(x),f5(y),f5(z)) for x in xs]})'
def B2(p,q,w,z0,z1):
    L=math.dist(p,q)+w; a=math.degrees(math.atan2(q[1]-p[1],q[0]-p[0]))
    return f'box({f5(L)},{w},{f5(z1-z0)}) | rot(0,0,{f5(a)}) | move({f5((p[0]+q[0])/2)},{f5((p[1]+q[1])/2)},{f5((z0+z1)/2)})'

def cassette():
    d=Dev('cassette'); W,D,H=.187,.103,.025; hx,hy=W/2,D/2; zs=.0125; t=.0018
    dm=hy-.0095          # the door occupies y dm..hy
    mouth=[B(-.0815,.0815,hy-.028,hy+.01,-.01,.03)]
    # lower shell: tray with the mouth cut out where guides reach behind the tape
    prof=[(-hx,-hy),(hx,-hy),(hx,dm),(.0885,dm),(.0885,hy-.002),(.0765,hy-.002),(.0765,hy-.0225),(.0165,hy-.0225),(.0165,hy-.013),(-.0165,hy-.013),(-.0165,hy-.0225),(-.0765,hy-.0225),(-.0765,hy-.002),(-.0885,hy-.002),(-.0885,dm),(-hx,dm)]
    ins=lambda o:[(f5(x-o*sx),f5(y-o*sy)) for (x,y),(sx,sy) in zip(prof,[(-1,-1),(1,-1),(1,1),(1,1),(1,1),(-1,1),(-1,1),(1,1),(1,1),(-1,1),(-1,1),(1,1),(1,1),(-1,1),(-1,1),(-1,1)])]
    # corner signs for a uniform inward offset at the mouth (reflex corners)
    P1=[(-hx+t,-hy+t),(hx-t,-hy+t),(hx-t,dm-t),(.0885-t,dm-t),(.0885-t,hy-.002-t),(.0765+t,hy-.002-t),(.0765+t,hy-.0225-t),(.0165-t,hy-.0225-t),(.0165-t,hy-.013-t),(-.0165+t,hy-.013-t),(-.0165+t,hy-.0225-t),(-.0765-t,hy-.0225-t),(-.0765-t,hy-.002-t),(-.0885+t,hy-.002-t),(-.0885+t,dm-t),(-hx+t,dm-t)]
    q=lambda L:[(f5(a),f5(b)) for a,b in L]
    holes=[C('z',(s*REEL,YREEL,0),.0165,.02,28) for s in(-1,1)]
    low=cut(f'extrude2d({q(prof)},z0=0,z1={zs-.0001})',f'extrude2d({q(P1)},z0={t},z1=.03)',*holes,C('z',(0,YREEL-.0,0),.0035,.02,12),*[B(s*.0835-.0062,s*.0835+.0062,hy-.0075,hy+.01,.0062,.03) for s in(-1,1)])
    d.part('shell_lower',low,'black','Lower shell','shell','cabinet',(0,0,-.05))
    upc=cut(f'extrude2d({q(prof)},z0={zs},z1={H}) | add({B(-hx+.0005,hx-.0005,hy-.0250,dm,H-t-.0003,H-.00005)})',f'extrude2d({q(P1)},z0=0,z1={H-t-.0005})',*[B(s*.0475-.0215,s*.0475+.0215,-.030,.018,H-.004,H+.01) for s in(-1,1)],B(-.0185,.0185,-.032,.020,H-.0006,H+.01),*[B(s*.0835-.0062,s*.0835+.0062,hy-.0075,hy+.01,-.01,.0189) for s in(-1,1)],
        *[Bc((s*(hx),-.02+.006*i,H-.004),(.002,.0025,.012)) for s in(-1,1) for i in range(6)])
    d.part('shell_upper',upc,'black','Upper shell','lid','cabinet',(0,0,.07))
    d.part('window_l',B(-.0688,-.0262,-.0298,.0178,H-.0014,H-.0002),'clear','Window, supply','shell','cabinet',(0,0,.09)); d.part('window_r',B(.0262,.0688,-.0298,.0178,H-.0014,H-.0002),'clear','Window, take-up','shell','cabinet',(0,0,.09))
    d.part('label_top',B(-.018,.018,-.0315,.0195,H-.0007,H-.0002),'label','Face label',follow='shell_upper')
    d.part('label_spine',B(-.073,.073,-hy-.0002,-hy+.0002,.0035,.0215),'label','Spine label',follow='shell_upper')
    d.part('label_stripe',B(-.073,.073,-hy-.0004,-hy+.0001,.0035,.0062),'red','Label stripe',follow='shell_upper')
    d.part('label_text',txt('T-120  TEST TAPE',.0075,(0,-hy-.0001,.0135),.0003),'charcoal2','Label text',follow='shell_upper')
    # door: L section, hinged at the side arms near the top front
    x=hx-.0002; zd=.0004
    pr=[(dm+.0002,H-.0012),(dm+.0002,H),(hy-.0012,H),(hy,H-.0012),(hy,.0006),(hy-.0013,.0006),(hy-.0013,H-.0014)]
    e=f'extrude2d({q(pr)},h={2*x}) | rot(90,0,90) | move({-x},0,0)'
    d.part('door',join(e,*[B(s*(hx-.0009)-.0007,s*(hx-.0009)+.0007,dm+.0002,hy-.0004,.002,H-.0006) for s in(-1,1)]),'black','Tape door','lid','cabinet',(0,.05,.03),(0,dm+.003,H-.0055),(1,0,0))
    d.part('door_latch',B(hx-.0004,hx+.0004,dm-.012,dm-.002,.009,.013),'gray','Door release','button','cabinet',(.03,0,0))
    # reels
    for n,s,l in(('reel_supply',-1,'Supply reel'),('reel_takeup',1,'Take-up reel')):
        c=(s*REEL,YREEL,0); ex=(0,0,.03); z0,z1=.0042,.0212
        mv=f' | move({f5(c[0])},{c[1]},0)'
        h=f'revolve([(.0095,{z0-.0006}),(.0150,{z0-.0006}),(.0150,{z0}),(.0430,{z0}),(.0430,{z0+.0014}),(.0130,{z0+.0014}),(.0130,{z1-.0014}),(.0095,{z1-.0014}),(.0095,{z0-.0006})],segs=40)'
        d.part(n,join(h,*[f'box(.0032,.0020,.0150) | move(.0084,0,.0100) | rot(0,0,{60*i})' for i in range(6)])+mv,'pwhite',l+' hub and lower flange','moving','tape',ex,c,(0,0,1))
        d.part(n+'_flange',f'pipe(.0430,.0096,.0012,segs=40) | move(0,0,{z1-.0007})'+mv,'clear',l+' upper flange',follow=n)
        r=.036 if s<0 else .021
        d.part('pack_'+('supply' if s<0 else 'takeup'),f'pipe({r},.0131,.01265,segs=40) | move(0,0,{zs})'+mv,'tape',('Supply' if s<0 else 'Take-up')+' tape pack','tape','tape',ex,c,(0,0,1))
    d.part('corner_rollers',join(*[Pi('z',(s*.082,.0435,zs),.0031,.0012,.0150,14) for s in(-1,1)]),'pwhite','Corner guide rollers','moving','tape',(0,.02,.02))
    d.part('reel_springs',join(*[B(s*REEL-.018,s*REEL+.018,YREEL-.002,YREEL+.002,H-.0024,H-.0019) for s in(-1,1)]),'steel','Reel springs',follow='shell_upper')
    yt=.0435+.0032
    d.part('tape_mouth',B(-.082,.082,yt,yt+.00012,zs-.00632,zs+.00632),'tape','Tape across the mouth (unloaded)','tape','tape',(0,.03,0))
    wait=(X0,-.165-.051-.07,.0535); ins_=(X0,YC,.0535); seat=(X0,YC,ZC)
    d.extra['_poses']=dict(note='Translations for the cassette root in vcr.glb coordinates; no rotation. Slide waiting to inserted along -Z, then lower to seated.',waiting=g(wait),inserted=g(ins_),seated=g(seat))
    return d
R={'vcr':(vcr,[((-.35,-.62,.36),(0,-.01,.04),34,()),((-.10,-.30,.50),(-.03,-.0,.03),34,('top_cover','cassette_holder','psu_can','back_plate')),((.30,.62,.30),(0,.05,.04),34,()),((-.045,-.10,.32),(-.045,-.0301,.03),36,('top_cover','cassette_holder','psu_can','back_plate'))]),
 'cassette':(cassette,[((-.14,-.24,.17),(0,0,.01),36,()),((-.08,.20,.20),(0,0,.01),36,('shell_upper','window','label','reel_springs'))])}
