"""Render the Godot test export using Blender Cycles. Run from project root."""
import bpy, numpy as np, os, sys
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
coastal='--coast' in sys.argv
flora='/tmp/coast.csv' if coastal else '/tmp/flora.csv'
data=np.fromfile('/tmp/coast.bin' if coastal else '/tmp/viento.bin',dtype='<f4').reshape((-1,7))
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
bpy.ops.mesh.primitive_plane_add(size=50000,location=(0,0,-.4 if coastal else 0))
ocean=bpy.data.materials.new('Ocean')
ocean.diffuse_color=(.026,.22,.30,1)
bpy.context.object.data.materials.append(ocean)
import csv
from mathutils import Matrix
if os.path.isfile(flora):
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
    with open(flora) as stream:
        for row in csv.reader(stream):
            kind=int(row[0])
            xyz=list(map(float,row[1:4]))
            if '--river' in sys.argv:
                if xyz[2]>-525 or xyz[0]>90: continue
            elif not coastal and (xyz[2]>-256 or xyz[0]<-255 or xyz[0]>768): continue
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
if coastal:
    sheet=np.fromfile('/tmp/surf.bin',dtype='<f4').reshape((-1,4))
    water=bpy.data.meshes.new('Swell')
    a=np.arange(320*320).reshape(320,320)[:-1,:-1].ravel()
    water.from_pydata(sheet[:,:3].tolist(),[],np.stack([a,a+320,a+321,a+1],1).tolist())
    waves=bpy.data.objects.new('Surf',water)
    scene.collection.objects.link(waves)
    colors=water.color_attributes.new(name='Depth',type='FLOAT_COLOR',domain='POINT')
    depth=np.maximum(sheet[:,3:4],0)
    foam=1-np.clip(depth/.7,0,1)
    tint=np.array([.008,.094,.159])+np.array([.047,.286,.181])*np.exp(-depth*.18)
    shade=tint*(1-.7*foam)+.7*foam*np.array([.84,.94,.91])
    colors.data.foreach_set('color',np.column_stack((shade,np.ones(len(sheet)))).astype('f').ravel())
    surf=bpy.data.materials.new('Tide')
    surf.use_nodes=True
    tree=surf.node_tree
    bs=tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value=.24
    node=tree.nodes.new('ShaderNodeVertexColor')
    node.layer_name='Depth'
    tree.links.new(node.outputs[0],bs.inputs['Base Color'])
    water.materials.append(surf)
    cam.location=(1368,-387,55)
    cam.rotation_euler=(Vector((1245,-252,6))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=35
    scene.render.filepath='/tmp/Isla-Coast.png'
    bpy.ops.render.render(write_still=True)
elif '--river' in sys.argv:
    # Run run_esperanza.gd with --export-relief to export the water triangles.
    sheet=np.fromfile('/tmp/river.bin',dtype='<f4').reshape((-1,4))
    river=bpy.data.meshes.new('Esperanza')
    river.from_pydata(sheet[:,:3].tolist(),[],np.arange(len(sheet)).reshape((-1,3)).tolist())
    stream=bpy.data.objects.new('River',river)
    scene.collection.objects.link(stream)
    attr=river.color_attributes.new(name='Flow',type='FLOAT_COLOR',domain='POINT')
    shade=sheet[:,3,None]
    water=(1-shade)*np.array([.019,.22,.21])+shade*np.array([.71,.88,.94])
    attr.data.foreach_set('color',np.column_stack((water,np.ones(len(sheet)))).astype('f').ravel())
    material=bpy.data.materials.new('Fresh water')
    material.use_nodes=True
    tree=material.node_tree
    bs=tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value=.24
    node=tree.nodes.new('ShaderNodeVertexColor')
    node.layer_name='Flow'
    tree.links.new(node.outputs[0],bs.inputs['Base Color'])
    texture=tree.nodes.new('ShaderNodeTexNoise')
    texture.inputs['Scale'].default_value=1.7
    tree.links.new(tree.nodes.new('ShaderNodeTexCoord').outputs['Object'],texture.inputs[0])
    bump=tree.nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.23
    bump.inputs['Distance'].default_value=.22
    tree.links.new(texture.outputs[0],bump.inputs['Height'])
    tree.links.new(bump.outputs[0],bs.inputs['Normal'])
    river.materials.append(material)
    for title,eye,target,lens in [
        ('Cascada-Blanca',(-126,722,32),(-72,745,18),34),
        ('Laguna-Esperanza',(-314,686,82),(-192,746,7),34)]:
        cam.location=eye
        cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
        cam.data.lens=lens
        scene.render.filepath='/tmp/'+title+'.png'
        bpy.ops.render.render(write_still=True)
else:
    scene.render.filepath='/tmp/Sierra-del-Viento.png'
    bpy.ops.render.render(write_still=True)
    if os.path.isfile(flora):
        cam.location = (-6,580,16)
        cam.rotation_euler=(Vector((120,661,46))-cam.location).to_track_quat('-Z','Y').to_euler()
        cam.data.lens = 27
        scene.render.filepath='/tmp/Forest-Approach.png'
        bpy.ops.render.render(write_still=True)
        cam.location = (-84,480,20.6)
        cam.rotation_euler=(Vector((-42,519,19))-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath='/tmp/Viento-Grove.png'
        bpy.ops.render.render(write_still=True)
