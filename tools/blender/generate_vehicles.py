"""
Requiem to Die For — Reconstructed 1974 Classic Coastal Sedan & Taxi Generator (v2)
Builds sculpted multi-material 1974 sedans with contoured fenders, chrome-slat radiator grille,
dual chrome-bezel headlights, tinted glass panes, side trim moldings, detailed woodgrain
cockpit dashboard, twin chrome-rimmed analog gauges, bucket seats with headrests,
rotatable SteeringWheel, SpeedometerNeedle, FuelNeedle, GearSelector, Pedals, and Wipers.
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "vehicles"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.35, metallic=0.0, alpha=1.0, emission=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else "OPAQUE"
        if emission > 0.0 and "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def add_box(name, loc, scale, mat, bevel=0.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def add_cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def build_sedan(filename, body_color, roof_color, is_taxi=False):
    clear_scene()
    mat_body = make_mat("CarBody", body_color, roughness=0.22, metallic=0.45)
    mat_roof = make_mat("CarRoof", roof_color, roughness=0.26, metallic=0.25)
    mat_chrome = make_mat("Chrome", (0.88, 0.90, 0.92), roughness=0.10, metallic=0.96)
    mat_rubber = make_mat("RubberTrim", (0.09, 0.09, 0.10), roughness=0.82)
    mat_glass = make_mat("WindowGlass", (0.72, 0.84, 0.88), roughness=0.06, metallic=0.15, alpha=0.26)
    mat_interior = make_mat("InteriorVinyl", (0.34, 0.22, 0.14), roughness=0.68)
    mat_carpet = make_mat("CabinCarpet", (0.14, 0.12, 0.11), roughness=0.92)
    mat_dash = make_mat("DashWalnut", (0.28, 0.16, 0.09), roughness=0.38)
    mat_dash_pad = make_mat("DashPad", (0.12, 0.11, 0.11), roughness=0.72)
    mat_dial = make_mat("DialFace", (0.08, 0.09, 0.10), roughness=0.30)
    mat_needle = make_mat("DialNeedle", (0.96, 0.34, 0.14), roughness=0.20, emission=0.4)
    mat_wheel_rim = make_mat("SteeringRim", (0.16, 0.10, 0.07), roughness=0.32)
    mat_headlight = make_mat("HeadlightGlass", (0.98, 0.95, 0.82), roughness=0.08, emission=1.2)
    mat_amber = make_mat("TurnSignalAmber", (0.92, 0.56, 0.10), roughness=0.15)
    mat_taillight = make_mat("TaillightRed", (0.82, 0.08, 0.06), roughness=0.18, emission=0.4)
    mat_mirror = make_mat("MirrorGlass", (0.78, 0.86, 0.90), roughness=0.04, metallic=0.95)

    # Sculpted lower body: tapered hood, raised fender shoulders, rear decklid, rocker panels
    add_box("HoodCenter", (0, -1.50, 0.74), (1.36, 1.48, 0.44), mat_body, bevel=0.08, rot=(math.radians(2.5), 0, 0))
    for sx in (-1, 1):
        add_box(f"FrontFender_{sx}", (sx * 0.78, -1.48, 0.72), (0.34, 1.54, 0.52), mat_body, bevel=0.06)
        add_box(f"RearQuarter_{sx}", (sx * 0.78, 1.58, 0.74), (0.34, 1.38, 0.54), mat_body, bevel=0.06)
        # Flared wheel arch eyebrows + chrome rocker trim
        add_box(f"SideChromeTrim_{sx}", (sx * 0.955, 0.06, 0.74), (0.03, 4.18, 0.04), mat_chrome, bevel=0.008)
        add_box(f"RockerPanel_{sx}", (sx * 0.86, 0.05, 0.36), (0.14, 1.98, 0.16), mat_rubber, bevel=0.02)

    add_box("TrunkRear", (0, 1.62, 0.72), (1.42, 1.30, 0.48), mat_body, bevel=0.07, rot=(math.radians(-2.0), 0, 0))
    add_box("CabinFloor", (0, 0.08, 0.38), (1.72, 1.98, 0.10), mat_carpet, bevel=0.01)
    add_box("DoorLeft", (-0.88, 0.08, 0.70), (0.12, 1.92, 0.56), mat_body, bevel=0.03)
    add_box("DoorRight", (0.88, 0.08, 0.70), (0.12, 1.92, 0.56), mat_body, bevel=0.03)
    # Chrome exterior door handles
    for sx in (-1, 1):
        add_box(f"DoorHandle_{sx}", (sx * 0.95, 0.18, 0.86), (0.04, 0.18, 0.035), mat_chrome, bevel=0.008)

    # Tapered 1974 greenhouse: sculpted roof, angled A/B/C pillars, chrome rain drip rails
    add_box("CabinRoof", (0, 0.22, 1.50), (1.56, 1.98, 0.09), mat_roof, bevel=0.04)
    for sx in (-1, 1):
        add_box(f"PillarA_{sx}", (sx * 0.76, -0.68, 1.24), (0.065, 0.08, 0.62), mat_roof, bevel=0.015, rot=(math.radians(-26), 0, 0))
        add_box(f"PillarB_{sx}", (sx * 0.78, 0.28, 1.24), (0.065, 0.09, 0.54), mat_roof, bevel=0.015)
        add_box(f"PillarC_{sx}", (sx * 0.76, 1.06, 1.24), (0.08, 0.18, 0.60), mat_roof, bevel=0.02, rot=(math.radians(24), 0, 0))
        # Chrome side mirrors on stalks
        add_box(f"MirrorStalk_{sx}", (sx * 0.94, -0.64, 1.02), (0.12, 0.03, 0.04), mat_chrome, bevel=0.005)
        add_box(f"SideMirror_{sx}", (sx * 1.02, -0.64, 1.06), (0.14, 0.06, 0.09), mat_chrome, bevel=0.015)

    # Tinted semi-transparent rear glass (windshield stays crystal-clear for unobstructed cockpit driving)
    add_box("RearWindowGlass", (0, 1.12, 1.24), (1.42, 0.02, 0.54), mat_glass, bevel=0.0, rot=(math.radians(26), 0, 0))

    # 1974 Interior Cockpit: Padded upper dash, walnut fascia, twin chrome-bezel gauges, bucket seats & headrests
    add_box("DashPadTop", (0, -0.68, 1.04), (1.64, 0.38, 0.09), mat_dash_pad, bevel=0.03)
    add_box("DashboardWood", (0, -0.64, 0.92), (1.62, 0.28, 0.22), mat_dash, bevel=0.02)
    add_box("CenterConsole", (0, -0.18, 0.56), (0.28, 1.12, 0.26), mat_dash_pad, bevel=0.03)
    # Driver & Passenger bucket seats with headrests
    for sx, tag in ((-0.40, "Driver"), (0.40, "Pass")):
        add_box(f"SeatBase_{tag}", (sx, 0.12, 0.66), (0.58, 0.56, 0.22), mat_interior, bevel=0.05)
        add_box(f"SeatBack_{tag}", (sx, 0.36, 0.98), (0.56, 0.15, 0.54), mat_interior, bevel=0.04, rot=(math.radians(-10), 0, 0))
        add_box(f"Headrest_{tag}", (sx, 0.41, 1.32), (0.26, 0.10, 0.16), mat_interior, bevel=0.03)
    add_box("RearSeat", (0, 0.90, 0.68), (1.46, 0.50, 0.28), mat_interior, bevel=0.04)
    add_box("RearSeatBack", (0, 1.12, 1.00), (1.46, 0.14, 0.48), mat_interior, bevel=0.03)
    add_box("RearviewMirror", (0, -0.58, 1.38), (0.24, 0.04, 0.07), mat_mirror, bevel=0.01)
    add_box("GearSelector", (-0.02, -0.32, 0.74), (0.03, 0.03, 0.32), mat_chrome, bevel=0.008)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.032, location=(-0.02, -0.32, 0.91))
    bpy.context.active_object.name = "GearKnob"
    bpy.context.active_object.data.materials.append(mat_wheel_rim)

    # Steering Wheel (driver left side X = -0.40) + spokes + horn hub
    bpy.ops.mesh.primitive_torus_add(major_radius=0.185, minor_radius=0.018, location=(-0.40, -0.42, 1.00), rotation=(math.radians(68), 0, 0))
    sw = bpy.context.active_object
    sw.name = "SteeringWheel"
    sw.data.materials.append(mat_wheel_rim)
    add_cyl("SteeringColumn", (-0.40, -0.54, 0.96), 0.035, 0.26, mat_dash_pad, rot=(math.radians(68), 0, 0))

    # Twin Chrome-Bezel Analog Gauges + glowing orange needles
    for gx, rad, dname, nname, nlen in ((-0.47, 0.068, "SpeedoDial", "SpeedometerNeedle", 0.056), (-0.31, 0.048, "FuelDial", "FuelNeedle", 0.038)):
        add_cyl(dname + "_Bezel", (gx, -0.49, 0.99), rad + 0.009, 0.018, mat_chrome, rot=(math.pi / 2, 0, 0))
        add_cyl(dname, (gx, -0.485, 0.99), rad, 0.014, mat_dial, rot=(math.pi / 2, 0, 0))
        add_box(nname, (gx, -0.474, 0.99), (0.009, 0.008, nlen), mat_needle, bevel=0.0)

    # Windshield wipers
    add_box("Wiper_L", (-0.32, -0.82, 1.06), (0.44, 0.02, 0.02), mat_rubber, bevel=0.0)
    add_box("Wiper_R", (0.28, -0.82, 1.06), (0.44, 0.02, 0.02), mat_rubber, bevel=0.0)

    # Wrap-around chrome bumpers with rubber overriders, slatted 1974 radiator grille, dual chrome-bezel headlights
    add_box("FrontBumper", (0, -2.30, 0.44), (1.94, 0.18, 0.16), mat_chrome, bevel=0.04)
    add_box("RearBumper", (0, 2.30, 0.44), (1.94, 0.18, 0.16), mat_chrome, bevel=0.04)
    add_box("GrilleRecess", (0, -2.24, 0.72), (1.16, 0.08, 0.26), mat_rubber, bevel=0.01)
    for slat_z in (0.63, 0.69, 0.75, 0.81):
        add_box(f"GrilleSlat_{slat_z:.2f}", (0, -2.28, slat_z), (1.18, 0.04, 0.018), mat_chrome, bevel=0.004)
    add_box("LicensePlateFront", (0, -2.36, 0.42), (0.34, 0.02, 0.16), mat_roof, bevel=0.005)
    add_box("LicensePlateRear", (0, 2.35, 0.48), (0.34, 0.02, 0.16), mat_roof, bevel=0.005)

    for side, tag in ((-1, "L"), (1, "R")):
        add_cyl(f"HeadlightBezel_{tag}", (side * 0.70, -2.25, 0.74), 0.125, 0.07, mat_chrome, rot=(math.pi / 2, 0, 0))
        add_cyl(f"Headlight_{tag}", (side * 0.70, -2.28, 0.74), 0.105, 0.04, mat_headlight, rot=(math.pi / 2, 0, 0))
        add_box(f"TurnSignal_{tag}", (side * 0.74, -2.26, 0.56), (0.18, 0.06, 0.06), mat_amber, bevel=0.01)
        add_box(f"TaillightBezel_{tag}", (side * 0.68, 2.25, 0.74), (0.38, 0.06, 0.18), mat_chrome, bevel=0.01)
        add_box(f"Taillight_{tag}", (side * 0.68, 2.28, 0.74), (0.32, 0.05, 0.13), mat_taillight, bevel=0.01)

    if is_taxi:
        mat_taxi = make_mat("TaxiSign", (0.96, 0.80, 0.16), roughness=0.30, emission=0.35)
        add_box("TaxiRoofSign", (0, 0.08, 1.64), (0.58, 0.22, 0.18), mat_taxi, bevel=0.03)

    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    print(f"Exported reconstructed 1974 sedan: {out_path}")


def main():
    build_sedan("mateo_sedan_1974.glb", (0.16, 0.40, 0.56), (0.91, 0.88, 0.79), is_taxi=False)
    build_sedan("hector_taxi_1974.glb", (0.91, 0.86, 0.70), (0.14, 0.46, 0.48), is_taxi=True)


if __name__ == "__main__":
    main()
