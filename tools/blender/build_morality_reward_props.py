"""
Requiem to Die For — 1976 Puerto Solís Morality Reward & Community Props (Blender 5.3)
Generates period-accurate physical reward & civilian assistance props:
  - assets/props/prop_fruit_basket_1976.glb (woven wicker basket w/ mangoes, guavas & bananas)
  - assets/props/prop_produce_crate_1976.glb (slatted wooden market crate w/ fresh mangoes)
  - assets/props/prop_hibiscus_tea_1976.glb (chilled flor de jamaica tea pitcher & glasses on wood tray)
  - assets/props/prop_homemade_meal_1976.glb (clay dish wrapped in clean linen cloth)
  - assets/props/prop_thank_you_letter_1976.glb (folded 1976 cream stationery letter)
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "props"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.72, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, loc, scale, mat, rot=(0, 0, 0), bevel=0.008):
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


def add_sphere(name, loc, scale, mat, rot=(0, 0, 0), segs=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=10, radius=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported reward prop: {path}")


def build_fruit_basket():
    clear_scene()
    wicker = make_mat("WickerWeave", (0.58, 0.42, 0.22), roughness=0.86)
    wicker_rim = make_mat("WickerRim", (0.48, 0.34, 0.17), roughness=0.84)
    cloth = make_mat("LinenLiner", (0.90, 0.86, 0.76), roughness=0.90)
    mango_gold = make_mat("MangoGold", (0.92, 0.62, 0.14), roughness=0.38)
    mango_blush = make_mat("MangoBlush", (0.86, 0.34, 0.16), roughness=0.38)
    guava = make_mat("GuavaGreen", (0.46, 0.66, 0.24), roughness=0.44)
    banana = make_mat("BananaYellow", (0.94, 0.80, 0.18), roughness=0.45)

    # Woven basket body + braided rim + handle arch
    add_cyl("BasketBase", (0, 0, 0.085), 0.19, 0.17, wicker, verts=20)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.195, minor_radius=0.018, location=(0, 0, 0.17))
    rim = bpy.context.active_object
    rim.name = "BasketRim"
    rim.data.materials.append(wicker_rim)
    for p in rim.data.polygons:
        p.use_smooth = True

    bpy.ops.mesh.primitive_torus_add(major_radius=0.19, minor_radius=0.013, location=(0, 0, 0.17), rotation=(math.pi / 2, 0, 0))
    handle = bpy.context.active_object
    handle.name = "BasketHandle"
    handle.data.materials.append(wicker_rim)
    for p in handle.data.polygons:
        p.use_smooth = True

    add_cyl("LinenLiner", (0, 0, 0.145), 0.175, 0.04, cloth, verts=20)

    # Mangoes, guavas & bananas nestled inside
    add_sphere("Mango_1", (-0.07, 0.05, 0.195), (0.055, 0.044, 0.040), mango_gold, rot=(0.2, 0.3, 0.4))
    add_sphere("Mango_2", (0.06, 0.06, 0.200), (0.056, 0.045, 0.040), mango_blush, rot=(-0.2, -0.1, 0.8))
    add_sphere("Mango_3", (0.00, -0.06, 0.198), (0.054, 0.043, 0.039), mango_gold, rot=(0.1, -0.3, -0.5))
    add_sphere("Guava_1", (-0.09, -0.04, 0.188), (0.036, 0.036, 0.038), guava)
    add_sphere("Guava_2", (0.09, -0.03, 0.188), (0.035, 0.035, 0.037), guava)
    for i in range(4):
        ang = -0.35 + i * 0.22
        add_sphere(f"Banana_{i}", (-0.03 + i * 0.025, 0.01, 0.232), (0.018, 0.078, 0.020), banana, rot=(0.32, ang, 0.5))
    export_glb("prop_fruit_basket_1976.glb")


def build_produce_crate():
    clear_scene()
    wood = make_mat("CratePine", (0.52, 0.38, 0.22), roughness=0.88)
    mango = make_mat("CrateMango", (0.90, 0.56, 0.14), roughness=0.40)
    guava = make_mat("CrateGuava", (0.44, 0.64, 0.22), roughness=0.45)

    add_box("CrateBottom", (0, 0, 0.02), (0.56, 0.38, 0.03), wood)
    for sy in (-0.18, 0.18):
        add_box(f"CrateSide_{sy}", (0, sy, 0.15), (0.56, 0.025, 0.24), wood)
    for sx in (-0.27, 0.27):
        add_box(f"CrateEnd_{sx}", (sx, 0, 0.15), (0.025, 0.36, 0.24), wood)
    for ix in range(4):
        for iy in range(2):
            x = -0.17 + ix * 0.115
            y = -0.075 + iy * 0.15
            m = mango if (ix + iy) % 2 == 0 else guava
            add_sphere(f"Fruit_{ix}_{iy}", (x, y, 0.24), (0.056, 0.048, 0.044), m, rot=(0.15 * ix, 0.2 * iy, 0.3))
    export_glb("prop_produce_crate_1976.glb")


def build_hibiscus_tea():
    clear_scene()
    tray = make_mat("MahoganyTray", (0.34, 0.20, 0.12), roughness=0.58)
    hibiscus = make_mat("HibiscusRuby", (0.58, 0.06, 0.12), roughness=0.14)
    glass_rim = make_mat("GlassRim", (0.85, 0.90, 0.92), roughness=0.10, metallic=0.15)
    add_box("Tray", (0, 0, 0.015), (0.38, 0.26, 0.022), tray, bevel=0.005)
    add_cyl("Pitcher", (-0.07, 0.0, 0.135), 0.065, 0.22, hibiscus, verts=20)
    add_cyl("PitcherRim", (-0.07, 0.0, 0.248), 0.068, 0.014, glass_rim, verts=20)
    add_cyl("GlassA", (0.08, -0.05, 0.082), 0.036, 0.11, hibiscus, verts=16)
    add_cyl("GlassB", (0.09, 0.05, 0.082), 0.036, 0.11, hibiscus, verts=16)
    export_glb("prop_hibiscus_tea_1976.glb")


def build_homemade_meal():
    clear_scene()
    clay = make_mat("TerracottaClay", (0.64, 0.32, 0.18), roughness=0.68)
    linen = make_mat("CreamLinen", (0.91, 0.87, 0.77), roughness=0.90)
    add_cyl("ClayDish", (0, 0, 0.06), 0.155, 0.11, clay, verts=22)
    add_sphere("LinenWrap", (0, 0, 0.115), (0.16, 0.16, 0.045), linen)
    export_glb("prop_homemade_meal_1976.glb")


def build_thank_you_letter():
    clear_scene()
    paper = make_mat("CreamStationery", (0.94, 0.90, 0.80), roughness=0.88)
    seal = make_mat("RedWaxSeal", (0.62, 0.12, 0.12), roughness=0.35)
    add_box("Envelope", (0, 0, 0.008), (0.20, 0.13, 0.012), paper, bevel=0.002)
    add_cyl("WaxSeal", (0, 0, 0.016), 0.016, 0.006, seal, verts=14)
    export_glb("prop_thank_you_letter_1976.glb")


def main():
    build_fruit_basket()
    build_produce_crate()
    build_hibiscus_tea()
    build_homemade_meal()
    build_thank_you_letter()


if __name__ == "__main__":
    main()
