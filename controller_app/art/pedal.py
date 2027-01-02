import bpy,math,random,sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; C=bpy.context.collection
def mat(n,col,me=0.,ro=.5,bump=None,coat=0.,em=None):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=me; b.inputs['Roughness'].default_value=ro; b.inputs['Coat Weight'].default_value=coat
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=2.
    if bump:
        tc=nt.nodes.new('ShaderNodeTexCoord'); v=nt.nodes.new('ShaderNodeTexVoronoi' if bump[0]=='v' else 'ShaderNodeTexNoise'); v.inputs['Scale'].default_value=bump[1]; bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump[2]; bp.inputs['Distance'].default_value=bump[3]; nt.links.new(tc.outputs['Object'],v.inputs['Vector']); nt.links.new(v.outputs[0],bp.inputs['Height']); nt.links.new(bp.outputs[0],b.inputs['Normal'])
    return m
LE=mat('leather',(.018,.018,.019),0,.52,('v',95,.35,.004)); AL=mat('alcantara',(.030,.030,.032),0,.95,('n',160,.5,.004)); ST=mat('stitch',(.80,.28,.03),0,.7); ME=mat('metal',(.20,.20,.205),1,.36,('n',5,.22,.02)); DK=mat('dark',(.022,.022,.024),.4,.38,None,.6); OR=mat('orange',(.85,.26,.02),0,.55); RU=mat('rubber',(.02,.02,.021),0,.7); RED=mat('red',(.55,.02,.015),0,.3,None,.8); BL=mat('blue',(.02,.10,.5),0,.3,None,.8); LED=mat('led',(.9,.3,.04),0,.3,None,0,(1,.42,.08))
def plate(out,z0,z1,m,bev=.012,name='p'):
    me=bpy.data.meshes.new(name); n=len(out); me.from_pydata([(x,y,z0) for x,y in out]+[(x,y,z1) for x,y in out],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]); o=bpy.data.objects.new(name,me); C.objects.link(o); me.materials.append(m); b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=4; b.limit_method='ANGLE'; [setattr(q,'use_smooth',True) for q in me.polygons]; w=o.modifiers.new('w','WEIGHTED_NORMAL'); return o
def sm(pts,k=3):
    for _ in range(k):
        q=[]; n=len(pts)
        for i in range(n): a,b=pts[i],pts[(i+1)%n]; q+=[(a[0]*.75+b[0]*.25,a[1]*.75+b[1]*.25),(a[0]*.25+b[0]*.75,a[1]*.25+b[1]*.75)]
        pts=q
    return pts

import os
wide=sys.argv[-2]=='brake'; W=.62 if wide else .40; H=.62 if wide else .98

def rr(w,h,r,tp=1.,n=14):
    o=[]
    for cx,cy,a0 in((w-r,h-r,0),(-w+r,h-r,90),(-w+r,-h+r,180),(w-r,-h+r,270)):
        for i in range(n+1): t=math.radians(a0+90*i/n); x,y=cx+r*math.cos(t),cy+r*math.sin(t); o.append((x*(1-(1-tp)*(h-y)/(2*h)),y))
    return o
T=1. if wide else .86
plate(rr(W,H,.15,T),-.06,.0,RU,.03)
plate(rr(W*.93,H*.955,.12,T),.0,.05,ME,.016)
nx=4 if wide else 3; ny=4 if wide else 7
for iy in range(ny):
    for ix in range(nx):
        x=(ix-(nx-1)/2)*(W*1.44/nx); y=(iy-(ny-1)/2)*(H*1.66/ny); x*=(1-(1-T)*(H-y)/(2*H))
        bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.082,depth=.05,location=(x,y,.052)); q=bpy.context.object; q.data.materials.append(ME); b=q.modifiers.new('b','BEVEL'); b.width=.012; b.segments=3
        bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.064,depth=.07,location=(x,y,.068)); q=bpy.context.object; q.data.materials.append(RU); b=q.modifiers.new('b','BEVEL'); b.width=.018; b.segments=4; [setattr(f,'use_smooth',True) for f in q.data.polygons]
for sy in(-1,1):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6,radius=.030,depth=.03,location=(0,sy*H*.885,.058)); q=bpy.context.object; q.data.materials.append(DK); q.modifiers.new('b','BEVEL').width=.004
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; nt=w.node_tree; e=nt.nodes.new('ShaderNodeTexEnvironment'); e.image=bpy.data.images.load(sys.argv[-1]); mp=nt.nodes.new('ShaderNodeMapping'); tc=nt.nodes.new('ShaderNodeTexCoord'); mp.inputs['Rotation'].default_value=(math.radians(-70),0,math.radians(40)); nt.links.new(tc.outputs['Generated'],mp.inputs['Vector']); nt.links.new(mp.outputs[0],e.inputs[0]); hs=nt.nodes.new('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value=.18; nt.links.new(e.outputs[0],hs.inputs['Color']); nt.links.new(hs.outputs[0],nt.nodes['Background'].inputs[0]); nt.nodes['Background'].inputs[1].default_value=.42
def area(x,y,z,s,e):
    l=bpy.data.lights.new('a','AREA'); l.size=s; l.energy=e; o=bpy.data.objects.new('a',l); o.location=(x,y,z); o.rotation_euler=(Vector((0,0,0))-o.location).to_track_quat('-Z','Y').to_euler(); C.objects.link(o)
area(-1.3,2.9,2.4,1.1,150); area(2.6,.9,1.6,.5,40); area(0,-.6,5.5,.9,60)
c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); C.objects.link(co); co.location=(0,0,6); c.type='ORTHO'; c.ortho_scale=2.1; S.camera=co
S.render.engine='CYCLES'; S.cycles.samples=96; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=768; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.view_settings.exposure=.45
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/pad/art/pedal.blend'); S.render.filepath='/home/claude/pad/art/'+sys.argv[-2]+'.png'; bpy.ops.render.render(write_still=True)
