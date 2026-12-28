"""
Requiem to Die For — Complete Asset-First 3D Vietnam Battlefield, Weapon & Destruction Kit (Blender 5.3)
Follows Master Cinematic Palette (color_palette.json) & PBR Material Specs:
  1. assets/weapons/m16a1_service_rifle_1968.glb (1968 M16A1 w/ triangular forend, carry handle, 20-rd mag, grip at origin)
  2. cinematics/opening/environment/m1_helmet_1968.glb (US M1 steel-pot helmet w/ Mitchell leaf-camo band)
  3. cinematics/opening/environment/sandbag_bunker_1968.glb (curved stacked sandbag emplacement + ammo crates)
  4. cinematics/opening/environment/crater_mud_berm.glb (sculpted blast crater + wet mud puddle + charred stumps)
  5. cinematics/opening/environment/burning_hut_ruin.glb (charred collapsed bamboo/thatch hut w/ glowing ember rafters)
  6. cinematics/opening/environment/uh1_huey_wreckage.glb (downed battle-damaged UH-1 Huey fuselage & bent rotor)
  7. cinematics/opening/environment/uh1_huey_1970s.glb (airborne UH-1 Huey w/ MainRotor & TailRotor pivots)
  8. cinematics/opening/environment/vietnam_jungle_hut.glb, fallen_mossy_log.glb, concealed_pit_trap.glb,
     tropical_canopy_tree.glb, jungle_fern_clump.glb
"""

import math
import os
import bpy

