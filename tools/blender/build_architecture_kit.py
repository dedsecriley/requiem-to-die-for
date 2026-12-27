"""
Requiem to Die For — 1976 Puerto Solís 3D Architecture & Street Detailing Kit (Blender 5.3)
Replaces primitive BoxMesh buildings and props with genuine multi-material, pitched-roof,
recessed-window, louvered-shutter 1976 coastal architectural modules and realistic street props.
Exports to assets/architecture/*.glb.
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "architecture"))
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
    for p in obj.data.polygons:
        p.use_smooth = False
    return obj


def add_cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def add_shuttered_window(prefix, loc, mat_frame, mat_shutter, mat_glass, rot_z=0.0):
    """Builds a recessed 1976 coastal window with timber frame, stone sill, glass pane, and louvered shutters."""
    x, y, z = loc
    add_box(f"{prefix}_Frame", (x, y, z), (1.35, 0.16, 1.45), mat_frame, rot=(0, 0, rot_z), bevel=0.015)
    add_box(f"{prefix}_Glass", (x, y + 0.03, z), (1.12, 0.04, 1.22), mat_glass, rot=(0, 0, rot_z), bevel=0.0)
    add_box(f"{prefix}_Sill", (x, y + 0.12, z - 0.76), (1.50, 0.24, 0.10), mat_frame, rot=(0, 0, rot_z), bevel=0.015)
    for side in (-1, 1):
        ox = side * 0.86 * math.cos(rot_z)
        oy = side * 0.86 * math.sin(rot_z)
        add_box(f"{prefix}_Shutter_{side}", (x + ox, y + oy + 0.06, z), (0.44, 0.06, 1.40), mat_shutter, rot=(0, 0, rot_z), bevel=0.01)


def add_terracotta_gable_roof(prefix, center_xy, base_z, width_x, depth_y, pitch_h, mat_tile, mat_wood):
    """Builds a pitched Spanish terracotta roof with overhanging eaves, ridge cap, and barrel ribs."""
    cx, cy = center_xy
    slope_len = math.hypot(depth_y * 0.54, pitch_h)
    ang = math.atan2(pitch_h, depth_y * 0.54)
    # Front and rear pitched planes (^ A-frame gable roof!)
    add_box(f"{prefix}_SlopeF", (cx, cy + depth_y * 0.26, base_z + pitch_h * 0.5), (width_x + 0.9, slope_len, 0.16), mat_tile, rot=(-ang, 0, 0), bevel=0.02)
    add_box(f"{prefix}_SlopeB", (cx, cy - depth_y * 0.26, base_z + pitch_h * 0.5), (width_x + 0.9, slope_len, 0.16), mat_tile, rot=(ang, 0, 0), bevel=0.02)
    add_box(f"{prefix}_Ridge", (cx, cy, base_z + pitch_h + 0.06), (width_x + 0.96, 0.28, 0.22), mat_tile, bevel=0.04)
    # Terracotta barrel-tile ribs across roof span
    n_ribs = max(6, int(width_x / 0.65))
    for i in range(n_ribs):
        rx = cx - width_x * 0.48 + (width_x * 0.96) * (i / max(1, n_ribs - 1))
        add_box(f"{prefix}_RibF_{i}", (rx, cy + depth_y * 0.26, base_z + pitch_h * 0.5 + 0.08), (0.10, slope_len, 0.09), mat_tile, rot=(-ang, 0, 0), bevel=0.02)
        add_box(f"{prefix}_RibB_{i}", (rx, cy - depth_y * 0.26, base_z + pitch_h * 0.5 + 0.08), (0.10, slope_len, 0.09), mat_tile, rot=(ang, 0, 0), bevel=0.02)
    # Exposed wooden eave fascia beams
    add_box(f"{prefix}_EaveF", (cx, cy + depth_y * 0.52, base_z - 0.04), (width_x + 0.9, 0.14, 0.20), mat_wood, bevel=0.01)
    add_box(f"{prefix}_EaveB", (cx, cy - depth_y * 0.52, base_z - 0.04), (width_x + 0.9, 0.14, 0.20), mat_wood, bevel=0.01)


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported 1976 architecture asset: {path}")


def build_cafe_solis():
    clear_scene()
    stucco = make_mat("CafeStucco", (0.91, 0.82, 0.68), roughness=0.88)
    plinth = make_mat("StonePlinth", (0.52, 0.48, 0.43), roughness=0.92)
    tile = make_mat("TerracottaTile", (0.68, 0.31, 0.20), roughness=0.72)
    wood = make_mat("DarkTimber", (0.30, 0.20, 0.13), roughness=0.58)
    shutter = make_mat("CoastalTealShutter", (0.18, 0.44, 0.46), roughness=0.65)
    glass = make_mat("StoreGlass", (0.68, 0.80, 0.82), roughness=0.08, metallic=0.15)
    awning_a = make_mat("AwningTerra", (0.76, 0.28, 0.18), roughness=0.85)
    awning_b = make_mat("AwningCream", (0.94, 0.90, 0.80), roughness=0.85)
    sign_bg = make_mat("CafeSignBoard", (0.14, 0.24, 0.26), roughness=0.45)

    # Main 1976 corner cafe body (10m x 7m x 4.2m) + stone base plinth & molded cornice
    add_box("Plinth", (0, 0, 0.30), (10.2, 7.2, 0.60), plinth)
    add_box("MainWall", (0, 0, 2.35), (10.0, 7.0, 3.60), stucco)
    add_box("Cornice", (0, 0, 4.20), (10.3, 7.3, 0.24), plinth)
    add_terracotta_gable_roof("CafeRoof", (0, 0), 4.30, 10.0, 7.0, 1.45, tile, wood)

    # Front timber veranda deck + columns + striped 1976 canvas awning
    add_box("VerandaDeck", (0, 4.6, 0.12), (10.2, 2.4, 0.24), plinth)
    for cx in (-4.6, -1.6, 1.6, 4.6):
        add_box(f"Column_{cx}", (cx, 5.5, 1.80), (0.20, 0.20, 3.20), wood, bevel=0.02)
    for i in range(9):
        ax = -4.0 + i * 1.0
        add_box(f"AwningStripe_{i}", (ax, 4.65, 3.25), (0.98, 2.45, 0.08), awning_a if i % 2 == 0 else awning_b, rot=(math.radians(16), 0, 0), bevel=0.01)

    # Storefront recessed windows, wooden double door & signage fascia
    add_box("DoorFrame", (0, 3.52, 1.45), (1.75, 0.18, 2.55), wood)
    add_box("DoorGlass", (0, 3.55, 1.65), (1.30, 0.04, 1.80), glass, bevel=0.0)
    add_shuttered_window("WinL", (-3.1, 3.52, 2.15), wood, shutter, glass)
    add_shuttered_window("WinR", (3.1, 3.52, 2.15), wood, shutter, glass)
    add_box("SignFascia", (0, 5.55, 3.68), (5.8, 0.14, 0.68), sign_bg, bevel=0.02)
    export_glb("bldg_cafe_solis.glb")


def build_clinic_ruiz():
    clear_scene()
    stucco = make_mat("ClinicStucco", (0.93, 0.90, 0.84), roughness=0.86)
    trim = make_mat("ClinicTrim", (0.68, 0.64, 0.58), roughness=0.82)
    tile = make_mat("TerracottaTile", (0.66, 0.32, 0.22), roughness=0.72)
    wood = make_mat("CedarWood", (0.34, 0.22, 0.14), roughness=0.52)
    shutter = make_mat("ClinicShutter", (0.24, 0.38, 0.34), roughness=0.68)
    glass = make_mat("ClinicGlass", (0.76, 0.86, 0.88), roughness=0.08)

    add_box("Plinth", (0, 0, 0.28), (11.2, 8.2, 0.56), trim)
    add_box("MainWall", (0, 0, 2.45), (11.0, 8.0, 3.90), stucco)
    add_box("Cornice", (0, 0, 4.45), (11.3, 8.3, 0.22), trim)
    add_terracotta_gable_roof("ClinicRoof", (0, 0), 4.55, 11.0, 8.0, 1.55, tile, wood)

    # Shaded coastal clinic portico
    add_box("PorticoFloor", (0, 5.1, 0.14), (6.4, 2.3, 0.28), trim)
    add_box("PorticoRoof", (0, 5.1, 3.45), (6.6, 2.5, 0.20), tile)
    for cx in (-2.9, -1.1, 1.1, 2.9):
        add_cyl(f"Col_{cx}", (cx, 6.0, 1.82), 0.13, 3.25, stucco)
    add_shuttered_window("WinL", (-3.8, 4.02, 2.25), wood, shutter, glass)
    add_shuttered_window("WinR", (3.8, 4.02, 2.25), wood, shutter, glass)
    export_glb("bldg_clinic_ruiz.glb")


def build_market_rosa():
    clear_scene()
    wood = make_mat("MarketTimber", (0.36, 0.24, 0.14), roughness=0.74)
    tile = make_mat("MarketTile", (0.68, 0.33, 0.21), roughness=0.75)
    stone = make_mat("MarketFloor", (0.64, 0.59, 0.52), roughness=0.90)
    crate = make_mat("CrateWood", (0.58, 0.44, 0.26), roughness=0.84)
    mango = make_mat("Mangoes", (0.90, 0.56, 0.14), roughness=0.45)
    lime = make_mat("Limes", (0.28, 0.62, 0.20), roughness=0.48)
    papaya = make_mat("Papayas", (0.82, 0.36, 0.16), roughness=0.46)

    # Open-air 1976 timber market pavilion (8m x 5m)
    add_box("FloorPad", (0, 0, 0.08), (8.4, 5.4, 0.16), stone)
    for px in (-3.8, 0.0, 3.8):
        for py in (-2.3, 2.3):
            add_box(f"Post_{px}_{py}", (px, py, 1.70), (0.22, 0.22, 3.20), wood, bevel=0.02)
    add_terracotta_gable_roof("MarketRoof", (0, 0), 3.30, 8.2, 5.2, 1.15, tile, wood)

    # Tiered wooden produce counters & fruit crates
    add_box("CounterMain", (0, -0.4, 0.55), (6.4, 1.2, 0.92), wood, bevel=0.02)
    for i, (cx, fmat) in enumerate(((-2.2, mango), (-0.75, lime), (0.75, papaya), (2.2, mango))):
        add_box(f"Crate_{i}", (cx, -0.35, 1.18), (1.15, 0.80, 0.34), crate, rot=(math.radians(12), 0, 0), bevel=0.015)
        add_box(f"Produce_{i}", (cx, -0.34, 1.32), (0.98, 0.64, 0.16), fmat, rot=(math.radians(12), 0, 0), bevel=0.04)
    export_glb("bldg_market_rosa.glb")


def build_warsaw_garage():
    clear_scene()
    cinder = make_mat("Cinderblock", (0.58, 0.57, 0.54), roughness=0.92)
    rust_roof = make_mat("CorrugatedRoof", (0.44, 0.34, 0.28), roughness=0.78, metallic=0.42)
    steel = make_mat("SteelBeam", (0.24, 0.26, 0.28), roughness=0.48, metallic=0.80)
    sign_wood = make_mat("WeatheredSign", (0.22, 0.25, 0.28), roughness=0.72)
    warm_lamp = make_mat("GarageLamp", (0.98, 0.84, 0.52), roughness=0.2, emission=2.2)

    # 2-bay 1976 cinderblock coastal workshop (14m x 9m, open front bays!)
    add_box("BackWall", (0, -4.4, 2.35), (14.2, 0.32, 4.70), cinder)
    add_box("LeftWall", (-7.0, 0, 2.35), (0.32, 9.0, 4.70), cinder)
    add_box("RightWall", (7.0, 0, 2.35), (0.32, 9.0, 4.70), cinder)
    add_box("CenterPier", (0.0, 4.35, 2.35), (0.65, 0.45, 4.70), cinder)
    add_box("FrontLintel", (0.0, 4.35, 4.30), (14.2, 0.45, 0.85), cinder)
    # Corrugated sloped gable roof
    add_terracotta_gable_roof("GarageRoof", (0, 0), 4.70, 14.4, 9.4, 1.35, rust_roof, steel)
    # Signboard & exterior gooseneck work lamps
    add_box("WarsawSign", (0, 4.65, 4.45), (7.6, 0.14, 0.95), sign_wood, bevel=0.02)
    for lx in (-3.5, 3.5):
        add_cyl(f"WorkLamp_{lx}", (lx, 4.82, 4.15), 0.16, 0.12, warm_lamp)
    export_glb("bldg_warsaw_garage.glb")


def build_realistic_palm():
    clear_scene()
    bark = make_mat("PalmBark", (0.42, 0.33, 0.24), roughness=0.90)
    frond = make_mat("PalmFrond", (0.18, 0.42, 0.18), roughness=0.62)
    coconut = make_mat("Coconut", (0.36, 0.24, 0.12), roughness=0.72)

    # Gracefully curved 9-segment tapered palm trunk (7.2m tall)
    z = 0.0
    for i in range(10):
        t = i / 9.0
        r_bot = 0.26 * (1.0 - t * 0.48)
        curve_x = math.sin(t * 1.2) * 0.55
        tilt = math.cos(t * 1.2) * 0.14
        add_cyl(f"Trunk_{i}", (curve_x, 0, z + 0.38), r_bot, 0.82, bark, rot=(0, tilt, 0), verts=10)
        z += 0.72

    crown = (math.sin(1.2) * 0.55, 0.0, z)
    # Coconuts nestled at crown
    for a in range(4):
        ang = a * math.pi * 0.5
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, location=(crown[0] + math.cos(ang) * 0.22, math.sin(ang) * 0.22, crown[2] - 0.15))
        bpy.context.active_object.data.materials.append(coconut)

    # 12 arched feathered palm fronds radiating naturally
    for i in range(12):
        ang = (i / 12.0) * math.tau
        pitch = 0.25 if i % 2 == 0 else 0.58
        # Inner frond blade + drooping outer tip
        dx, dy = math.cos(ang), math.sin(ang)
        add_box(f"FrondIn_{i}", (crown[0] + dx * 1.15, dy * 1.15, crown[2] + 0.35 - pitch * 0.3), (2.2, 0.46, 0.04), frond, rot=(0, pitch - 0.15, ang), bevel=0.01)
        add_box(f"FrondOut_{i}", (crown[0] + dx * 2.55, dy * 2.55, crown[2] - 0.15 - pitch * 0.5), (1.7, 0.32, 0.03), frond, rot=(0, pitch + 0.42, ang), bevel=0.01)
    export_glb("prop_palm_realistic.glb")


def build_streetlamp_and_bench():
    # 1. 1976 Coastal Streetlamp
    clear_scene()
    iron = make_mat("GalvanizedPole", (0.28, 0.31, 0.33), roughness=0.46, metallic=0.82)
    glow = make_mat("WarmSodiumBulb", (1.0, 0.82, 0.46), roughness=0.15, emission=3.0)
    add_cyl("PoleBase", (0, 0, 0.35), 0.16, 0.70, iron, verts=12)
    add_cyl("PoleShaft", (0, 0, 3.10), 0.07, 5.20, iron, verts=12)
    add_box("GooseArm", (0, 0.65, 5.75), (0.08, 1.35, 0.08), iron, rot=(math.radians(-12), 0, 0), bevel=0.01)
    add_cyl("LampHood", (0, 1.30, 5.82), 0.24, 0.12, iron, verts=14)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, location=(0, 1.30, 5.70))
    bpy.context.active_object.data.materials.append(glow)
    export_glb("prop_streetlamp_1976.glb")

    # 2. 1976 Coastal Timber & Cast-Iron Bench (fits InteractionAnchor seat height 0.45m!)
    clear_scene()
    cast = make_mat("CastIron", (0.16, 0.18, 0.19), roughness=0.45, metallic=0.85)
    slat = make_mat("HardwoodSlat", (0.44, 0.28, 0.16), roughness=0.62)
    for sx in (-0.72, 0.72):
        add_box(f"LegF_{sx}", (sx, 0.22, 0.22), (0.07, 0.07, 0.44), cast)
        add_box(f"LegB_{sx}", (sx, -0.22, 0.45), (0.07, 0.07, 0.90), cast)
        add_box(f"Arm_{sx}", (sx, 0.0, 0.62), (0.07, 0.52, 0.06), cast)
    for sy in (-0.16, 0.0, 0.16):
        add_box(f"SeatSlat_{sy}", (0, sy, 0.44), (1.68, 0.12, 0.04), slat, bevel=0.008)
    for sz in (0.64, 0.80):
        add_box(f"BackSlat_{sz}", (0, -0.24, sz), (1.68, 0.04, 0.12), slat, rot=(math.radians(-10), 0, 0), bevel=0.008)
    export_glb("prop_bench_1976.glb")


def main():
    build_cafe_solis()
    build_clinic_ruiz()
    build_market_rosa()
    build_warsaw_garage()
    build_realistic_palm()
    build_streetlamp_and_bench()


if __name__ == "__main__":
    main()
