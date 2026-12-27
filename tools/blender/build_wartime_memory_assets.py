"""
Requiem to Die For — 1970s Fictional Wartime Memory 3D Asset Kit (Blender 5.3)
Generates grounded period-appropriate fictional 3D assets for the 7-shot Opening Cinematic:
  - assets/memory/wartime_apc_1970s.glb (1970s tracked armored carrier w/ road wheels & suspension hull)
  - assets/memory/damaged_plaster_wall.glb (weakened weathered tropical settlement wall)
  - assets/memory/jungle_foliage_cluster.glb (dense tropical monsoon canopy & fern cluster)
  - assets/memory/damaged_photograph_prop.glb (creased 1970s framed photograph prop)
  - assets/memory/distant_aircraft_silhouette.glb (high-altitude period twin-rotor silhouette)
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "memory"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.75, metallic=0.0, emission=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0.0 and "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def add_box(name, loc, scale, mat, rot=(0, 0, 0), bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    return obj


def add_cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=18):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported wartime memory 3D asset: {path}")


def build_wartime_apc():
    clear_scene()
    olive = make_mat("APCOliveDrab", (0.20, 0.24, 0.16), roughness=0.72, metallic=0.22)
    mud = make_mat("APCMudSteel", (0.18, 0.15, 0.11), roughness=0.88, metallic=0.15)
    track = make_mat("APCTrackSteel", (0.12, 0.12, 0.12), roughness=0.65, metallic=0.68)
    lamp = make_mat("APCHeadlight", (0.98, 0.90, 0.68), roughness=0.12, emission=2.4)

    # Sloped 1970s generic tracked APC hull (faces +Y in Blender -> -Z in Godot)
    add_box("HullLower", (0, 0, 1.05), (2.45, 4.90, 1.05), olive, bevel=0.05)
    add_box("HullGlacis", (0, 2.25, 1.15), (2.35, 1.10, 0.85), olive, rot=(math.radians(-28), 0, 0), bevel=0.04)
    add_box("HullUpper", (0, -0.20, 1.78), (2.22, 3.80, 0.56), olive, bevel=0.05)
    add_box("CommanderCupola", (0.0, 0.55, 2.22), (0.86, 0.86, 0.34), olive, bevel=0.04)
    add_box("RadioAntennaBase", (-0.85, -1.65, 2.15), (0.16, 0.16, 0.25), track, bevel=0.01)
    add_cyl("RadioWhip", (-0.85, -1.65, 3.35), 0.014, 2.20, track, verts=8)
    add_box("SideSkirt_L", (-1.34, 0, 0.85), (0.14, 4.75, 0.45), mud, bevel=0.02)
    add_box("SideSkirt_R", (1.34, 0, 0.85), (0.14, 4.75, 0.45), mud, bevel=0.02)

    # Track housings + 5 pairs of road wheels per side
    for sx, tag in ((-1.18, "L"), (1.18, "R")):
        add_box(f"TrackBeltTop_{tag}", (sx, 0, 0.72), (0.42, 4.65, 0.10), track, bevel=0.01)
        add_box(f"TrackBeltBot_{tag}", (sx, 0, 0.08), (0.42, 4.30, 0.10), track, bevel=0.01)
        for i, wy in enumerate((-1.85, -0.92, 0.0, 0.92, 1.85)):
            add_cyl(f"RoadWheel_{tag}_{i}", (sx, wy, 0.38), 0.32, 0.36, track, rot=(0, math.pi / 2, 0), verts=16)

    # Dual recessed front blackout headlights
    for sx, tag in ((-0.82, "L"), (0.82, "R")):
        add_cyl(f"Headlight_{tag}", (sx, 2.52, 1.48), 0.11, 0.12, lamp, rot=(math.pi / 2, 0, 0), verts=14)

    export_glb("wartime_apc_1970s.glb")


def build_damaged_wall():
    clear_scene()
    stucco = make_mat("WeatheredStucco", (0.56, 0.52, 0.45), roughness=0.92)
    brick = make_mat("ExposedBrick", (0.44, 0.24, 0.18), roughness=0.90)
    add_box("WallLeft", (-2.2, 0, 1.35), (2.4, 0.42, 2.70), stucco, bevel=0.03)
    add_box("WallRight", (2.2, 0, 1.15), (2.2, 0.42, 2.30), stucco, bevel=0.03)
    add_box("RubbleBase", (0.0, 0.0, 0.32), (2.2, 0.65, 0.64), brick, bevel=0.04)
    export_glb("damaged_plaster_wall.glb")


def build_jungle_cluster():
    clear_scene()
    bark = make_mat("JungleBark", (0.24, 0.19, 0.14), roughness=0.92)
    leaf_dark = make_mat("JungleLeafDark", (0.10, 0.22, 0.11), roughness=0.68)
    leaf_wet = make_mat("JungleLeafWet", (0.14, 0.28, 0.13), roughness=0.36)

    for idx, (tx, ty, h) in enumerate(((-1.4, -0.8, 5.8), (1.5, 0.6, 6.4), (0.0, -1.6, 4.9))):
        add_cyl(f"Trunk_{idx}", (tx, ty, h * 0.5), 0.18, h, bark, rot=(0.06 * idx, -0.05, 0), verts=10)
        for f in range(7):
            ang = (f / 7.0) * math.tau + idx * 0.6
            add_box(
                f"Canopy_{idx}_{f}",
                (tx + math.cos(ang) * 1.1, ty + math.sin(ang) * 1.1, h - 0.2),
                (2.1, 0.72, 0.08),
                leaf_wet if f % 2 == 0 else leaf_dark,
                rot=(0.1, 0.35, ang),
                bevel=0.01,
            )
    # Low wet tropical ferns
    for f in range(8):
        ang = (f / 8.0) * math.tau
        add_box(f"Fern_{f}", (math.cos(ang) * 1.2, math.sin(ang) * 1.2, 0.45), (1.3, 0.42, 0.04), leaf_wet, rot=(0, 0.45, ang), bevel=0.0)
    export_glb("jungle_foliage_cluster.glb")


def build_memory_props():
    # 1. Creased 1970s Photograph Prop
    clear_scene()
    frame = make_mat("PhotoBorder", (0.86, 0.82, 0.72), roughness=0.78)
    sepia = make_mat("PhotoSepia", (0.42, 0.34, 0.26), roughness=0.55)
    add_box("PhotoPaper", (0, 0, 0.005), (0.18, 0.24, 0.006), frame, bevel=0.002)
    add_box("PhotoImage", (0, 0.01, 0.009), (0.145, 0.185, 0.004), sepia, bevel=0.0)
    export_glb("damaged_photograph_prop.glb")

    # 2. Distant Twin-Rotor Silhouette
    clear_scene()
    dark = make_mat("SilhouetteHull", (0.12, 0.14, 0.13), roughness=0.65)
    add_box("Fuselage", (0, 0, 0), (1.2, 6.2, 1.3), dark, bevel=0.18)
    add_box("TailBoom", (0, -4.6, 0.25), (0.45, 3.8, 0.45), dark, bevel=0.06)
    add_box("MainRotorA", (0, 0.4, 0.95), (8.2, 0.22, 0.05), dark, bevel=0.0)
    add_box("MainRotorB", (0, 0.4, 0.95), (0.22, 8.2, 0.05), dark, bevel=0.0)
    export_glb("distant_aircraft_silhouette.glb")


def main():
    build_wartime_apc()
    build_damaged_wall()
    build_jungle_cluster()
    build_memory_props()


if __name__ == "__main__":
    main()