ENV_DIR = os.path.abspath(os.path.join(os.getcwd(), "cinematics", "opening", "environment"))
WPN_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "weapons"))
os.makedirs(ENV_DIR, exist_ok=True)
os.makedirs(WPN_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.75, metallic=0.0, alpha=1.0, emission=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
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


def add_cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def export_glb(out_dir, filename):
    path = os.path.join(out_dir, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported 3D asset: {path}")


def build_m16a1_rifle():
    """Builds a period-accurate 1968 M16A1 service rifle (~0.99m total length).
    Origin (0,0,0) is right at the Pistol Grip so parenting to Hand_R places it cleanly in Wilhelm's grip!
    Barrel points along +Y in Blender (= -Z forward in Godot)."""
    clear_scene()
    parker = make_mat("ParkerizedSteel", (0.14, 0.15, 0.15), roughness=0.42, metallic=0.80)
    poly = make_mat("MatteBlackPolymer", (0.07, 0.07, 0.08), roughness=0.68, metallic=0.05)
    mag_steel = make_mat("AlumMagGrey", (0.22, 0.23, 0.22), roughness=0.46, metallic=0.72)
    sling = make_mat("CanvasSlingOD", (0.26, 0.29, 0.19), roughness=0.88)

    # Pistol grip at origin (angled back), receiver above it, buttstock -Y, triangular handguard & barrel +Y
    add_box("PistolGrip", (0, -0.01, -0.045), (0.028, 0.042, 0.105), poly, rot=(math.radians(18), 0, 0), bevel=0.006)
    add_box("LowerReceiver", (0, 0.05, 0.03), (0.036, 0.19, 0.058), parker, bevel=0.006)
    add_box("UpperReceiver", (0, 0.05, 0.075), (0.034, 0.20, 0.045), parker, bevel=0.006)
    # Signature M16A1 integrated carry handle
    add_box("CarryHandleTop", (0, 0.045, 0.118), (0.022, 0.155, 0.018), parker, bevel=0.004)
    add_box("CarryPostF", (0, 0.11, 0.10), (0.022, 0.022, 0.034), parker, bevel=0.003)
    add_box("CarryPostB", (0, -0.02, 0.10), (0.022, 0.024, 0.034), parker, bevel=0.003)
    # Straight 20-round aluminum box magazine (1968 Vietnam standard)
    add_box("Mag20Rd", (0, 0.115, -0.048), (0.024, 0.058, 0.135), mag_steel, rot=(math.radians(-8), 0, 0), bevel=0.004)
    # Fixed A1 triangular polymer buttstock
    add_box("Buttstock", (0, -0.18, 0.035), (0.036, 0.27, 0.095), poly, rot=(math.radians(4), 0, 0), bevel=0.008)
    add_box("Buttpad", (0, -0.315, 0.025), (0.038, 0.02, 0.125), poly, bevel=0.004)
    # Triangular M16A1 polymer handguard + pencil barrel + triangular front sight tower + 3-prong flash hider
    add_box("TriHandguard", (0, 0.28, 0.068), (0.044, 0.27, 0.052), poly, bevel=0.010)
    add_cyl("Barrel", (0, 0.48, 0.070), 0.009, 0.42, parker, rot=(math.pi / 2, 0, 0), verts=12)
    add_box("FrontSightAFrame", (0, 0.44, 0.108), (0.014, 0.042, 0.068), parker, rot=(math.radians(-12), 0, 0), bevel=0.002)
    add_cyl("FlashSuppressor", (0, 0.69, 0.070), 0.012, 0.048, parker, rot=(math.pi / 2, 0, 0), verts=12)
    add_box("CanvasSling", (0, 0.06, -0.02), (0.016, 0.56, 0.006), sling, rot=(math.radians(5), 0, 0), bevel=0.0)
    export_glb(WPN_DIR, "m16a1_service_rifle_1968.glb")


def build_m1_helmet():
    clear_scene()
    shell = make_mat("MitchellCamoOD", (0.23, 0.28, 0.17), roughness=0.82)
    band = make_mat("HelmetElasticBand", (0.18, 0.20, 0.14), roughness=0.88)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.135, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = "M1SteelPot"
    # Slice bottom half of sphere so it forms an authentic M1 helmet dome + flared brim
    bpy.ops.object.mode_set(mode="EDIT")
    import bmesh
    bm = bmesh.from_edit_mesh(obj.data)
    to_del = [f for f in bm.faces if f.calc_center_median().z < -0.015]
    bmesh.ops.delete(bm, geom=to_del, context="FACES")
    for v in bm.verts:
        if v.co.z < 0.01:
            v.co.x *= 1.08
            v.co.y *= 1.14
    bmesh.update_edit_mesh(obj.data)
    bpy.ops.object.mode_set(mode="OBJECT")
    sol = obj.modifiers.new("Sol", "SOLIDIFY")
    sol.thickness = 0.008
    bpy.ops.object.modifier_apply(modifier="Sol")
    obj.data.materials.append(shell)
    for p in obj.data.polygons:
        p.use_smooth = True
    add_cyl("CamoBand", (0, 0, 0.025), 0.138, 0.022, band, verts=20)
    export_glb(ENV_DIR, "m1_helmet_1968.glb")


def build_sandbag_bunker_and_crater():
    # 1. Stacked Sandbag Defensive Bunker + Ammo Crates
    clear_scene()
    burlap = make_mat("WetBurlapSandbag", (0.42, 0.36, 0.25), roughness=0.92)
    crate = make_mat("ODAmmoCrate", (0.22, 0.25, 0.16), roughness=0.80)
    for row in range(4):
        z = 0.11 + row * 0.20
        n_bags = 6
        for i in range(n_bags):
            ang = -0.55 + (i / (n_bags - 1)) * 1.10 + (0.08 if row % 2 == 1 else 0.0)
            bx = math.sin(ang) * 2.2
            by = math.cos(ang) * 1.1 - 0.8
            add_box(f"Bag_{row}_{i}", (bx, by, z), (0.68, 0.36, 0.21), burlap, rot=(0, 0, -ang), bevel=0.06)
    add_box("AmmoCrateA", (-0.8, -0.55, 0.22), (0.75, 0.42, 0.44), crate, rot=(0, 0, 0.25), bevel=0.02)
    add_box("AmmoCrateB", (0.7, -0.60, 0.18), (0.62, 0.38, 0.36), crate, rot=(0, 0, -0.4), bevel=0.02)
    export_glb(ENV_DIR, "sandbag_bunker_1968.glb")

    # 2. Mud Blast Crater + Glossy Puddle + Charred Splintered Tree Stumps
    clear_scene()
    mud = make_mat("ScorchedCraterMud", (0.19, 0.15, 0.11), roughness=0.72)
    water = make_mat("MuddyCraterWater", (0.22, 0.18, 0.13), roughness=0.08, metallic=0.15)
    charred = make_mat("CharredWood", (0.09, 0.08, 0.07), roughness=0.92)
    bpy.ops.mesh.primitive_torus_add(major_radius=2.1, minor_radius=0.42, major_segments=20, minor_segments=10, location=(0, 0, 0.12))
    berm = bpy.context.active_object
    berm.name = "CraterBerm"
    berm.scale = (1.0, 1.0, 0.65)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    berm.data.materials.append(mud)
    for p in berm.data.polygons:
        p.use_smooth = True
    add_cyl("CraterPuddle", (0, 0, 0.04), 1.75, 0.05, water, verts=20)
    add_cyl("ShatteredStumpA", (-2.3, 0.6, 0.65), 0.22, 1.35, charred, rot=(0.18, -0.12, 0), verts=9)
    add_cyl("ShatteredStumpB", (2.1, -0.8, 0.45), 0.18, 0.95, charred, rot=(-0.24, 0.15, 0), verts=8)
    export_glb(ENV_DIR, "crater_mud_berm.glb")


def build_burning_ruin_and_huey_wreck():
    # 1. Charred Burning Hut Ruin w/ Glowing Ember Rafters
    clear_scene()
    char = make_mat("CharredTimber", (0.10, 0.08, 0.07), roughness=0.92)
    ember = make_mat("GlowingEmbers", (0.96, 0.36, 0.08), roughness=0.35, emission=3.2)
    thatch = make_mat("BurntThatch", (0.18, 0.14, 0.10), roughness=0.95)
    for sx in (-2.2, 2.2):
        for sy in (-1.6, 1.6):
            add_cyl(f"CharPost_{sx}_{sy}", (sx, sy, 0.95), 0.11, 1.9, char, rot=(sx * 0.04, sy * 0.03, 0), verts=8)
    add_box("CollapsedDeck", (0, 0, 0.45), (4.8, 3.6, 0.14), char, rot=(0.08, -0.06, 0.04))
    add_box("CollapsedRoofL", (-1.1, 0.2, 1.45), (3.2, 3.4, 0.18), thatch, rot=(0.45, 0.32, 0.12))
    for i in range(5):
        add_box(f"EmberBeam_{i}", (-1.6 + i * 0.8, -0.3 + (i % 2) * 0.5, 0.75 + i * 0.18), (0.12, 2.8, 0.12), ember if i % 2 == 0 else char, rot=(0.25 * i, -0.3, 0.4 * i))
    export_glb(ENV_DIR, "burning_hut_ruin.glb")

    # 2. Downed Battle-Damaged UH-1 Huey Wreckage
    clear_scene()
    od_burnt = make_mat("ScorchedHueyOD", (0.15, 0.16, 0.12), roughness=0.78, metallic=0.25)
    metal = make_mat("TwistedMetal", (0.11, 0.11, 0.12), roughness=0.52, metallic=0.75)
    ember = make_mat("EngineFireCore", (0.98, 0.42, 0.10), roughness=0.25, emission=3.5)
    add_box("WreckCabin", (0, 0, 1.15), (2.25, 4.3, 1.5), od_burnt, rot=(0.18, 0.34, 0.12), bevel=0.14)
    add_box("WreckNose", (0.15, 2.5, 0.85), (1.85, 1.5, 1.0), od_burnt, rot=(-0.15, 0.34, 0.12), bevel=0.16)
    add_box("SeveredTail", (-0.8, -4.6, 0.65), (0.58, 4.8, 0.62), od_burnt, rot=(-0.22, -0.18, 0.45), bevel=0.08)
    add_box("EngineFireGlow", (0.1, -0.4, 1.85), (1.1, 1.6, 0.55), ember, rot=(0.18, 0.34, 0.12), bevel=0.08)
    add_box("BentBladeA", (0.2, 0.2, 2.15), (0.45, 5.4, 0.05), metal, rot=(0.28, 0.15, 0.6), bevel=0.01)
    add_box("BentBladeB", (-0.4, -0.3, 1.65), (0.45, 4.8, 0.05), metal, rot=(-0.38, -0.22, -0.5), bevel=0.01)
    export_glb(ENV_DIR, "uh1_huey_wreckage.glb")


def build_uh1_huey():
    clear_scene()
    od = make_mat("HueyOliveDrab", (0.22, 0.25, 0.17), roughness=0.62, metallic=0.28)
    dark = make_mat("HueyMetalDark", (0.12, 0.13, 0.13), roughness=0.42, metallic=0.78)
    glass = make_mat("HueyCanopy", (0.18, 0.24, 0.25), roughness=0.10, metallic=0.25)
    stripe = make_mat("HueyTipYellow", (0.86, 0.68, 0.18), roughness=0.45)

    add_box("CabinBody", (0, 0.0, 1.85), (2.25, 4.40, 1.55), od, bevel=0.18)
    add_box("NoseCone", (0, 2.75, 1.45), (1.92, 1.65, 1.05), od, rot=(math.radians(-16), 0, 0), bevel=0.22)
    add_box("CockpitGlass", (0, 2.25, 2.10), (1.88, 1.35, 0.78), glass, rot=(math.radians(-30), 0, 0), bevel=0.06)
    add_box("EngineCowling", (0, -0.55, 2.82), (1.35, 2.55, 0.72), od, bevel=0.12)
    add_cyl("ExhaustPipe", (0, -2.05, 2.85), 0.24, 0.75, dark, rot=(math.pi / 2, 0, 0), verts=14)
    add_box("TailBoom", (0, -4.95, 2.05), (0.62, 5.80, 0.68), od, bevel=0.10)
    add_box("TailFin", (0, -7.85, 2.85), (0.18, 1.15, 2.10), od, rot=(math.radians(-18), 0, 0), bevel=0.04)
    add_box("TailElevators", (0, -6.20, 2.05), (2.60, 0.52, 0.10), od, bevel=0.02)

    for sx in (-1.18, 1.18):
        add_cyl(f"Skid_{sx}", (sx, 0.45, 0.16), 0.06, 4.85, dark, rot=(math.pi / 2, 0, 0), verts=10)
        add_cyl(f"StrutF_{sx}", (sx * 0.86, 1.45, 0.78), 0.045, 1.35, dark, rot=(0, sx * -0.22, 0), verts=8)
        add_cyl(f"StrutB_{sx}", (sx * 0.86, -0.75, 0.78), 0.045, 1.35, dark, rot=(0, sx * -0.22, 0), verts=8)

    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0, 0.15, 3.55))
    main_pivot = bpy.context.active_object
    main_pivot.name = "MainRotor"
    mast = add_cyl("RotorMast", (0, 0.15, 3.25), 0.10, 0.65, dark, verts=12)
    mast.parent = main_pivot
    mast.matrix_parent_inverse = main_pivot.matrix_world.inverted()
    blade = add_box("MainBlade", (0, 0.15, 3.55), (0.48, 11.6, 0.05), dark, bevel=0.01)
    blade.parent = main_pivot
    blade.matrix_parent_inverse = main_pivot.matrix_world.inverted()
    for sy in (-5.55, 5.55):
        tip = add_box(f"BladeTip_{sy}", (0, 0.15 + sy, 3.55), (0.49, 0.45, 0.055), stripe, bevel=0.0)
        tip.parent = main_pivot
        tip.matrix_parent_inverse = main_pivot.matrix_world.inverted()

    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(-0.22, -7.95, 3.45))
    tail_pivot = bpy.context.active_object
    tail_pivot.name = "TailRotor"
    tblade = add_box("TailBlade", (-0.22, -7.95, 3.45), (0.05, 0.22, 2.25), dark, bevel=0.005)
    tblade.parent = tail_pivot
    tblade.matrix_parent_inverse = tail_pivot.matrix_world.inverted()
    export_glb(ENV_DIR, "uh1_huey_1970s.glb")


