"""
WARSAW — Blender 5.3 Period 1970s Vehicle Generator
Exports Mateo's 1974 Classic Coastal Sedan and Héctor's 1974 Coastal Taxi to GLB.
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "vehicles"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.4, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, loc, scale, mat, bevel=0.03):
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


def build_sedan(filename, body_color, roof_color, is_taxi=False):
    clear_scene()
    mat_body = make_mat("CarBody", body_color, roughness=0.28, metallic=0.35)
    mat_roof = make_mat("CarRoof", roof_color, roughness=0.32, metallic=0.25)
    mat_chrome = make_mat("Chrome", (0.85, 0.87, 0.89), roughness=0.12, metallic=0.95)
    mat_glass = make_mat("Glass", (0.20, 0.28, 0.34), roughness=0.08, metallic=0.15)
    mat_tire = make_mat("Tire", (0.07, 0.07, 0.08), roughness=0.85)
    mat_interior = make_mat("Interior", (0.36, 0.24, 0.16), roughness=0.75)
    mat_headlight = make_mat("Headlight", (0.98, 0.94, 0.80), roughness=0.1)
    mat_taillight = make_mat("Taillight", (0.78, 0.08, 0.06), roughness=0.2)

    # Main 1974 boxy sedan lower chassis (facing -Y in Blender -> -Z forward in Godot)
    add_box("ChassisLower", (0, 0.0, 0.68), (1.84, 4.55, 0.66), mat_body, bevel=0.06)
    # Cabin / roof
    add_box("CabinRoof", (0, 0.22, 1.24), (1.58, 2.25, 0.56), mat_roof, bevel=0.08)
    # Windshield & rear glass
    add_box("GlassBand", (0, 0.22, 1.21), (1.60, 2.10, 0.44), mat_glass, bevel=0.03)
    # Interior bench seats
    add_box("FrontSeat", (0, -0.05, 0.92), (1.38, 0.55, 0.42), mat_interior, bevel=0.04)
    add_box("RearSeat", (0, 0.72, 0.92), (1.38, 0.55, 0.42), mat_interior, bevel=0.04)

    # Chrome bumpers & front grille
    add_box("FrontBumper", (0, -2.32, 0.44), (1.90, 0.18, 0.18), mat_chrome, bevel=0.03)
    add_box("RearBumper", (0, 2.32, 0.44), (1.90, 0.18, 0.18), mat_chrome, bevel=0.03)
    add_box("FrontGrille", (0, -2.28, 0.72), (1.30, 0.06, 0.24), mat_chrome, bevel=0.01)

    # Round 1970s headlights & taillights
    for side in (-1, 1):
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.11, depth=0.06, location=(side * 0.66, -2.28, 0.74), rotation=(math.pi / 2, 0, 0))
        hl = bpy.context.active_object
        hl.name = f"Headlight_{side}"
        hl.data.materials.append(mat_headlight)

        add_box(f"Taillight_{side}", (side * 0.68, 2.28, 0.74), (0.32, 0.06, 0.14), mat_taillight, bevel=0.01)

    if is_taxi:
        mat_taxi = make_mat("TaxiSign", (0.96, 0.80, 0.16), roughness=0.35)
        add_box("TaxiRoofSign", (0, 0.05, 1.60), (0.58, 0.24, 0.18), mat_taxi, bevel=0.02)

    # 4 Wheels with chrome hubcaps
    wheel_coords = [
        ("Wheel_FL", -0.88, -1.36, 0.35),
        ("Wheel_FR", 0.88, -1.36, 0.35),
        ("Wheel_RL", -0.88, 1.36, 0.35),
        ("Wheel_RR", 0.88, 1.36, 0.35),
    ]
    for wname, wx, wy, wz in wheel_coords:
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.34, depth=0.22, location=(wx, wy, wz), rotation=(0, math.pi / 2, 0))
        tire = bpy.context.active_object
        tire.name = wname
        tire.data.materials.append(mat_tire)
        for p in tire.data.polygons:
            p.use_smooth = True

        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.19, depth=0.24, location=(wx, wy, wz), rotation=(0, math.pi / 2, 0))
        hub = bpy.context.active_object
        hub.name = wname + "_Hub"
        hub.data.materials.append(mat_chrome)
        hub.parent = tire

    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    print(f"Exported vehicle: {out_path}")


def main():
    # Mateo's coastal blue & cream 1974 sedan
    build_sedan("mateo_sedan_1974.glb", (0.18, 0.42, 0.56), (0.90, 0.88, 0.80), is_taxi=False)
    # Héctor's cream & coastal teal 1974 taxi
    build_sedan("hector_taxi_1974.glb", (0.90, 0.86, 0.72), (0.16, 0.46, 0.50), is_taxi=True)


if __name__ == "__main__":
    main()
