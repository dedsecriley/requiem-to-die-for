"""Blender background script. Output directory follows --."""
import bpy
import sys
from pathlib import Path
from math import pi, cos, sin

out = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)


def metal(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.metallic = .67
    mat.roughness = roughness
    return mat


steel = metal("Satin nickel", (.48, .53, .55), .34)
dark = metal("Forged recess", (.16, .19, .21), .56)


def forge(name, points, depth, material, y=0, bevel=.002):
    n = len(points)
    verts = [(x, y + side * depth / 2, z) for side in [-1, 1] for x, z in points]
    faces = [list(range(n)), list(reversed(range(n, 2*n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, i+n, j+n, j))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    edge = obj.modifiers.new("Rolled edges", 'BEVEL')
    edge.width = bevel
    edge.segments = 3
    obj.modifiers.new("Flat cheeks", 'WEIGHTED_NORMAL')
    return obj


forge("Shank", [(-.017,-.092),(.017,-.092),(.014,.03),(.016,.198),
                (.021,.23),(-.021,.23),(-.016,.198),(-.014,.03)], .014, steel)
for side in [-1,1]:
    forge("Inset", [(-.009,-.069),(.009,-.069),(.009,.188),(0,.202),(-.009,.188)],
          .001, dark, side*.007, .00045)
    for i in range(3):
        z = .145 + i*.009
        forge("Stamp", [(-.007,z),(.007,z+.003),(.007,z+.006),(-.007,z+.003)],
              .001, steel, side*.0076, .0003)
jaw = [(-.019,-.036),(.019,-.036),(.038,-.018),(.044,.005),(.038,.028),
       (.025,.042),(.021,.041),(.021,.003),(0,-.009),(-.021,.003),
       (-.021,.041),(-.025,.042),(-.038,.028),(-.044,.005),(-.038,-.018)]
for z, scale in [(.25,1),(-.108,-.79)]:
    a = pi/12
    forge("Offset jaws", [(scale*(x*cos(a)-h*sin(a)), z+scale*(h*cos(a)+x*sin(a)))
                          for x,h in jaw], .021, steel)
bpy.ops.export_scene.gltf(filepath=str(out / "shop_spanner.glb"), export_apply=True)
