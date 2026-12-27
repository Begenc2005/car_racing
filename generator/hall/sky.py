# the view through the windows on its own: circuit at sunset, same orientation as the panorama
import bpy,math
bpy.ops.wm.open_mainfile(filepath='/home/claude/hall/hall.blend'); C=bpy.context; D=bpy.data; S=C.scene
for o in D.objects: o.hide_render=True
c=D.cameras.new('c'); c.type='PANO'; c.panorama_type='EQUIRECTANGULAR'; o=D.objects.new('c',c); C.collection.objects.link(o); S.camera=o; o.location=(0,0,.85); o.rotation_euler=(math.pi/2,0,0)
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=4; S.cycles.use_denoising=False; S.render.resolution_x,S.render.resolution_y=4096,2048; S.render.image_settings.file_format='OPEN_EXR'; S.render.image_settings.color_depth='16'; S.view_settings.view_transform='Raw'; S.render.filepath='/home/claude/hall/bake/sky.exr'; bpy.ops.render.render(write_still=True)
