# driver's eye (x right, y up, z back), first and last station of the cabin, height of the axis the cabin is unrolled about
C={
 'kestrel':dict(eye=(-.37,1.205,.10),z=(-1.22,1.25),ax=0.95,style='rally'),
 'vulcan':dict(eye=(-.38,1.195,.33),z=(-.98,1.15),ax=0.99,style='muscle'),
 'sovereign':dict(eye=(-.37,1.20,.02),z=(-1.28,1.55),ax=0.94,style='luxury'),
 'gaplan':dict(eye=(-.384,1.575,-.07),z=(-1.52,.97),ax=1.28,style='truck'),
 'toygar':dict(eye=(-.36,1.085,.40),z=(-.90,1.0),ax=0.86,style='tuner'),
 'alabay':dict(eye=(-.409,1.83,-.50),z=(-2.40,1.30),ax=1.48,style='ev_off',cap=True),
 'meltem':dict(eye=(-.36,1.055,.27),z=(-.84,.88),ax=0.86,style='ev'),
 'nocturne':dict(eye=(-.38,1.225,.06),z=(-1.20,1.45),ax=0.94,style='ev_dark'),
 'falcone':dict(eye=(-.368,.935,.48),z=(-.72,1.12),ax=0.735,style='super'),
 'vesper':dict(eye=(0.,.965,-.16),z=(-1.46,1.0),ax=0.84,style='hyper'),
 'basilisk':dict(eye=(-.25,.865,.06),z=(-1.34,.62),ax=0.68,style='super2'),
 'solaris':dict(eye=(-.30,.975,-.02),z=(-1.28,.72),ax=0.69,style='proto'),
 'akhal':dict(eye=(-.35,.985,.02),z=(-1.42,.80),ax=0.67,style='hyper2'),
 'samum':dict(eye=(-.30,.965,-.18),z=(-1.42,.55),ax=0.73,style='proto2'),
}
GL=('glass','glass_clear','glass_dark','glass_t','glass_smoke','glass_red')
# colours are linear light
K=lambda *a:tuple(a)
BLK=K(.016,.016,.018); ANT=K(.032,.033,.036); GRY=K(.075,.078,.082); LGT=K(.30,.295,.28); CRM=K(.46,.40,.31); TAN=K(.235,.115,.050); COG=K(.150,.062,.026); RED=K(.20,.012,.010); BRG=K(.075,.012,.016); NVY=K(.016,.026,.060); OLV=K(.070,.076,.050); SND=K(.33,.235,.140); WHT=K(.52,.51,.49); BLU=K(.02,.09,.30); ORG=K(.55,.13,.012); YEL=K(.62,.42,.03); SIL=K(.55,.56,.57); CHR=K(.80,.80,.80); COP=K(.66,.34,.20); GLD=K(.72,.52,.24); CF=K(.060,.060,.064)
S={
 'rally':dict(top=ANT,low=BLK,ins=ANT,seat=BLK,thr=RED,strip='carbon',wheel='d3',rim='suede',clu='twin',scr='tablet',vent='round',lever='seq',seatk='bucket',amb=(1,.08,.04)),
 'muscle':dict(top=BLK,low=COG,ins=COG,seat=COG,thr=SND,strip='brushed',wheel='classic',rim='leather',clu='retro',scr='inset',vent='round',lever='hball',seatk='comfort',amb=(1,.5,.2)),
 'luxury':dict(top=BRG,low=CRM,ins=CRM,seat=CRM,thr=CRM,strip='wood',wheel='four',rim='leather',clu='wide',scr='wide',vent='slat',lever='rotary',seatk='comfort',amb=(1,.72,.4)),
 'truck':dict(top=ANT,low=TAN,ins=BLK,seat=TAN,thr=SND,strip='brushed',wheel='four',rim='leather',clu='twin',scr='portrait',vent='slat',lever='thandle',seatk='comfort',amb=(.9,.9,1)),
 'tuner':dict(top=BLK,low=BLK,ins=ANT,seat=ANT,thr=K(.20,.05,.42),strip='carbon',wheel='d3',rim='suede',clu='triple',scr='inset',vent='round',lever='hball',seatk='bucket',aux=1,amb=(.5,.1,1)),
 'ev_off':dict(top=GRY,low=OLV,ins=OLV,seat=OLV,thr=ORG,strip='brushed',wheel='two',rim='leather',clu='slab',scr='land',vent='line',lever='none',seatk='comfort',amb=(.6,1,.5)),
 'ev':dict(top=ANT,low=WHT,ins=WHT,seat=WHT,thr=GRY,strip='wood',wheel='two',rim='leather',clu='slab',scr='land',vent='line',lever='none',seatk='comfort',amb=(.3,.8,1)),
 'ev_dark':dict(top=BLK,low=BLK,ins=NVY,seat=NVY,thr=BLU,strip='gloss',wheel='yoke',rim='suede',clu='pano',scr='pano',vent='line',lever='none',seatk='bucket',amb=(.1,.3,1)),
 'super':dict(top=BLK,low=BLK,ins=RED,seat=RED,thr=RED,strip='carbon',wheel='d3b',rim='carbon',clu='tach',scr='small',vent='round',lever='toggle',seatk='bucket',amb=(1,.1,.05)),
 'hyper':dict(top=BLK,low=NVY,ins=NVY,seat=NVY,thr=COP,strip='carbon',wheel='d3',rim='leather',clu='triple',scr='small',vent='round',lever='toggle',seatk='bucket',metal=COP,amb=(1,.6,.3)),
 'super2':dict(top=ANT,low=BLK,ins=BLK,seat=BLK,thr=ORG,strip='carbon',wheel='d3b',rim='suede',clu='wide',scr='portrait',vent='hex',lever='toggle',seatk='bucket',amb=(1,.35,.05)),
 'proto':dict(top=BLK,low=BLK,ins=ANT,seat=ANT,thr=YEL,strip='carbon',wheel='yoke',rim='suede',clu='race',scr='small',vent='hex',lever='toggle',seatk='bucket',amb=(1,.8,.1)),
 'hyper2':dict(top=BLK,low=SND,ins=SND,seat=SND,thr=GLD,strip='carbon',wheel='d3',rim='leather',clu='triple',scr='portrait',vent='round',lever='toggle',seatk='bucket',metal=GLD,amb=(1,.75,.35)),
 'proto2':dict(top=BLK,low=BLK,ins=BLU,seat=ANT,thr=BLU,strip='carbon',wheel='yoke',rim='suede',clu='race',scr='small',vent='hex',lever='toggle',seatk='bucket',amb=(.1,.45,1)),
}
# pillars for cars whose whole roof is one piece of glass: (z, angle) pairs, width
RIBS={'nocturne':[((-1.07,6),(-.78,16),.055),((-.78,16),(-.42,31),.055),((-.42,31),(0,38),.055),((0,38),(.5,38),.055),((.5,38),(1.0,32),.055),((1.0,32),(1.43,26),.055)],'meltem':[((-.60,5),(-.07,37),.06)],'akhal':[((-1.40,11),(-.45,27),.075),((-.45,27),(.85,27),.06)],'solaris':[((-1.24,15),(-.42,30),.07),((-.42,30),(.75,34),.06),((-.42,30),(-.42,150),.09)],'samum':[((-1.40,15),(-.62,30),.07),((-.62,30),(.60,34),.06),((-.62,30),(-.62,150),.09)]}
ROOF=('akhal','solaris','samum')
