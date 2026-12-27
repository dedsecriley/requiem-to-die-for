"""
Requiem to Die For — Blender 5.3 Period 1970s Vehicle & Cockpit Interior Generator
Exports Mateo's 1974 Classic Coastal Sedan (with full 1970s cockpit: dashboard,
rotatable SteeringWheel, SpeedometerNeedle, FuelNeedle, GearSelector, Wipers, Mirrors)
and Héctor's 1974 Coastal Taxi to GLB.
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
    mat_interior = make_mat("InteriorLeather", (0.32, 0.21, 0.14), roughness=0.72)
    mat_dash = make_mat("DashWood", (0.26, 0.16, 0.10), roughness=0.52)
    mat_dial = make_mat("DialFace", (0.10, 0.11, 0.12), roughness=0.35)
    mat_needle = make_mat("DialNeedle", (0.94, 0.34, 0.16), roughness=0.2)
    mat_wheel_rim = make_mat("SteeringRim", (0.14, 0.10, 0.08), roughness=0.4)
    mat_headlight = make_mat("Headlight", (0.98, 0.94, 0.80), roughness=0.1)
    mat_taillight = make_mat("Taillight", (0.78, 0.08, 0.06), roughness=0.2)
    mat_pillar = make_mat("RoofPillar", roof_color, roughness=0.35, metallic=0.2)
    mat_mirror = make_mat("MirrorGlass", (0.76, 0.84, 0.88), roughness=0.05, metallic=0.95)

    # Lower chassis hood, trunk, floor, and side doors (hollow open cabin for 1st-person cockpit!)
    add_box("HoodFront", (0, -1.52, 0.68), (1.84, 1.50, 0.62), mat_body, bevel=0.05)
    add_box("TrunkRear", (0, 1.62, 0.68), (1.84, 1.32, 0.62), mat_body, bevel=0.05)
    add_box("CabinFloor", (0, 0.08, 0.42), (1.76, 1.95, 0.10), mat_interior, bevel=0.01)
    add_box("DoorLeft", (-0.87, 0.08, 0.72), (0.10, 1.95, 0.56), mat_body, bevel=0.02)
    add_box("DoorRight", (0.87, 0.08, 0.72), (0.10, 1.95, 0.56), mat_body, bevel=0.02)

    # Roof panel + 4 slim A/B/C pillars so windshield & side windows are unobstructed in cockpit view
    add_box("CabinRoof", (0, 0.18, 1.52), (1.62, 2.05, 0.08), mat_roof, bevel=0.02)
    for sx in (-0.76, 0.76):
        add_box(f"PillarA_{sx}", (sx, -0.76, 1.24), (0.07, 0.08, 0.58), mat_pillar, bevel=0.01)
        add_box(f"PillarC_{sx}", (sx, 1.08, 1.24), (0.09, 0.12, 0.58), mat_pillar, bevel=0.01)
        # Side mirrors
        add_box(f"SideMirror_{sx}", (sx * 1.22, -0.68, 1.05), (0.16, 0.08, 0.10), mat_chrome, bevel=0.01)

    # 1970s Interior Cockpit: Dashboard, Analog Gauges, Steering Wheel, Gear Selector, Seats, Mirror
    add_box("Dashboard", (0, -0.66, 0.94), (1.64, 0.34, 0.28), mat_dash, bevel=0.03)
    add_box("FrontSeat", (0, 0.14, 0.72), (1.46, 0.56, 0.34), mat_interior, bevel=0.04)
    add_box("FrontSeatBack", (0, 0.38, 1.04), (1.46, 0.14, 0.54), mat_interior, bevel=0.03)
    add_box("RearSeat", (0, 0.88, 0.72), (1.46, 0.50, 0.34), mat_interior, bevel=0.04)
    add_box("RearviewMirror", (0, -0.62, 1.40), (0.24, 0.04, 0.07), mat_mirror, bevel=0.01)
    add_box("GearSelector", (-0.06, -0.34, 0.76), (0.04, 0.04, 0.32), mat_chrome, bevel=0.01)

    # Steering Wheel (driver left side: X = -0.40)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.18, minor_radius=0.018, location=(-0.40, -0.42, 1.02), rotation=(math.radians(68), 0, 0))
    sw = bpy.context.active_object
    sw.name = "SteeringWheel"
    sw.data.materials.append(mat_wheel_rim)

    # Analog Speedometer & Fuel Gauge faces + needles (facing driver +Y)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.065, depth=0.015, location=(-0.46, -0.485, 1.01), rotation=(math.pi / 2, 0, 0))
    bpy.context.active_object.name = "SpeedoDial"
    bpy.context.active_object.data.materials.append(mat_dial)

    add_box("SpeedometerNeedle", (-0.46, -0.475, 1.01), (0.010, 0.008, 0.055), mat_needle, bevel=0.0)

    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.045, depth=0.015, location=(-0.31, -0.485, 1.01), rotation=(math.pi / 2, 0, 0))
    bpy.context.active_object.name = "FuelDial"
    bpy.context.active_object.data.materials.append(mat_dial)

    add_box("FuelNeedle", (-0.31, -0.475, 1.01), (0.008, 0.008, 0.036), mat_needle, bevel=0.0)

    # Windshield wipers
    add_box("Wiper_L", (-0.32, -0.82, 1.04), (0.42, 0.02, 0.02), mat_dial, bevel=0.0)
    add_box("Wiper_R", (0.28, -0.82, 1.04), (0.42, 0.02, 0.02), mat_dial, bevel=0.0)

    # Bumpers, grille, headlights & taillights
    add_box("FrontBumper", (0, -2.32, 0.44), (1.90, 0.18, 0.18), mat_chrome, bevel=0.03)
    add_box("RearBumper", (0, 2.32, 0.44), (1.90, 0.18, 0.18), mat_chrome, bevel=0.03)
    add_box("FrontGrille", (0, -2.28, 0.72), (1.30, 0.06, 0.24), mat_chrome, bevel=0.01)

    for side, tag in ((-1, "L"), (1, "R")):
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.11, depth=0.06, location=(side * 0.66, -2.28, 0.74), rotation=(math.pi / 2, 0, 0))
        hl = bpy.context.active_object
        hl.name = f"Headlight_{tag}"
        hl.data.materials.append(mat_headlight)
        add_box(f"Taillight_{tag}", (side * 0.68, 2.28, 0.74), (0.32, 0.06, 0.14), mat_taillight, bevel=0.01)

    if is_taxi:
        mat_taxi = make_mat("TaxiSign", (0.96, 0.80, 0.16), roughness=0.35)
        add_box("TaxiRoofSign", (0, 0.05, 1.66), (0.58, 0.24, 0.18), mat_taxi, bevel=0.02)

    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    print(f"Exported vehicle with 1970s cockpit: {out_path}")


def main():
    build_sedan("mateo_sedan_1974.glb", (0.18, 0.42, 0.56), (0.90, 0.88, 0.80), is_taxi=False)
    build_sedan("hector_taxi_1974.glb", (0.90, 0.86, 0.72), (0.16, 0.46, 0.50), is_taxi=True)


if __name__ == "__main__":
    main()
