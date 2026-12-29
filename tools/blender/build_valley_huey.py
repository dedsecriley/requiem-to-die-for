"""Run from the project root with Blender -b -P tools/blender/build_valley_huey.py."""
import os
import sys
from math import pi
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
from build_opening_vietnam_assets import clear_scene, make_mat, add_box, add_cyl, export_glb


def loft(name, sections, material):
    """Join successive cross sections facing the nose (+Y)."""
    count = len(sections[0])
    faces = [tuple(range(count)), tuple(reversed(range((len(sections)-1)*count, len(sections)*count)))]
    for start in range(0, (len(sections)-1)*count, count):
        for i in range(count):
            a, b = start+i, start+(i+1)%count
            faces.append((a, a+count, b+count, b))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([p for ring in sections for p in ring], [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def ring(y, width, bottom, top):
    return [(x*width, y, bottom + h*(top-bottom)) for x, h in [
        (-.7,0), (.7,0), (.96,.11), (1,.3), (1,.82), (.9,.96), (.6,1),
        (-.6,1), (-.9,.96), (-1,.82), (-1,.3), (-.96,.11)]]


def tube(name, start, end, radius, material):
    direction = Vector(end) - Vector(start)
    obj = add_cyl(name, Vector(start) + direction/2, radius, direction.length, material, verts=12)
    obj.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
    return obj


def rotor(name, center, radius, chord, axis, metal, yellow):
    pivot = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(pivot)
    pivot.location = center
    for sign in (-1, 1):
        for length, offset, paint in [(radius-.55, (radius+.05)/2, metal), (.3, radius-.15, yellow)]:
            size = [chord, chord, chord]
            size[axis] = length
            size[2 if axis == 1 else 0] = .045
            blade = add_box("Blade", (0,0,0), size, paint, bevel=.008)
            blade.parent = pivot
            blade.location[axis] = offset*sign
    hub = add_box("Hub", (0,0,0), (.32,.53,.23), metal, bevel=.04)
    hub.parent = pivot


def build():
    clear_scene()
    olive = make_mat("Olive", (.23,.27,.14), .57, .26)
    trim = make_mat("Trim", (.09,.105,.07), .62, .34)
    steel = make_mat("Steel", (.085,.09,.095), .44, .65)
    glass = make_mat("Glass", (.085,.19,.23), .19, .44)
    yellow = make_mat("Tip", (.95,.68,.12))
    loft("Cabin", [ring(*s) for s in [
        (-2.65,.38,1.52,2.29), (-2.12,.87,1.13,2.57), (-1.64,1.13,.93,2.7),
        (1.28,1.13,.93,2.7), (2.02,1.09,.93,2.55), (2.9,.91,.99,1.86),
        (3.36,.69,1.12,1.69), (3.56,.32,1.29,1.57)]], olive)
    loft("Boom", [ring(*s) for s in [
        (-8.37,.18,2.06,2.42), (-7.85,.21,1.98,2.43), (-4.8,.3,1.8,2.39),
        (-2.28,.48,1.47,2.48)]], olive)
    loft("Turbine", [ring(*s) for s in [
        (-2.15,.51,2.4,2.99), (-1.58,.72,2.54,3.15), (-.24,.76,2.64,3.15),
        (.52,.58,2.64,2.95)]], olive)
    tube("Exhaust", (0,-1.89,2.83), (0,-2.61,2.97), .27, steel)
    tube("Outlet", (0,-2.6,2.97), (0,-2.63,2.98), .21, trim)
    add_box("Stabilizer", (0,-6.26,2.16), (2.87,.54,.09), olive, bevel=.036)
    add_box("Fin", (0,-8.17,2.91), (.22,.9,1.94), olive, rot=(.34,0,0), bevel=.09)
    add_box("Fin stripe", (0,-8.45,3.7), (.23,.9,.14), yellow, rot=(.34,0,0))
    for sign in (-1,1):
        x = sign*1.19
        tube("Skid", (x,-1.95,.09), (x,2.16,.09), .065, steel)
        tube("Toe", (x,2.16,.09), (x,2.71,.46), .065, steel)
        for y in (-1.19,1.46):
            tube("Strut", (x,y,.09), (x*.62,y,1.06), .064, steel)
        add_box("Sliding door", (sign*1.14,-.49,1.87), (.08,1.85,1.48), trim, bevel=.037)
        add_box("Door panel", (sign*1.19,-.49,1.86), (.035,1.77,1.4), olive)
        for y in (-.92,-.06,.91):
            add_box("Window", (sign*1.22,y,2.14), (.05,.74,.68), glass)
        add_box("Rail", (sign*1.2,-.52,2.59), (.08,2,.055), steel)
        add_box("Handle", (sign*1.23,.18,1.64), (.055,.18,.04), steel)
        add_box("Grille", (sign*.72,-.87,2.89), (.06,1.23,.36), trim)
        for i in range(8):
            add_box("Louvre", (sign*.76,-1.38+i*.145,2.89), (.04,.055,.35), olive)
        # Windshield and quarter lights follow the tapered nose.
        top = (sign*.88,1.91,2.56)
        base = (sign*.84,2.99,1.79)
        corners = [top, base, (sign*.04,3.11,1.77), (sign*.04,2.04,2.57)]
        for j in range(4):
            tube("Frame", corners[j], corners[(j+1)%4], .042, trim)
        for panel in [corners, [top,base,(sign*1.12,1.4,1.76),(sign*1.12,1.4,2.49)]]:
            pane = loft("Cockpit", [panel, [(x,y-.018,z-.018) for x,y,z in panel]], glass)
            pane.data.polygons[0].use_smooth = False
        lamp = make_mat("Navigation", (.94,.04,.015) if sign < 0 else (.04,.68,.15), emission=2)
        add_box("Lamp", (sign*1.23,1.29,2.45), (.09,.11,.11), lamp, bevel=.04)
    tube("Mast", (0,.15,2.9), (0,.15,3.59), .092, steel)
    tube("Tail shaft", (0,-8.37,3.45), (-.36,-8.37,3.45), .09, steel)
    rotor("MainRotor", (0,.15,3.58), 7.31, .52, 1, steel, yellow)
    rotor("TailRotor", (-.36,-8.37,3.45), 1.29, .22, 2, steel, yellow)
    bpy.ops.wm.save_as_mainfile(filepath="/tmp/reqdrive/valley_huey.blend")
    export_glb(os.path.abspath("assets/kits/vehicles"), "valley_huey.glb")


if __name__ == "__main__":
    build()