def build_vietnam_hut_log_trap_and_foliage():
    # Intact Hut
    clear_scene()
    bamboo = make_mat("WeatheredBamboo", (0.42, 0.34, 0.22), roughness=0.88)
    thatch = make_mat("PalmThatch", (0.36, 0.30, 0.18), roughness=0.94)
    timber = make_mat("DarkStilt", (0.24, 0.18, 0.12), roughness=0.90)
    for sx in (-2.4, 0.0, 2.4):
        for sy in (-1.8, 1.8):
            add_cyl(f"Stilt_{sx}_{sy}", (sx, sy, 0.45), 0.11, 0.90, timber, verts=8)
    add_box("HutFloor", (0, 0, 0.92), (5.2, 4.0, 0.14), timber)
    add_box("WallBack", (0, -1.85, 2.10), (5.0, 0.16, 2.25), bamboo)
    add_box("WallLeft", (-2.45, 0, 2.10), (0.16, 3.8, 2.25), bamboo)
    add_box("WallRight", (2.45, 0, 2.10), (0.16, 3.8, 2.25), bamboo)
    add_box("WallFrontL", (-1.55, 1.85, 2.10), (1.9, 0.16, 2.25), bamboo)
    add_box("WallFrontR", (1.55, 1.85, 2.10), (1.9, 0.16, 2.25), bamboo)
    add_box("ThatchF", (0, 1.35, 3.85), (6.2, 3.4, 0.24), thatch, rot=(math.radians(-36), 0, 0), bevel=0.04)
    add_box("ThatchB", (0, -1.35, 3.85), (6.2, 3.4, 0.24), thatch, rot=(math.radians(36), 0, 0), bevel=0.04)
    add_box("RidgePole", (0, 0, 4.82), (6.3, 0.24, 0.24), timber)
    export_glb(ENV_DIR, "vietnam_jungle_hut.glb")

    # Fallen Mossy Log
    clear_scene()
    bark = make_mat("WetLogBark", (0.24, 0.18, 0.12), roughness=0.86)
    moss = make_mat("JungleMoss", (0.20, 0.30, 0.15), roughness=0.92)
    add_cyl("LogTrunk", (0, 0, 0.34), 0.34, 5.2, bark, rot=(0, math.pi / 2, 0.08), verts=14)
    add_box("MossCap1", (-0.8, 0.05, 0.62), (1.8, 0.42, 0.12), moss, bevel=0.04)
    add_box("MossCap2", (1.1, -0.04, 0.60), (1.5, 0.38, 0.12), moss, bevel=0.04)
    for i in range(4):
        add_cyl(f"Root_{i}", (-2.55, (i - 1.5) * 0.28, 0.28), 0.08, 1.1, bark, rot=(0.3 * (i - 1.5), 1.1, 0), verts=8)
    export_glb(ENV_DIR, "fallen_mossy_log.glb")

    # Concealed Pit Trap
    clear_scene()
    earth = make_mat("PitEarth", (0.18, 0.14, 0.10), roughness=0.95)
    bamboo = make_mat("TrapBamboo", (0.36, 0.32, 0.18), roughness=0.84)
    fern = make_mat("TrapFern", (0.16, 0.28, 0.13), roughness=0.72)
    add_box("PitVoid", (0, 0, -0.85), (2.4, 2.4, 1.7), earth, bevel=0.0)
    for i in range(6):
        add_cyl(f"CoverPole_{i}", (-0.9 + i * 0.36, 0, 0.04), 0.03, 2.3, bamboo, rot=(math.pi / 2, 0, 0.06 * i), verts=8)
    for i in range(5):
        add_box(f"CoverLeaf_{i}", (-0.7 + i * 0.35, (i % 2 - 0.5) * 0.5, 0.08), (0.65, 1.4, 0.03), fern, rot=(0, 0, 0.2 * i), bevel=0.0)
    export_glb(ENV_DIR, "concealed_pit_trap.glb")

    # Lush Volumetric Jungle Tree
    clear_scene()
    bark = make_mat("CanopyBark", (0.22, 0.17, 0.12), roughness=0.92)
    leaf_dark = make_mat("CanopyLeafDark", (0.11, 0.21, 0.10), roughness=0.72)
    leaf_mid = make_mat("CanopyLeafMid", (0.16, 0.28, 0.13), roughness=0.66)
    leaf_lit = make_mat("CanopyLeafLit", (0.22, 0.33, 0.15), roughness=0.62)
    add_cyl("TrunkLower", (0, 0, 2.2), 0.26, 4.4, bark, rot=(0.04, -0.03, 0), verts=10)
    add_cyl("TrunkUpper", (0.14, 0.12, 5.4), 0.17, 3.0, bark, rot=(-0.06, 0.05, 0), verts=10)
    for idx, (loc, rot, rad, lmat) in enumerate([
        ((0.9, 0.6, 6.8), (0.5, -0.4, 0.4), 1.85, leaf_dark),
        ((-1.0, 0.5, 6.5), (-0.4, 0.5, -0.3), 1.75, leaf_mid),
        ((0.2, -1.1, 6.9), (0.4, 0.3, 0.2), 1.65, leaf_dark),
        ((0.0, 0.1, 7.8), (0.0, 0.0, 0.0), 2.15, leaf_lit),
        ((-0.7, -0.8, 7.2), (0.2, -0.2, 0.1), 1.55, leaf_mid),
    ]):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=rad, location=loc, rotation=rot)
        obj = bpy.context.active_object
        obj.name = f"CanopyCluster_{idx}"
        obj.scale = (1.18, 1.08, 0.62)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        obj.data.materials.append(lmat)
        for p in obj.data.polygons:
            p.use_smooth = True
    export_glb(ENV_DIR, "tropical_canopy_tree.glb")

    # 12-Frond Jungle Fern
    clear_scene()
    fern_a = make_mat("JungleFernDark", (0.13, 0.24, 0.11), roughness=0.62)
    fern_b = make_mat("JungleFernMid", (0.19, 0.32, 0.14), roughness=0.58)
    for i in range(12):
        ang = (i / 12.0) * math.tau
        dx, dy = math.cos(ang), math.sin(ang)
        add_box(f"FernInner_{i}", (dx * 0.42, dy * 0.42, 0.42), (0.85, 0.24, 0.025), fern_a if i % 2 == 0 else fern_b, rot=(0, -0.42, ang), bevel=0.0)
        add_box(f"FernTip_{i}", (dx * 0.92, dy * 0.92, 0.34), (0.62, 0.16, 0.02), fern_b, rot=(0, 0.38, ang), bevel=0.0)
    export_glb(ENV_DIR, "jungle_fern_clump.glb")


def main():
    build_m16a1_rifle()
    build_m1_helmet()
    build_sandbag_bunker_and_crater()
    build_burning_ruin_and_huey_wreck()
    build_uh1_huey()
    build_vietnam_hut_log_trap_and_foliage()


if __name__ == "__main__":
    main()
