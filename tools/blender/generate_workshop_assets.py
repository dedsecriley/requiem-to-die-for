"""
WARSAW / Requiem to Die For — Blender 5.3 Workshop & Mission 02 Asset Generator
Exports furnished 1976 Warsaw Motor Works interior props and the 1972 coastal delivery truck.
"""

import math
import os
import bpy

PROPS_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "props"))
VEH_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "vehicles"))
os.makedirs(PROPS_DIR, exist_ok=True)
os.makedirs(VEH_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.55, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, loc, scale, mat, bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def export_glb(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported: {path}")


def gen_hydraulic_lift():
    clear_scene()
    mat_steel = make_mat("LiftSteel", (0.20, 0.36, 0.46), roughness=0.42, metallic=0.75)
    mat_pad = make_mat("LiftPad", (0.12, 0.12, 0.13), roughness=0.8)
    for sx in (-1.35, 1.35):
        add_box(f"Post_{sx}", (sx, 0.0, 1.55), (0.22, 0.24, 3.1), mat_steel)
        add_box(f"Base_{sx}", (sx, 0.0, 0.04), (0.55, 0.55, 0.08), mat_steel)
        add_box(f"Arm_{sx}", (sx * 0.65, 0.0, 0.32), (0.95, 0.16, 0.12), mat_pad)
    add_box("CrossBeam", (0.0, 0.0, 3.05), (2.95, 0.22, 0.18), mat_steel)
    export_glb(os.path.join(PROPS_DIR, "hydraulic_lift.glb"))


def gen_mechanic_workbench():
    clear_scene()
    mat_wood = make_mat("BenchWood", (0.48, 0.32, 0.18), roughness=0.72)
    mat_frame = make_mat("BenchMetal", (0.24, 0.25, 0.27), roughness=0.45, metallic=0.8)
    mat_red = make_mat("ToolboxRed", (0.68, 0.14, 0.12), roughness=0.35, metallic=0.4)
    add_box("BenchTop", (0.0, 0.0, 0.90), (2.4, 0.85, 0.08), mat_wood)
    add_box("LowerShelf", (0.0, 0.0, 0.26), (2.2, 0.72, 0.05), mat_wood)
    for sx in (-1.08, 1.08):
        for sy in (-0.34, 0.34):
            add_box(f"Leg_{sx}_{sy}", (sx, sy, 0.45), (0.08, 0.08, 0.88), mat_frame)
    add_box("RedToolbox", (0.65, -0.05, 1.12), (0.56, 0.30, 0.34), mat_red)
    export_glb(os.path.join(PROPS_DIR, "mechanic_workbench.glb"))


def gen_spare_parts_crate():
    clear_scene()
    mat_wood = make_mat("PartsCrateWood", (0.56, 0.42, 0.25), roughness=0.85)
    mat_metal = make_mat("PartsSteel", (0.65, 0.68, 0.70), roughness=0.25, metallic=0.85)
    mat_belt = make_mat("BeltRubber", (0.10, 0.10, 0.11), roughness=0.85)
    add_box("Crate", (0.0, 0.0, 0.22), (0.72, 0.52, 0.44), mat_wood)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.14, minor_radius=0.025, location=(-0.14, 0.0, 0.46))
    bpy.context.active_object.data.materials.append(mat_belt)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.07, depth=0.18, location=(0.16, 0.0, 0.48), rotation=(0, math.pi / 2, 0))
    bpy.context.active_object.data.materials.append(mat_metal)
    export_glb(os.path.join(PROPS_DIR, "spare_parts_crate.glb"))


def gen_delivery_truck_1972():
    clear_scene()
    mat_paint = make_mat("TruckGreen", (0.28, 0.42, 0.30), roughness=0.52, metallic=0.2)
    mat_bed = make_mat("TruckWoodBed", (0.44, 0.30, 0.18), roughness=0.85)
    mat_chrome = make_mat("Chrome", (0.82, 0.84, 0.86), roughness=0.18, metallic=0.9)
    mat_glass = make_mat("Glass", (0.20, 0.28, 0.34), roughness=0.08, metallic=0.15)
    mat_tire = make_mat("Tire", (0.07, 0.07, 0.08), roughness=0.85)

    # 1972 coastal pickup/delivery truck (facing -Y)
    add_box("FrontHood", (0.0, -1.65, 0.82), (1.92, 1.55, 0.78), mat_paint, bevel=0.06)
    add_box("Cab", (0.0, -0.35, 1.32), (1.84, 1.35, 1.12), mat_paint, bevel=0.06)
    add_box("CabGlass", (0.0, -0.35, 1.48), (1.86, 1.18, 0.50), mat_glass, bevel=0.02)
    add_box("CargoBed", (0.0, 1.35, 0.76), (1.94, 2.15, 0.62), mat_paint, bevel=0.04)
    add_box("WoodFloor", (0.0, 1.35, 0.78), (1.76, 1.98, 0.08), mat_bed, bevel=0.01)
    add_box("FrontBumper", (0.0, -2.48, 0.46), (1.98, 0.18, 0.20), mat_chrome)
    add_box("RearBumper", (0.0, 2.48, 0.46), (1.98, 0.18, 0.20), mat_chrome)

    for wx in (-0.94, 0.94):
        for wy in (-1.55, 1.45):
            bpy.ops.mesh.primitive_cylinder_add(vertices=22, radius=0.40, depth=0.25, location=(wx, wy, 0.40), rotation=(0, math.pi / 2, 0))
            t = bpy.context.active_object
            t.data.materials.append(mat_tire)
            for p in t.data.polygons:
                p.use_smooth = True

    export_glb(os.path.join(VEH_DIR, "delivery_truck_1972.glb"))


def main():
    gen_hydraulic_lift()
    gen_mechanic_workbench()
    gen_spare_parts_crate()
    gen_delivery_truck_1972()
    print("Generated all Warsaw Motor Works & Mission 02 assets successfully.")


if __name__ == "__main__":
    main()
