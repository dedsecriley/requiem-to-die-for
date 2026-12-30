"""Render the Godot test export using Blender Cycles. Run from project root."""
import bpy, numpy as np, os
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.render.resolution_x=1280
scene.render.resolution_y=720
scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('Daylight')
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.53,.76,1,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.75
data=np.fromfile('/tmp/viento.bin',dtype='<f4').reshape((-1,7))
mesh=bpy.data.meshes.new('Isla Libre')
mesh.from_pydata(data[:,:3].tolist(),[],np.arange(len(data)).reshape((-1,3)).tolist())
obj=bpy.data.objects.new('Terrain',mesh)
scene.collection.objects.link(obj)
colors=mesh.color_attributes.new(name='Relief',type='FLOAT_COLOR',domain='POINT')
colors.data.foreach_set('color',np.column_stack((data[:,3:6]**2.2,np.ones(len(data)))).astype('f').ravel())
for name in ['Slope','Rock Face']:
 m=bpy.data.materials.new(name)
 m.use_nodes=True
 tree=m.node_tree
 bs=tree.nodes['Principled BSDF']
 bs.inputs['Roughness'].default_value=.92
 if name=='Slope':
  node=tree.nodes.new('ShaderNodeVertexColor')
  node.layer_name='Relief'
 else:
  node=tree.nodes.new('ShaderNodeTexImage')
  node.image=bpy.data.images.load(os.path.abspath('assets/textures/pbr/rock_face/Diffuse.jpg'))
  node.projection='BOX'
  node.projection_blend=.3
  coord=tree.nodes.new('ShaderNodeTexCoord')
  scale=tree.nodes.new('ShaderNodeVectorMath')
  scale.operation='SCALE'
  scale.inputs['Scale'].default_value=.15
  tree.links.new(coord.outputs['Object'],scale.inputs[0])
  tree.links.new(scale.outputs[0],node.inputs[0])
 tree.links.new(node.outputs[0],bs.inputs['Base Color'])
 mesh.materials.append(m)
mesh.polygons.foreach_set('material_index',data[::3,6].astype('i'))
bpy.ops.mesh.primitive_plane_add(size=50000)
ocean=bpy.data.materials.new('Ocean')
ocean.diffuse_color=(.026,.22,.30,1)
bpy.context.object.data.materials.append(ocean)
bpy.ops.object.light_add(type='SUN',location=(0,0,500))
sun=bpy.context.object
sun.rotation_euler=Vector((.95,.38,-.77)).to_track_quat('-Z','Y').to_euler()
sun.data.energy=4.5
sun.data.color=(1,.83,.63)
bpy.ops.object.camera_add(location=(46,220,494))
cam=bpy.context.object
scene.camera=cam
cam.rotation_euler=(Vector((340,700,103))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=30
cam.data.clip_end=12000
scene.render.filepath='/tmp/Sierra-del-Viento.png'
bpy.ops.render.render(write_still=True)
