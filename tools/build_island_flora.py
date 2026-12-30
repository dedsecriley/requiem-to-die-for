"""blender -b -t 2 -P tools/build_island_flora.py -- /path/to/packs"""
import bpy
import sys
import zipfile
from pathlib import Path
from tempfile import TemporaryDirectory
from mathutils import Vector

source = Path(sys.argv[-1])
out = Path.cwd() / 'assets/environment/isla'
out.mkdir(exist_ok=True, parents=True)
# File stem, source archive prefix, height in metres, linear foliage/stone hue.
models = [
    ('CommonTree_1', 'Ultimate', 9, (.085,.205,.050)),
    ('CommonTree_4', 'Ultimate', 7, (.051,.144,.058)),
    ('PalmTree_1', 'Ultimate', 8, (.100,.235,.055)),
    ('Plant_3', 'Ultimate', .85, (.135,.27,.047)),
    ('Bush_1_A_Color1', 'KayKit', 1.25, (.066,.171,.043)),
    ('rock_largeA', 'kenney', 1.55, (.23,.21,.18)),
]
for name, pack, height, hue in models:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with TemporaryDirectory() as tmp, zipfile.ZipFile(next(source.glob(pack+'*.zip'))) as archive:
        for ext in {'Ultimate':['mtl','obj'], 'KayKit':['bin','gltf'], 'kenney':['glb']}[pack]:
            path = Path(tmp) / (name+'.'+ext)
            path.write_bytes(archive.read(next(i for i in archive.namelist() if i.endswith('/'+path.name))))
        if pack == 'Ultimate':
            bpy.ops.wm.obj_import(filepath=str(path))
        else:
            if pack == 'KayKit':
                (Path(tmp)/'forest_texture.png').write_bytes(archive.read(next(i for i in archive.namelist() if i.endswith('/forest_texture.png'))))
            bpy.ops.import_scene.gltf(filepath=str(path))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes)>1:
        bpy.ops.object.join()
    obj = meshes[0]
    matrix = obj.matrix_world.copy()
    obj.parent = None
    obj.matrix_world.identity()
    mesh = obj.data
    mesh.transform(matrix)
    coords = [v.co for v in mesh.vertices]
    low = min(v.z for v in coords)
    factor = height / (max(v.z for v in coords)-low)
    base = [v for v in coords if (v.z-low)*factor < .06*height]
    center = sum(base, Vector())/len(base)
    center.z = low
    for v in coords:
        v -= center
        v *= factor
    mesh.update()
    color = mesh.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
    mesh.color_attributes.active_color = color
    for poly in mesh.polygons:
        material = mesh.materials[poly.material_index].name.lower()
        tint = (.155,.080,.038) if 'wood' in material else hue
        for idx in poly.loop_indices:
            point = coords[mesh.loops[idx].vertex_index]
            light = (.68+.54*point.z/height) * (.77 if 'dark' in material else 1)
            color.data[idx].color = (*[c*light for c in tint],1)
    mesh.materials.clear()
    obj.name = name
    print('BAKED',name,tuple(round(i,2) for i in obj.dimensions),len(mesh.polygons),max(round(v.xy.length,2) for v in base))
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,
        export_materials='NONE',export_vertex_color='ACTIVE',export_texcoords=False,export_yup=True)
