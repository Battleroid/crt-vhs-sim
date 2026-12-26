from lib import *
import math
def bench():
    d=Dev('bench'); O=(0,0,0)
    def p(n,e,m,l=None,kind='prop',group='interference',pivot=O,axis=(0,0,1),**k): d.part(n,e,m,l,kind,group,(0,0,0),pivot,axis,**k)
    f=lambda n,e,m,of,l=None: d.part(n,e,m,l,follow=of)
    rv=lambda pts,seg=24:f'revolve({[(f5(a),f5(b)) for a,b in pts]},segs={seg})'
    mv=lambda e,x,y,z:f'{e} | move({f5(x)},{f5(y)},{f5(z)})'
    # table
    p('table',B(-.9,.9,-.4,.4,-.036,0,.004,2),'wood','Workbench top','prop','cabinet')
    f('table_mat',B(-.62,.62,-.36,.30,-.0002,.0012),'rubber','table','Bench mat')
    f('table_frame',join(*[B(x-.025,x+.025,y-.025,y+.025,-.88,-.0355,.002) for x in(-.83,.83) for y in(-.33,.33)],B(-.82,.82,.315,.345,-.13,-.0355),*[B(x-.015,x+.015,-.32,.32,-.13,-.0355) for x in(-.83,.83)],B(-.82,.82,.315,.345,-.70,-.65)),'gray','table','Bench frame')
    # rabbit ears
    A='antenna'; hp=(.018,0,.046)
    p('rabbit_ears_base',rv([(0,0),(.062,0),(.062,.006),(.052,.018),(.030,.034),(.026,.040),(0,.040)],32),'black','Rabbit ears base','prop',A)
    f('rabbit_ears_dial',join(mv(rv([(0,0),(.014,0),(.012,.010),(0,.010)],18)+' | rot(75,0,0)',0,-.043,.020)),'silver','rabbit_ears_base','Fine tuning dial')
    f('rabbit_ears_lead',wire([(0,.055,.006),(.01,.10,.004),(.05,.13,.003),(.10,.12,.003)],.0025,6),'rubber','rabbit_ears_base','Twin lead')
    for s,n,l in((-1,'l','left'),(1,'r','right')):
        a=math.radians(32)*s; q=lambda t:(f5(s*hp[0]+math.sin(a)*t),0,f5(hp[2]+math.cos(a)*t))
        p('rabbit_ear_'+n,join(f'sphere(.0095,segs=14) | move{(s*hp[0],0,hp[2])}',*[f'tube([{q(u)},{q(v)}],r={r},segs=8)' for u,v,r in((0,.22,.0032),(.215,.42,.0025),(.415,.62,.0018))],f'sphere(.004,segs=10) | move{q(.622)}'),'chrome',f'Rabbit ear, {l}','moving',A,(s*hp[0],0,hp[2]),(0,-1,0))
    # yagi on a stand; it points toward -Y
    ys=[(.30,.34),(.20,.30),(.08,.27),(-.04,.26),(-.16,.255),(-.28,.25),(-.38,.245)]
    p('yagi',join(B(-.0075,.0075,-.40,.33,.4925,.5075),*[C('x',(0,y,.511),.004,w,8) for y,w in ys if y!=.20],*[C('z',(0,.33,z),.0045,.24,8) for z in(.5,)],*[C('x',(0,.33,z),.004,.34,8) for z in(.40,.60)]),'alu','UHF yagi antenna','prop',A)
    f('yagi_dipole',join(C('x',(0,.20,.500),.004,.29,8),C('x',(0,.20,.535),.004,.29,8),*[C('z',(s*.145,.20,.5175),.004,.043,8) for s in(-1,1)]),'alu','yagi','Folded dipole')
    f('yagi_balun',B(-.02,.02,.182,.218,.468,.493,.003),'black','yagi','Balun box')
    f('yagi_mast',join(C('z',(0,.06,.25),.011,.50,14),mv(rv([(0,0),(.13,0),(.13,.008),(.03,.016),(.018,.035),(0,.035)],32),0,.06,0)),'gray','yagi','Mast and stand')
    # magnets
    p('magnet_bar',B(-.025,0,-.006,.006,0,.010,.0008),'red','Bar magnet (north half)'); f('magnet_bar_south',B(0,.025,-.006,.006,0,.010,.0008),'silver','magnet_bar','South half')
    p('magnet_ring','pipe(.036,.016,.012,segs=36) | bevel(all,.001) | move(0,0,.006)','ferrite','Ring magnet')
    # degaussing wand: coil lies flat, handle toward -Y
    p('degauss_wand',f'torus(.085,.011,segs=36,rings=10) | move(0,0,.013)','charcoal','Degaussing coil wand')
    f('degauss_wand_handle',join(C('y',(0,-.155,.015),.0145,.13,16)+' | bevel(all,.003)',B(-.02,.02,-.105,-.088,.004,.026,.003)),'charcoal2','degauss_wand','Handle')
    f('degauss_wand_button',B(-.006,.006,-.135,-.115,.026,.0325,.001),'red','degauss_wand','Push button')
    f('degauss_wand_cord',wire([(0,-.215,.014),(.01,-.25,.008),(.06,-.28,.004),(.14,-.27,.004)],.0032,6),'rubber','degauss_wand','Cord')
    # bookshelf speaker with an unshielded magnet
    p('speaker_unshielded',cut(B(-.075,.075,-.09,.09,0,.24,.002),C('y',(0,-.09,.085),.0535,.030,32),C('y',(0,-.09,.185),.027,.022,28)),'walnut','Unshielded speaker','prop','interference')
    f('speaker_unshielded_surround',join(mv(rv([(.047,0),(.0545,0),(.0545,-.003),(.047,-.006),(.047,0)],32)+' | rot(90,0,0)',0,-.0885,.085),mv(rv([(.012,-.004),(.0275,0),(.0275,-.004),(.012,-.0045),(.012,-.004)],28)+' | rot(90,0,0)',0,-.0885,.185)),'rubber','speaker_unshielded','Surrounds')
    f('speaker_unshielded_cone',join(mv(rv([(0,-.0050),(.016,-.0048),(.0475,-.0010),(.0475,-.0055),(0,-.0055)],32)+' | rot(90,0,0)',0,-.0875,.085),f'sphere(.016,segs=20) | scale(1,.35,1) | move(0,-.0850,.085)',f'sphere(.0125,segs=16) | scale(1,.5,1) | move(0,-.0860,.185)'),'gray','speaker_unshielded','Cones')
    # GSM phone lying on its back; top toward +Y
    p('phone_gsm',B(-.024,.024,-.070,.070,0,.023,.005,3),'charcoal','GSM candy bar phone')
    f('phone_gsm_screen',B(-.0165,.0165,.022,.047,.0222,.0236,.0005),'green','phone_gsm','Phone display')
    f('phone_gsm_keys',join(B(-.010,.010,.006,.014,.0225,.0248,.001),*[B(-.018+.0128*i,-.0076+.0128*i,-.012-.0125*j,-.004-.0125*j,.0225,.0245,.001) for i in range(3) for j in range(4)]),'silver','phone_gsm','Phone keys')
    f('phone_gsm_antenna',C('y',(.015,.080,.012),.0045,.030,12)+' | bevel(all,.001)','black','phone_gsm','Stub antenna')
    # drill standing on its battery, chuck toward -Y
    p('drill',join(C('y',(0,.005,.175),.031,.15,24)+' | bevel(all,.005)',f'box(.036,.045,.13) | bevel(vertical,.012,segs=3) | rot(-12,0,0) | move(0,.045,.10)'),'yellow','Drill (brush motor)')
    f('drill_battery',B(-.036,.036,-.005,.105,0,.045,.005),'charcoal2','drill','Battery')
    f('drill_collar',C('y',(0,-.083,.175),.026,.032,24)+' | bevel(all,.003)','charcoal','drill','Clutch collar')
    d.part('drill_chuck',join(mv(rv([(0,0),(.019,0),(.021,.004),(.021,.028),(.010,.044),(0,.044)],18)+' | rot(90,0,0)',0,-.098,.175),C('y',(0,-.175,.175),.003,.075,8)),'steel','Chuck and bit','moving','interference',(0,0,0),(0,-.1,.175),(0,-1,0))
    f('drill_trigger',B(-.007,.007,.006,.022,.115,.142,.003),'red','drill','Trigger')
    f('drill_vents',join(*[B(s*.0305-.0012,s*.0305+.0012,.045+.007*i,.0485+.007*i,.165,.185) for s in(-1,1) for i in range(4)]),'black','drill','Motor vents')
    # lamp dimmer box
    p('dimmer',B(-.040,.040,-.035,.035,0,.038,.004,2),'pwhite','Triac lamp dimmer')
    d.part('dimmer_knob',mv(cut(rv([(0,0),(.018,0),(.0155,.014),(0,.014)],24),B(-.001,.001,.006,.02,.0128,.02)),0,0,.0375),'beige','Dimmer knob','knob','interference',(0,0,0),(0,0,.038),(0,0,1))
    f('dimmer_cord',wire([(0,.034,.012),(0,.07,.006),(-.05,.12,.004),(-.12,.13,.004)],.0032,6),'rubber','dimmer','Dimmer cord')
    # desk lamp
    p('lamp_desk',rv([(0,0),(.085,0),(.085,.012),(.075,.020),(.016,.024),(.012,.045),(0,.045)],36),'charcoal','Desk lamp base')
    e1=(0,.10,.27); e2=(0,-.10,.42)
    d.part('lamp_desk_arm',join(*[f'tube([({x},0,.040),({x},{e1[1]},{e1[2]})],r=.0045,segs=8)' for x in(-.010,.010)],*[f'tube([({x},{e1[1]},{e1[2]}),({x},{e2[1]},{e2[2]})],r=.0045,segs=8)' for x in(-.010,.010)],*[C('x',q,.010,.034,14) for q in((0,0,.040),e1,e2)]),'steel','Desk lamp arm','moving','interference',(0,0,0),(0,0,.04),(0,0,1))
    hd=lambda e:e+f' | rot(-25,0,0) | move(0,-.125,.415)'
    d.part('lamp_desk_head',hd(rv([(.069,-.085),(.072,-.085),(.060,-.030),(.026,.004),(.022,.030),(0,.030),(0,.027),(.019,.027),(.023,.002),(.057,-.032),(.069,-.085)],32)),'charcoal','Desk lamp head','moving','interference',(0,0,0),e2,(1,0,0))
    f('lamp_desk_bulb',hd(rv([(0,-.070),(.016,-.064),(.024,-.046),(.018,-.026),(.012,-.012),(.012,.028),(0,.028)],20)),'pwhite','lamp_desk_head','Lamp bulb')
    # CB radio
    p('cb_radio',B(-.080,.080,-.085,.085,.004,.058,.002),'charcoal','CB radio')
    f('cb_radio_face',B(-.078,.078,-.088,-.0845,.006,.056,.001),'silver','cb_radio','CB front plate')
    f('cb_radio_display',join(B(-.012,.018,-.0888,-.0875,.030,.046),B(-.068,-.030,-.0888,-.0875,.030,.048)),'glass_dark','cb_radio','Channel display and meter')
    f('cb_radio_knobs',join(*[mv(rv([(0,0),(r,0),(r*.88,.013),(0,.013)],18)+' | rot(90,0,0)',x,-.0875,z) for x,z,r in((.050,.034,.014),(-.055,.017,.007),(-.030,.017,.007),(-.005,.017,.007))]),'black','cb_radio','CB knobs')
    f('cb_radio_mic',join(B(.105,.155,-.085,-.015,0,.028,.006),wire([(.075,-.075,.015),(.085,-.12,.006),(.12,-.13,.006),(.13,-.09,.010),(.13,-.084,.012)],.003,6)),'black','cb_radio','Microphone and cord')
    f('cb_radio_feet',join(*[C('z',(sx*.06,sy*.06,.0022),.007,.0044,10) for sx in(-1,1) for sy in(-1,1)]),'rubber','cb_radio','CB feet')
    # microwave
    mw=cut(B(-.225,.225,-.165,.165,.010,.260,.004),B(-.213,.090,-.18,.120,.026,.244),slots3(.231,[.02+.012*i for i in range(9)],.17,(.03,.004,.07)))
    p('microwave',mw,'pwhite','Microwave oven')
    d.part('microwave_door',cut(B(-.222,.104,-.182,-.1655,.013,.257,.003),B(-.180,.050,-.2,-.1,.055,.215)),'charcoal2','Microwave door','lid','interference',(0,0,0),(-.222,-.166,.135),(0,0,1))
    f('microwave_window',B(-.182,.052,-.176,-.172,.053,.217),'glass_dark','microwave_door','Door mesh window'); f('microwave_handle',join(B(.076,.088,-.205,-.197,.05,.22,.003),*[B(.078,.086,-.199,-.181,z-.006,z+.006) for z in(.065,.205)]),'silver','microwave_door','Door handle')
    f('microwave_panel',B(.108,.221,-.1685,-.1645,.016,.254,.001),'charcoal2','microwave','Control panel'); f('microwave_display',B(.120,.209,-.1695,-.168,.215,.243),'glass_dark','microwave','Clock display')
    f('microwave_keys',join(*[B(.122+.030*i,.146+.030*i,-.1705,-.168,.050+.026*j,.070+.026*j,.0008) for i in range(3) for j in range(6)]),'silver','microwave','Microwave keys')
    f('microwave_plate',f'cyl(.13,.006,segs=36) | move(-.062,-.025,.034)','glass','microwave','Turntable'); f('microwave_feet',join(*[C('z',(sx*.18,sy*.12,.0055),.012,.011,12) for sx in(-1,1) for sy in(-1,1)]),'rubber','microwave','Microwave feet')
    # plugs: origin on the jack's mating plane, pointing -Y (glTF +Z)
    tail=lambda r,y:f'tube([(0,{y},0),(0,{y+.05},0)],r={r},segs=10)'
    for c,m,gr in(('yellow','yellow','cable'),('white','pwhite','audio'),('red','red','audio')):
        n='rca_plug_'+c
        p(n,mv(rv([(.0043,-.003),(.0052,-.003),(.0052,.006),(.0062,.007),(.0062,.022),(.0040,.030),(.0030,.040),(0,.040),(0,.004),(.0043,.004),(.0043,-.003)],20)+' | rot(-90,0,0)',0,0,0),m,f'RCA plug, {c}','plug',gr,O,(0,-1,0))
        f(n+'_pin',f'tube([(0,.006,0),(0,-.0075,0),(0,-.0085,0)],r=[.0012,.0012,.0006],segs=10)','gold',n,'Center pin'); f(n+'_cable',tail(.0024,.0395),'rubber',n,'Cable stub')
    p('svideo_plug',join(rv([(.0042,-.0065),(.0047,-.0065),(.0047,.002),(0,.002),(0,.0005),(.0042,.0005),(.0042,-.0065)],22)+' | rot(-90,0,0)',*[C('y',(a,-.002,b),.0005,.007,6) for a,b in((-.0025,.0015),(.0025,.0015),(-.0016,-.002),(.0016,-.002))]),'zinc','S-Video plug','plug','cable',O,(0,-1,0))
    f('svideo_plug_grip',rv([(0,.001),(.0072,.001),(.0072,.018),(.0045,.024),(.0035,.034),(0,.034)],22)+' | rot(-90,0,0)','black','svideo_plug','Grip'); f('svideo_plug_cable',tail(.0028,.0335),'rubber','svideo_plug','Cable stub')
    p('f_plug',join(cut(f'cyl(.0066,.009,axis=y,segs=6) | move(0,-.0015,0)',C('y',(0,-.003,0),.0049,.008,20)),C('y',(0,.010,0),.0042,.014,18),C('y',(0,-.005,0),.0006,.018,6)),'zinc','F plug (75 ohm coax)','plug','antenna',O,(0,-1,0)); f('f_plug_cable',tail(.0034,.0165),'black','f_plug','Coax stub')
    # hand tools lie along Y, tip toward -Y
    p('screwdriver',mv(rv([(0,0),(.010,0),(.014,.006),(.014,.030),(.010,.075),(.013,.088),(.009,.100),(0,.100)],8)+' | rot(-90,0,0)',0,.0,.0140),'red','Screwdriver')
    f('screwdriver_shaft',join(C('y',(0,-.055,.0140),.003,.115,10),B(-.0032,.0032,-.120,-.110,.0133,.0147)),'steel','screwdriver','Blade')
    p('cleaning_swab',C('y',(0,.0,.004),.0013,.14,8),'pwhite','Cleaning swab','prop','heads')
    f('cleaning_swab_tip',f'sphere(.0038,segs=12) | scale(1,2,.95) | move(0,-.072,.004)','ceramic','cleaning_swab','Chamois tip')
    d.extra['_note']='Every prop is modeled around its own origin (its resting point), so they overlap in this file. Move each with its `with` children.'
    return d
def slots3(x,ys,z,s): return f'box({s[0]},{s[1]},{s[2]},at={[(f5(x),f5(y),f5(z)) for y in ys]})'
R={'bench':(bench,[])}
