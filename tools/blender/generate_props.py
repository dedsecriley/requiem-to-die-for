"""
WARSAW — Blender 5.3 Period 1976 Puerto Solís Environment Prop Generator
Generates tropical coastal vegetation, 1976 interior furniture, rotary phone,
transistor radio, market crates, café furniture, and Warsaw Motor Works signage.
"""

import math
import os
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "props"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.6, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def export_glb(filename):
    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True)
    print(f"Exported prop: {out_path}")


def gen_palm_tree():
    clear_scene()
    mat_trunk = make_mat("PalmTrunk", (0.42, 0.33, 0.24), roughness=0.9)
    mat_frond = make_mat("PalmFrond", (0.16, 0.44, 0.18), roughness=0.65)
    # Curved segmented trunk
    for i in range(8):
        z = i * 0.85 + 0.42
        x = math.sin(i * 0.22) * 0.45
        r = 0.26 - i * 0.016
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=r, depth=0.92, location=(x, 0, z), rotation=(0, math.cos(i * 0.22) * 0.08, 0))
        seg = bpy.context.active_object
        seg.data.materials.append(mat_trunk)
    top_x = math.sin(7 * 0.22) * 0.45
    top_z = 7.0
    # 7 arching palm fronds
    for f in range(7):
        ang = (f / 7.0) * math.tau
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(top_x + math.cos(ang) * 1.35, math.sin(ang) * 1.35, top_z - 0.15))
        frond = bpy.context.active_object
        frond.scale = (2.6, 0.55, 0.06)
        frond.rotation_euler = (0, 0.35, ang)
        frond.data.materials.append(mat_frond)
    export_glb("palm_tree.glb")


def gen_rotary_phone():
    clear_scene()
    mat_body = make_mat("BakeliteBlack", (0.08, 0.08, 0.09), roughness=0.25)
    mat_dial = make_mat("DialCream", (0.88, 0.85, 0.76), roughness=0.3)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.06))
    base = bpy.context.active_object
    base.scale = (0.18, 0.20, 0.11)
    base.data.materials.append(mat_body)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.055, depth=0.02, location=(0, -0.07, 0.11), rotation=(0.65, 0, 0))
    bpy.context.active_object.data.materials.append(mat_dial)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.024, depth=0.22, location=(0, 0.02, 0.145), rotation=(0, math.pi / 2, 0))
    bpy.context.active_object.data.materials.append(mat_body)
    export_glb("rotary_phone.glb")


def gen_transistor_radio():
    clear_scene()
    mat_wood = make_mat("RadioWood", (0.44, 0.26, 0.14), roughness=0.5)
    mat_metal = make_mat("RadioChrome", (0.78, 0.80, 0.82), roughness=0.2, metallic=0.9)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.09))
    b = bpy.context.active_object
    b.scale = (0.28, 0.10, 0.18)
    b.data.materials.append(mat_wood)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.005, depth=0.42, location=(0.11, 0, 0.35), rotation=(0, 0.18, 0))
    bpy.context.active_object.data.materials.append(mat_metal)
    export_glb("transistor_radio.glb")


def gen_therapy_armchair():
    clear_scene()
    mat_fabric = make_mat("WarmUpholstery", (0.46, 0.36, 0.26), roughness=0.85)
    mat_wood = make_mat("WalnutWood", (0.32, 0.20, 0.12), roughness=0.55)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.42))
    s = bpy.context.active_object
    s.scale = (0.76, 0.72, 0.22)
    s.data.materials.append(mat_fabric)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.30, 0.82))
    bk = bpy.context.active_object
    bk.scale = (0.76, 0.16, 0.68)
    bk.data.materials.append(mat_fabric)
    for side in (-1, 1):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.36, 0.0, 0.58))
        arm = bpy.context.active_object
        arm.scale = (0.12, 0.68, 0.32)
        arm.data.materials.append(mat_fabric)
        for fy in (-0.28, 0.28):
            bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.03, depth=0.32, location=(side * 0.30, fy, 0.16))
            bpy.context.active_object.data.materials.append(mat_wood)
    export_glb("therapy_armchair.glb")


