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
blend=mesh.attributes.new(name='Blend',type='FLOAT',domain='POINT')
blend.data.foreach_set('value',data[:,6].copy())
m=bpy.data.materials.new('Ridge')
m.use_nodes=True
tree=m.node_tree
bs=tree.nodes['Principled BSDF']
bs.inputs['Roughness'].default_value=.92
base=tree.nodes.new('ShaderNodeVertexColor')
base.layer_name='Relief'
node=tree.nodes.new('ShaderNodeTexImage')
node.image=bpy.data.images.load(os.path.abspath('assets/textures/pbr/rock_face/Diffuse.jpg'))
node.projection='BOX'
node.projection_blend=.3
coord=tree.nodes.new('ShaderNodeTexCoord')
scale=tree.nodes.new('ShaderNodeVectorMath')
scale.operation='SCALE'
scale.inputs['Scale'].default_value=.095
tree.links.new(coord.outputs['Object'],scale.inputs[0])
tree.links.new(scale.outputs[0],node.inputs[0])
attr=tree.nodes.new('ShaderNodeAttribute')
attr.attribute_name='Blend'
mix=tree.nodes.new('ShaderNodeMixRGB')
tree.links.new(attr.outputs['Fac'],mix.inputs[0])
tree.links.new(base.outputs[0],mix.inputs[1])
tree.links.new(node.outputs[0],mix.inputs[2])
tree.links.new(mix.outputs[0],bs.inputs['Base Color'])
mesh.materials.append(m)
bpy.ops.mesh.primitive_plane_add(size=50000)
ocean=bpy.data.materials.new('Ocean')
ocean.diffuse_color=(.026,.22,.30,1)
bpy.context.object.data.materials.append(ocean)
import csv
from mathutils import Matrix
if os.path.isfile('/tmp/flora.csv'):
    swap = Matrix.Rotation(np.pi/2,4,'X')
    templates = []
    for name in ['CommonTree_1','CommonTree_4','PalmTree_1','rock_largeA','Bush_1_A_Color1','Plant_3']:
        bpy.ops.import_scene.gltf(filepath=os.path.abspath('assets/environment/isla/'+name+'.glb'))
        source = next(o for o in bpy.context.selected_objects if o.type=='MESH')
        source.hide_render=True
        m=bpy.data.materials.new(name)
        m.use_nodes=True
        tree=m.node_tree
        bs=tree.nodes['Principled BSDF']
        bs.inputs['Roughness'].default_value=.92
        node=tree.nodes.new('ShaderNodeVertexColor')
        node.layer_name=source.data.color_attributes[0].name
        tree.links.new(node.outputs[0],bs.inputs['Base Color'])
        source.data.materials.clear()
        source.data.materials.append(m)
        templates.append(source.data)
    with open('/tmp/flora.csv') as stream:
        for row in csv.reader(stream):
            kind=int(row[0])
            xyz=list(map(float,row[1:4]))
            if xyz[2]>-256 or xyz[0]<-255 or xyz[0]>768: continue
            basis=Matrix(np.array(row[4:],dtype=float).reshape(3,3).T.tolist()).to_4x4()
            basis.translation=Vector(xyz)
            plant=bpy.data.objects.new('Isla',templates[kind])
            scene.collection.objects.link(plant)
            plant.matrix_world=swap @ basis @ swap.inverted()
bpy.ops.object.light_add(type='SUN',location=(0,0,500))
sun=bpy.context.object
sun.rotation_euler=Vector((.95,.38,-.77)).to_track_quat('-Z','Y').to_euler()
sun.data.energy=4.5
sun.data.color=(1,.83,.63)
bpy.ops.object.camera_add(location=(-103,372,214))
cam=bpy.context.object
scene.camera=cam
cam.rotation_euler=(Vector((273,696,117))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=31
cam.data.clip_end=12000
scene.render.filepath='/tmp/Sierra-del-Viento.png'
bpy.ops.render.render(write_still=True)
if os.path.isfile('/tmp/flora.csv'):
    cam.location = (-6,580,16)
    cam.rotation_euler=(Vector((120,661,46))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens = 27
    scene.render.filepath='/tmp/Forest-Approach.png'
    bpy.ops.render.render(write_still=True)
    cam.location = (-84,480,20.6)
    cam.rotation_euler=(Vector((-42,519,19))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath='/tmp/Viento-Grove.png'
    bpy.ops.render.render(write_still=True)