def gen_market_crate():
    clear_scene()
    mat_crate = make_mat("WoodCrate", (0.58, 0.44, 0.28), roughness=0.85)
    mat_mango = make_mat("Mango", (0.92, 0.54, 0.12), roughness=0.45)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.22))
    c = bpy.context.active_object
    c.scale = (0.78, 0.54, 0.44)
    c.data.materials.append(mat_crate)
    for ix in (-0.22, 0.0, 0.22):
        for iy in (-0.12, 0.12):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.085, location=(ix, iy, 0.46))
            m = bpy.context.active_object
            m.scale = (1.15, 0.9, 0.85)
            m.data.materials.append(mat_mango)
    export_glb("market_crate_mangoes.glb")


def gen_cafe_table_set():
    clear_scene()
    mat_iron = make_mat("WroughtIron", (0.12, 0.13, 0.14), roughness=0.45, metallic=0.8)
    mat_top = make_mat("CafeTileTop", (0.86, 0.80, 0.68), roughness=0.35)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.48, depth=0.05, location=(0, 0, 0.74))
    bpy.context.active_object.data.materials.append(mat_top)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.04, depth=0.72, location=(0, 0, 0.36))
    bpy.context.active_object.data.materials.append(mat_iron)
    for side in (-0.75, 0.75):
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.22, depth=0.04, location=(side, 0, 0.45))
        bpy.context.active_object.data.materials.append(mat_iron)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side + (0.18 if side > 0 else -0.18), 0, 0.68))
        bk = bpy.context.active_object
        bk.scale = (0.04, 0.38, 0.44)
        bk.data.materials.append(mat_iron)
    export_glb("cafe_table_set.glb")


def gen_street_lamp():
    clear_scene()
    mat_pole = make_mat("LampPole", (0.24, 0.27, 0.28), roughness=0.5, metallic=0.7)
    mat_bulb = make_mat("WarmLamp", (1.0, 0.90, 0.68), roughness=0.1)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.08, depth=5.4, location=(0, 0, 2.7))
    bpy.context.active_object.data.materials.append(mat_pole)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.55, 0, 5.35))
    arm = bpy.context.active_object
    arm.scale = (1.2, 0.12, 0.10)
    arm.data.materials.append(mat_pole)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.18, location=(1.1, 0, 5.2))
    bpy.context.active_object.data.materials.append(mat_bulb)
    export_glb("street_lamp_1976.glb")


def gen_bed_iron():
    clear_scene()
    mat_iron = make_mat("IronFrame", (0.18, 0.18, 0.20), roughness=0.5, metallic=0.8)
    mat_sheet = make_mat("LinenSheet", (0.86, 0.84, 0.78), roughness=0.9)
    mat_blanket = make_mat("BlanketOlive", (0.36, 0.42, 0.36), roughness=0.9)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.44))
    m = bpy.context.active_object
    m.scale = (1.35, 2.05, 0.28)
    m.data.materials.append(mat_sheet)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0.35, 0.59))
    bl = bpy.context.active_object
    bl.scale = (1.37, 1.32, 0.06)
    bl.data.materials.append(mat_blanket)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -1.03, 0.70))
    hb = bpy.context.active_object
    hb.scale = (1.42, 0.06, 0.95)
    hb.data.materials.append(mat_iron)
    export_glb("bed_iron_1976.glb")


def main():
    gen_palm_tree()
    gen_rotary_phone()
    gen_transistor_radio()
    gen_therapy_armchair()
    gen_market_crate()
    gen_cafe_table_set()
    gen_street_lamp()
    gen_bed_iron()
    print("Generated all 1976 Puerto Solís props successfully.")


if __name__ == "__main__":
    main()
