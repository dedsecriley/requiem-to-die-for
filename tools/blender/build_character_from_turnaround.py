"""
Requiem to Die For — Genuine 3D Character Builder (MakeHuman CC0 + Nano Banana 4-View Projection)
Adapts the official MakeHuman CC0 anatomical quad human mesh (makehuman_base.obj) to
Nano Banana 4-view orthographic turnaround sheets (Front, Left, Right, Back):
1. Auto-crops all 4 orthographic views from the turnaround PNG with silhouette edge-padding.
2. Normal-weighted Cycles EMIT projection-bakes a seamless UV albedo texture directly from
   all 4 Nano Banana views onto MakeHuman's UV map.
3. Adds 3D wire-frame glasses where canonical (Wilhelm, Dr. Elena Ruiz).
4. Skins the realistic human mesh to the 17-bone humanoid armature with automatic heat weights.
5. Adds facial shape keys + bakes all 19 locomotion & conversational animations.
6. Exports production GLB to assets/characters/<id>.glb.
"""

import math
import os
import sys
import numpy as np
import bpy
from mathutils import Vector, Euler

ROOT = os.getcwd()
BASE_OBJ = os.path.join(ROOT, "assets", "source_meshes", "makehuman_body_only.obj")
TURNAROUND_DIR = os.path.join(ROOT, "art", "turnarounds")
TEX_DIR = os.path.join(ROOT, "assets", "characters", "textures")
OUT_DIR = os.path.join(ROOT, "assets", "characters")
TMP_DIR = os.path.join(ROOT, ".tools_cache", "turnaround_slices")
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(TMP_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def slice_and_crop_turnaround(turnaround_path, cid):
    """Slices a 4-panel horizontal turnaround PNG into tight, edge-padded Front/Left/Right/Back PNGs."""
    img = bpy.data.images.load(turnaround_path, check_existing=False)
    w, h = img.size
    pixels = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)

    # Estimate background color from top-left corner
    bg_rgb = pixels[-4:, :4, :3].mean(axis=(0, 1))
    panel_w = w // 4
    names = ["front", "left", "right", "back"]
    out_paths = {}

    for idx, pname in enumerate(names):
        panel = pixels[:, idx * panel_w : (idx + 1) * panel_w, :].copy()
        diff = np.linalg.norm(panel[:, :, :3] - bg_rgb, axis=2)
        mask = diff > 0.055
        ys, xs = np.where(mask)
        if len(ys) < 100 or len(xs) < 100:
            cropped = panel
        else:
            y0, y1 = max(0, int(ys.min()) - 2), min(h, int(ys.max()) + 3)
            x0, x1 = max(0, int(xs.min()) - 2), min(panel_w, int(xs.max()) + 3)
            cropped = panel[y0:y1, x0:x1, :].copy()
            cmask = mask[y0:y1, x0:x1]
            # Edge-extend foreground colors into background pixels so projection never samples grey fringe
            ch, cw = cmask.shape
            for row in range(ch):
                fg_cols = np.where(cmask[row])[0]
                if len(fg_cols) == 0:
                    continue
                left_c, right_c = fg_cols[0], fg_cols[-1]
                if left_c > 0:
                    cropped[row, :left_c, :3] = cropped[row, left_c, :3]
                if right_c < cw - 1:
                    cropped[row, right_c + 1 :, :3] = cropped[row, right_c, :3]
                cropped[row, :, 3] = 1.0

        ch, cw = cropped.shape[:2]
        out_img = bpy.data.images.new(f"{cid}_{pname}", width=cw, height=ch, alpha=False)
        out_img.pixels = cropped.reshape(-1).tolist()
        out_file = os.path.join(TMP_DIR, f"{cid}_{pname}.png")
        out_img.filepath_raw = out_file
        out_img.file_format = "PNG"
        out_img.save()
        bpy.data.images.remove(out_img)
        out_paths[pname] = out_file

    return out_paths


def build_projection_material(mesh_obj, slices):
    """Creates a normal-weighted 4-view orthographic projection shader for Cycles EMIT baking."""
    verts = np.array([v.co[:] for v in mesh_obj.data.vertices], dtype=np.float32)
    min_x, max_x = float(verts[:, 0].min()), float(verts[:, 0].max())
    min_y, max_y = float(verts[:, 1].min()), float(verts[:, 1].max())
    min_z, max_z = float(verts[:, 2].min()), float(verts[:, 2].max())
    dx = max(max_x - min_x, 0.001)
    dy = max(max_y - min_y, 0.001)
    dz = max(max_z - min_z, 0.001)

    mat = bpy.data.materials.new("ProjBakeMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(n_emit.outputs["Emission"], n_out.inputs["Surface"])

    n_geo = nt.nodes.new("ShaderNodeNewGeometry")
    n_sep_p = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(n_geo.outputs["Position"], n_sep_p.inputs["Vector"])

    n_sep_n = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(n_geo.outputs["Normal"], n_sep_n.inputs["Vector"])

    def map_01(sock, lo, hi, flip=False):
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.clamp = True
        mr.inputs["From Min"].default_value = lo
        mr.inputs["From Max"].default_value = hi
        mr.inputs["To Min"].default_value = 1.0 if flip else 0.0
        mr.inputs["To Max"].default_value = 0.0 if flip else 1.0
        nt.links.new(sock, mr.inputs["Value"])
        return mr.outputs["Result"]

    u_front = map_01(n_sep_p.outputs["X"], min_x, max_x, flip=False)
    u_back = map_01(n_sep_p.outputs["X"], min_x, max_x, flip=True)
    u_left = map_01(n_sep_p.outputs["Y"], min_y, max_y, flip=False)
    u_right = map_01(n_sep_p.outputs["Y"], min_y, max_y, flip=True)
    v_z = map_01(n_sep_p.outputs["Z"], min_z, max_z, flip=False)

    def sample_view(img_path, u_sock):
        comb = nt.nodes.new("ShaderNodeCombineXYZ")
        nt.links.new(u_sock, comb.inputs["X"])
        nt.links.new(v_z, comb.inputs["Y"])
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(img_path, check_existing=False)
        tex.extension = "EXTEND"
        nt.links.new(comb.outputs["Vector"], tex.inputs["Vector"])
        return tex.outputs["Color"]

    c_front = sample_view(slices["front"], u_front)
    c_back = sample_view(slices["back"], u_back)
    c_left = sample_view(slices["left"], u_left)
    c_right = sample_view(slices["right"], u_right)

    # Front vs Back switch based on Normal.Y (> 0 is Back, <= 0 is Front)
    n_gt_y = nt.nodes.new("ShaderNodeMath")
    n_gt_y.operation = "GREATER_THAN"
    n_gt_y.inputs[1].default_value = 0.0
    nt.links.new(n_sep_n.outputs["Y"], n_gt_y.inputs[0])

    mix_fb = nt.nodes.new("ShaderNodeMix")
    mix_fb.data_type = "RGBA"
    nt.links.new(n_gt_y.outputs["Value"], mix_fb.inputs["Factor"])
    nt.links.new(c_front, mix_fb.inputs["A"])
    nt.links.new(c_back, mix_fb.inputs["B"])

    # Right vs Left switch based on Normal.X (> 0 is Left, <= 0 is Right)
    n_gt_x = nt.nodes.new("ShaderNodeMath")
    n_gt_x.operation = "GREATER_THAN"
    n_gt_x.inputs[1].default_value = 0.0
    nt.links.new(n_sep_n.outputs["X"], n_gt_x.inputs[0])

    mix_lr = nt.nodes.new("ShaderNodeMix")
    mix_lr.data_type = "RGBA"
    nt.links.new(n_gt_x.outputs["Value"], mix_lr.inputs["Factor"])
    nt.links.new(c_right, mix_lr.inputs["A"])
    nt.links.new(c_left, mix_lr.inputs["B"])

    # Blend FB and LR smoothly using |Normal.X| vs |Normal.Y|
    abs_x = nt.nodes.new("ShaderNodeMath")
    abs_x.operation = "ABSOLUTE"
    nt.links.new(n_sep_n.outputs["X"], abs_x.inputs[0])

    abs_y = nt.nodes.new("ShaderNodeMath")
    abs_y.operation = "ABSOLUTE"
    nt.links.new(n_sep_n.outputs["Y"], abs_y.inputs[0])

    side_blend = nt.nodes.new("ShaderNodeMapRange")
    side_blend.clamp = True
    side_blend.inputs["From Min"].default_value = 0.55
    side_blend.inputs["From Max"].default_value = 0.88
    side_blend.inputs["To Min"].default_value = 0.0
    side_blend.inputs["To Max"].default_value = 1.0
    nt.links.new(abs_x.outputs["Value"], side_blend.inputs["Value"])

    mix_final = nt.nodes.new("ShaderNodeMix")
    mix_final.data_type = "RGBA"
    nt.links.new(side_blend.outputs["Result"], mix_final.inputs["Factor"])
    nt.links.new(mix_fb.outputs["Result"], mix_final.inputs["A"])
    nt.links.new(mix_lr.outputs["Result"], mix_final.inputs["B"])

    nt.links.new(mix_final.outputs["Result"], n_emit.inputs["Color"])
    return mat


def bake_albedo_texture(mesh_obj, proj_mat, cid, res=1024):
    mesh_obj.data.materials.clear()
    mesh_obj.data.materials.append(proj_mat)

    bake_img = bpy.data.images.new(f"{cid}_albedo", width=res, height=res, alpha=False)
    nt = proj_mat.node_tree
    target_node = nt.nodes.new("ShaderNodeTexImage")
    target_node.image = bake_img
    nt.nodes.active = target_node

    bpy.context.scene.render.engine = "CYCLES"
    bpy.context.scene.cycles.device = "CPU"
    bpy.context.scene.cycles.samples = 1
    bpy.context.scene.render.bake.margin = 8

    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.ops.object.bake(type="EMIT")

    tex_path = os.path.join(TEX_DIR, f"{cid}_albedo.png")
    bake_img.filepath_raw = tex_path
    bake_img.file_format = "PNG"
    bake_img.save()
    return tex_path


def apply_final_pbr_material(mesh_obj, tex_path, cid):
    mat = bpy.data.materials.new(f"{cid}_PBR")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(tex_path, check_existing=False)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.74
    bsdf.inputs["Metallic"].default_value = 0.0
    mesh_obj.data.materials.clear()
    mesh_obj.data.materials.append(mat)


def build_humanoid_armature(cid, height_m=1.80):
    arm_data = bpy.data.armatures.new(cid + "_Armature")
    arm_obj = bpy.data.objects.new(cid + "_Rig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    s = height_m / 1.80
    bones_spec = [
        ("Hips", None, (0, 0, 0.94 * s), (0, 0, 1.06 * s)),
        ("Spine", "Hips", (0, 0, 1.06 * s), (0, 0, 1.24 * s)),
        ("Chest", "Spine", (0, 0, 1.24 * s), (0, 0, 1.44 * s)),
        ("Neck", "Chest", (0, 0, 1.44 * s), (0, 0, 1.54 * s)),
        ("Head", "Neck", (0, 0, 1.54 * s), (0, 0, 1.78 * s)),
        ("UpperArm.L", "Chest", (0.17 * s, 0, 1.43 * s), (0.31 * s, 0, 1.22 * s)),
        ("LowerArm.L", "UpperArm.L", (0.31 * s, 0, 1.22 * s), (0.44 * s, 0, 1.02 * s)),
        ("Hand.L", "LowerArm.L", (0.44 * s, 0, 1.02 * s), (0.51 * s, 0, 0.92 * s)),
        ("UpperArm.R", "Chest", (-0.17 * s, 0, 1.43 * s), (-0.31 * s, 0, 1.22 * s)),
        ("LowerArm.R", "UpperArm.R", (-0.31 * s, 0, 1.22 * s), (-0.44 * s, 0, 1.02 * s)),
        ("Hand.R", "LowerArm.R", (-0.44 * s, 0, 1.02 * s), (-0.51 * s, 0, 0.92 * s)),
        ("UpperLeg.L", "Hips", (0.10 * s, 0, 0.93 * s), (0.11 * s, 0, 0.50 * s)),
        ("LowerLeg.L", "UpperLeg.L", (0.11 * s, 0, 0.50 * s), (0.11 * s, 0, 0.08 * s)),
        ("Foot.L", "LowerLeg.L", (0.11 * s, 0, 0.08 * s), (0.11 * s, -0.14 * s, 0.02 * s)),
        ("UpperLeg.R", "Hips", (-0.10 * s, 0, 0.93 * s), (-0.11 * s, 0, 0.50 * s)),
        ("LowerLeg.R", "UpperLeg.R", (-0.11 * s, 0, 0.50 * s), (-0.11 * s, 0, 0.08 * s)),
        ("Foot.R", "LowerLeg.R", (-0.11 * s, 0, 0.08 * s), (-0.11 * s, -0.14 * s, 0.02 * s)),
    ]

    ebones = {}
    for bname, parent, head, tail in bones_spec:
        b = arm_data.edit_bones.new(bname)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = ebones[parent]
        ebones[bname] = b

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def add_facial_shape_keys(mesh_obj, height_m):
    s = height_m / 1.80
    mesh_obj.shape_key_add(name="Basis", from_mix=False)
    for sk_name, dz in [
        ("Smile", 0.008 * s),
        ("Frown", -0.007 * s),
        ("MouthOpen", -0.014 * s),
        ("Blink", -0.006 * s),
        ("Distressed", -0.009 * s),
    ]:
        sk = mesh_obj.shape_key_add(name=sk_name, from_mix=False)
        for v in sk.data:
            if sk_name in ("Smile", "Frown", "MouthOpen") and 1.56 * s < v.co.z < 1.62 * s and v.co.y < -0.06 * s and abs(v.co.x) < 0.04 * s:
                v.co.z += dz
            elif sk_name in ("Blink", "Distressed") and 1.64 * s < v.co.z < 1.69 * s and v.co.y < -0.06 * s and abs(v.co.x) < 0.055 * s:
                v.co.z += dz


def add_glasses_mesh(arm_obj, height_m):
    s = height_m / 1.80
    mat_metal = bpy.data.materials.new("GlassesFrame")
    mat_metal.use_nodes = True
    bsdf = mat_metal.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.68, 0.62, 0.48, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.85
    bsdf.inputs["Roughness"].default_value = 0.25

    parts = []
    for side in (-1, 1):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.022 * s, minor_radius=0.0022 * s, location=(side * 0.033 * s, -0.118 * s, 1.662 * s), rotation=(math.pi / 2, 0, 0))
        o = bpy.context.active_object
        o.data.materials.append(mat_metal)
        parts.append(o)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.119 * s, 1.664 * s))
    br = bpy.context.active_object
    br.scale = (0.022 * s, 0.003 * s, 0.003 * s)
    bpy.ops.object.transform_apply(scale=True)
    br.data.materials.append(mat_metal)
    parts.append(br)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    glasses = bpy.context.active_object
    glasses.name = "GlassesMesh"
    vg = glasses.vertex_groups.new(name="Head")
    vg.add([v.index for v in glasses.data.vertices], 1.0, "REPLACE")
    glasses.parent = arm_obj
    mod = glasses.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
    return glasses


def create_animations(arm_obj):
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")

    def set_rot(bname, deg_xyz, frame):
        pb = arm_obj.pose.bones.get(bname)
        if not pb:
            return
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = Euler([math.radians(a) for a in deg_xyz], "XYZ")
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    def set_loc(bname, xyz, frame):
        pb = arm_obj.pose.bones.get(bname)
        if not pb:
            return
        pb.location = Vector(xyz)
        pb.keyframe_insert(data_path="location", frame=frame)

    def reset_pose():
        for pb in arm_obj.pose.bones:
            pb.rotation_mode = "XYZ"
            pb.rotation_euler = Euler((0, 0, 0), "XYZ")
            pb.location = Vector((0, 0, 0))

    # Relax MakeHuman A-pose arms downward naturally (+26 deg Z for L, -26 deg Z for R)
    base_arm = {"UpperArm.L": (0, 0, 26), "UpperArm.R": (0, 0, -26)}

    anims = {
        "Idle": [
            (1, {**base_arm, "Chest": (1, 0, 0), "Head": (0, 0, 0)}),
            (25, {**base_arm, "Chest": (-1.5, 0, 0), "Head": (1.5, 2, 0)}),
            (50, {**base_arm, "Chest": (1, 0, 0), "Head": (0, 0, 0)}),
        ],
        "Walk": [
            (1, {**base_arm, "UpperLeg.L": (22, 0, 0), "LowerLeg.L": (-8, 0, 0), "UpperLeg.R": (-20, 0, 0), "LowerLeg.R": (-18, 0, 0), "UpperArm.L": (-14, 0, -24), "UpperArm.R": (16, 0, 24)}),
            (12, {**base_arm, "UpperLeg.L": (0, 0, 0), "LowerLeg.L": (-4, 0, 0), "UpperLeg.R": (0, 0, 0), "LowerLeg.R": (-24, 0, 0)}),
            (24, {**base_arm, "UpperLeg.L": (-20, 0, 0), "LowerLeg.L": (-18, 0, 0), "UpperLeg.R": (22, 0, 0), "LowerLeg.R": (-8, 0, 0), "UpperArm.L": (16, 0, -24), "UpperArm.R": (-14, 0, 24)}),
            (36, {**base_arm, "UpperLeg.L": (0, 0, 0), "LowerLeg.L": (-24, 0, 0), "UpperLeg.R": (0, 0, 0), "LowerLeg.R": (-4, 0, 0)}),
            (48, {**base_arm, "UpperLeg.L": (22, 0, 0), "LowerLeg.L": (-8, 0, 0), "UpperLeg.R": (-20, 0, 0), "LowerLeg.R": (-18, 0, 0), "UpperArm.L": (-14, 0, -24), "UpperArm.R": (16, 0, 24)}),
        ],
        "Sprint": [
            (1, {"Spine": (10, 0, 0), "UpperLeg.L": (38, 0, 0), "LowerLeg.L": (-16, 0, 0), "UpperLeg.R": (-32, 0, 0), "LowerLeg.R": (-42, 0, 0), "UpperArm.L": (-30, 0, -24), "LowerArm.L": (45, 0, 0), "UpperArm.R": (32, 0, 24), "LowerArm.R": (45, 0, 0)}),
            (10, {"Spine": (10, 0, 0), "UpperLeg.L": (-32, 0, 0), "LowerLeg.L": (-42, 0, 0), "UpperLeg.R": (38, 0, 0), "LowerLeg.R": (-16, 0, 0), "UpperArm.L": (32, 0, -24), "LowerArm.L": (45, 0, 0), "UpperArm.R": (-30, 0, 24), "LowerArm.R": (45, 0, 0)}),
            (20, {"Spine": (10, 0, 0), "UpperLeg.L": (38, 0, 0), "LowerLeg.L": (-16, 0, 0), "UpperLeg.R": (-32, 0, 0), "LowerLeg.R": (-42, 0, 0), "UpperArm.L": (-30, 0, -24), "LowerArm.L": (45, 0, 0), "UpperArm.R": (32, 0, 24), "LowerArm.R": (45, 0, 0)}),
        ],
        "Sit": [
            (1, {**base_arm, "UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0)}),
            (30, {**base_arm, "UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Chest": (2, 0, 0)}),
        ],
        "Drive": [
            (1, {"UpperLeg.L": (76, 0, 0), "LowerLeg.L": (-62, 0, 0), "UpperLeg.R": (76, 0, 0), "LowerLeg.R": (-62, 0, 0), "UpperArm.L": (48, 0, -18), "LowerArm.L": (28, 0, -10), "UpperArm.R": (48, 0, 18), "LowerArm.R": (28, 0, 10)}),
            (30, {"UpperLeg.L": (76, 0, 0), "LowerLeg.L": (-62, 0, 0), "UpperLeg.R": (76, 0, 0), "LowerLeg.R": (-62, 0, 0), "UpperArm.L": (48, 0, -16), "LowerArm.L": (30, 0, -8), "UpperArm.R": (48, 0, 16), "LowerArm.R": (30, 0, 8)}),
        ],
        "Converse": [
            (1, {"Head": (0, 4, 0), "UpperArm.L": (20, 0, -20), "LowerArm.L": (42, 0, 0), "UpperArm.R": (14, 0, 20), "LowerArm.R": (30, 0, 0)}),
            (20, {"Head": (3, -5, 0), "UpperArm.L": (14, 0, -18), "LowerArm.L": (34, 0, 0), "UpperArm.R": (26, 0, 18), "LowerArm.R": (48, 0, 0)}),
            (40, {"Head": (0, 4, 0), "UpperArm.L": (20, 0, -20), "LowerArm.L": (42, 0, 0), "UpperArm.R": (14, 0, 20), "LowerArm.R": (30, 0, 0)}),
        ],
        "ConverseOpen": [
            (1, {"Spine": (4, 0, 0), "Head": (0, 5, 0), "UpperArm.L": (22, 0, -12), "LowerArm.L": (46, 0, 0), "UpperArm.R": (22, 0, 12), "LowerArm.R": (46, 0, 0)}),
            (20, {"Spine": (6, 0, 0), "Head": (3, -5, 0), "UpperArm.L": (30, 0, -4), "LowerArm.L": (38, 0, 0), "UpperArm.R": (30, 0, 4), "LowerArm.R": (38, 0, 0)}),
            (40, {"Spine": (4, 0, 0), "Head": (0, 5, 0), "UpperArm.L": (22, 0, -12), "LowerArm.L": (46, 0, 0), "UpperArm.R": (22, 0, 12), "LowerArm.R": (46, 0, 0)}),
        ],
        "ConverseEmphatic": [
            (1, {"Spine": (7, 2, 0), "UpperArm.R": (34, 0, 16), "LowerArm.R": (56, 0, 0), "UpperArm.L": (12, 0, -22)}),
            (18, {"Spine": (10, -2, 0), "UpperArm.R": (46, 0, 12), "LowerArm.R": (42, 0, 0), "UpperArm.L": (18, 0, -20)}),
            (36, {"Spine": (7, 2, 0), "UpperArm.R": (34, 0, 16), "LowerArm.R": (56, 0, 0), "UpperArm.L": (12, 0, -22)}),
        ],
        "SitListen": [
            (1, {**base_arm, "UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (6, 0, 0), "Head": (4, 5, 3)}),
            (22, {**base_arm, "UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (8, 0, 0), "Head": (9, 3, 2)}),
            (44, {**base_arm, "UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (6, 0, 0), "Head": (4, 5, 3)}),
        ],
        "SitLeanIn": [
            (1, {"UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (16, 0, 0), "Head": (-6, 0, 0), "UpperArm.L": (36, 0, -18), "LowerArm.L": (48, 0, 0), "UpperArm.R": (36, 0, 18), "LowerArm.R": (48, 0, 0)}),
            (24, {"UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (20, 0, 0), "Head": (-4, -3, 0), "UpperArm.L": (42, 0, -14), "LowerArm.L": (42, 0, 0), "UpperArm.R": (42, 0, 14), "LowerArm.R": (42, 0, 0)}),
            (48, {"UpperLeg.L": (84, 0, 0), "LowerLeg.L": (-84, 0, 0), "UpperLeg.R": (84, 0, 0), "LowerLeg.R": (-84, 0, 0), "Spine": (16, 0, 0), "Head": (-6, 0, 0), "UpperArm.L": (36, 0, -18), "LowerArm.L": (48, 0, 0), "UpperArm.R": (36, 0, 18), "LowerArm.R": (48, 0, 0)}),
        ],
        "Wave": [
            (1, {"UpperArm.L": (0, 0, -24), "UpperArm.R": (96, 0, 8), "LowerArm.R": (32, 0, 12)}),
            (12, {"UpperArm.L": (0, 0, -24), "UpperArm.R": (102, 0, 18), "LowerArm.R": (22, 0, -12)}),
            (24, {"UpperArm.L": (0, 0, -24), "UpperArm.R": (96, 0, 8), "LowerArm.R": (32, 0, 12)}),
        ],
        "Hug": [
            (1, {"Spine": (8, 0, 0), "UpperArm.L": (54, 0, -8), "LowerArm.L": (52, 0, 0), "UpperArm.R": (54, 0, 8), "LowerArm.R": (52, 0, 0)}),
            (30, {"Spine": (10, 0, 0), "UpperArm.L": (58, 0, -4), "LowerArm.L": (58, 0, 0), "UpperArm.R": (58, 0, 4), "LowerArm.R": (58, 0, 0)}),
        ],
        "AdjustGlasses": [
            (1, {**base_arm}),
            (16, {"Head": (-3, 0, 0), "UpperArm.L": (0, 0, -24), "UpperArm.R": (66, 0, 12), "LowerArm.R": (82, 0, 0)}),
            (32, {**base_arm}),
        ],
        "Awaken": [
            (1, {**base_arm, "Hips": (-75, 0, 0), "Head": (10, 0, 0)}),
            (24, {**base_arm, "Hips": (-10, 0, 0), "Spine": (12, 0, 0), "Head": (-6, 0, 0)}),
            (48, {**base_arm, "Hips": (0, 0, 0), "Spine": (4, 0, 0), "Head": (0, 0, 0)}),
        ],
        "PointDirection": [
            (1, {"Spine": (4, -10, 0), "Head": (0, -12, 0), "UpperArm.R": (78, 0, 4), "UpperArm.L": (0, 0, -24)}),
            (24, {"Spine": (6, -14, 0), "Head": (2, -16, 0), "UpperArm.R": (84, 0, 2), "UpperArm.L": (0, 0, -24)}),
            (44, {"Spine": (4, -10, 0), "Head": (0, -12, 0), "UpperArm.R": (78, 0, 4), "UpperArm.L": (0, 0, -24)}),
        ],
        "HandOnHeart": [
            (1, {"Spine": (5, 0, 0), "Head": (4, 0, 0), "UpperArm.R": (42, 0, 14), "LowerArm.R": (84, 0, 0), "UpperArm.L": (0, 0, -24)}),
            (24, {"Spine": (7, 0, 0), "Head": (7, 2, 0), "UpperArm.R": (46, 0, 16), "LowerArm.R": (88, 0, 0), "UpperArm.L": (0, 0, -24)}),
            (44, {"Spine": (5, 0, 0), "Head": (4, 0, 0), "UpperArm.R": (42, 0, 14), "LowerArm.R": (84, 0, 0), "UpperArm.L": (0, 0, -24)}),
        ],
        "ShrugWarm": [
            (1, {"Head": (0, 0, 4), "UpperArm.L": (16, 0, -12), "LowerArm.L": (60, 0, 0), "UpperArm.R": (16, 0, 12), "LowerArm.R": (60, 0, 0)}),
            (16, {"Chest": (-4, 0, 0), "Head": (-2, 4, -5), "UpperArm.L": (26, 0, -4), "LowerArm.L": (70, 0, 0), "UpperArm.R": (26, 0, 4), "LowerArm.R": (70, 0, 0)}),
            (32, {"Head": (0, 0, 4), "UpperArm.L": (16, 0, -12), "LowerArm.L": (60, 0, 0), "UpperArm.R": (16, 0, 12), "LowerArm.R": (60, 0, 0)}),
        ],
        "FoldArmsThoughtful": [
            (1, {"Spine": (-3, 0, 0), "Head": (-3, 5, 0), "UpperArm.L": (30, 0, -16), "LowerArm.L": (78, 0, 0), "UpperArm.R": (30, 0, 16), "LowerArm.R": (78, 0, 0)}),
            (30, {"Spine": (-2, 0, 0), "Head": (-2, -4, 0), "UpperArm.L": (32, 0, -16), "LowerArm.L": (80, 0, 0), "UpperArm.R": (32, 0, 16), "LowerArm.R": (80, 0, 0)}),
        ],
        "BreathingDistress": [
            (1, {**base_arm, "Spine": (10, 0, 0), "Chest": (4, 0, 0), "Head": (10, 0, 0)}),
            (14, {**base_arm, "Spine": (5, 0, 0), "Chest": (-4, 0, 0), "Head": (-2, 0, 0)}),
            (28, {**base_arm, "Spine": (10, 0, 0), "Chest": (4, 0, 0), "Head": (10, 0, 0)}),
        ],
    }

    if not arm_obj.animation_data:
        arm_obj.animation_data_create()

    for anim_name, keyframes in anims.items():
        reset_pose()
        act = bpy.data.actions.new(name=anim_name)
        arm_obj.animation_data.action = act
        for frame, bone_rots in keyframes:
            for bname, rot_deg in bone_rots.items():
                set_rot(bname, rot_deg, frame)
            if anim_name in ("Sit", "SitListen", "SitLeanIn"):
                set_loc("Hips", (0, 0, -0.34), frame)
            elif anim_name == "Drive":
                set_loc("Hips", (0, 0, -0.30), frame)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = anim_name
        track.strips.new(anim_name, 1, act)

    arm_obj.animation_data.action = None
    bpy.ops.object.mode_set(mode="OBJECT")


def assign_smooth_bone_weights(mesh_obj, arm_obj):
    """Guaranteed smooth distance-based skinning across all 17 humanoid bones (immune to eye/mouth islands)."""
    bones = arm_obj.data.bones
    vgs = {b.name: mesh_obj.vertex_groups.new(name=b.name) for b in bones}

    # Precompute bone segment endpoints (head -> tail) in object space
    b_names = [b.name for b in bones]
    heads = np.array([b.head_local[:] for b in bones], dtype=np.float32)
    tails = np.array([b.tail_local[:] for b in bones], dtype=np.float32)
    segs = tails - heads
    seg_len_sq = np.maximum(np.sum(segs * segs, axis=1), 1e-6)

    verts = np.array([v.co[:] for v in mesh_obj.data.vertices], dtype=np.float32)
    # Distance from each vertex to each bone segment
    # verts: (N, 1, 3), heads: (1, B, 3)
    diff = verts[:, None, :] - heads[None, :, :]
    t = np.clip(np.sum(diff * segs[None, :, :], axis=2) / seg_len_sq[None, :], 0.0, 1.0)
    proj = heads[None, :, :] + t[:, :, None] * segs[None, :, :]
    dists = np.linalg.norm(verts[:, None, :] - proj, axis=2)

    # Top-2 nearest bones per vertex with smooth inverse-distance falloff
    nearest_idx = np.argpartition(dists, 2, axis=1)[:, :2]
    for vi in range(len(verts)):
        b0, b1 = int(nearest_idx[vi, 0]), int(nearest_idx[vi, 1])
        d0, d1 = float(dists[vi, b0]), float(dists[vi, b1])
        w0 = 1.0 / (d0 * d0 + 0.0008)
        w1 = 1.0 / (d1 * d1 + 0.0008)
        tot = w0 + w1
        vgs[b_names[b0]].add([vi], w0 / tot, "REPLACE")
        if w1 / tot > 0.08:
            vgs[b_names[b1]].add([vi], w1 / tot, "REPLACE")

    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj


def build_one(cid, height_m=1.80, has_glasses=False):
    turnaround_path = os.path.join(TURNAROUND_DIR, f"{cid}_turnaround.png")
    if not os.path.exists(turnaround_path):
        print(f"[SKIP] Missing turnaround sheet: {turnaround_path}")
        return False

    clear_scene()
    slices = slice_and_crop_turnaround(turnaround_path, cid)

    bpy.ops.wm.obj_import(filepath=BASE_OBJ)
    mesh_obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
    mesh_obj.name = f"{cid}_HeadMesh" # Keep HeadMesh substring so CharacterRig finds shape keys!

    # Apply import rotation FIRST so v.co is in true Z-up world space!
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Now normalize MakeHuman mesh to exact height_m standing cleanly at Z = 0, facing -Y
    verts = np.array([v.co[:] for v in mesh_obj.data.vertices], dtype=np.float32)
    z_min, z_max = float(verts[:, 2].min()), float(verts[:, 2].max())
    scale_f = height_m / (z_max - z_min)
    mesh_obj.scale = (scale_f, scale_f, scale_f)
    mesh_obj.location = (0.0, 0.0, -z_min * scale_f)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    for p in mesh_obj.data.polygons:
        p.use_smooth = True

    # Project & bake 4-view Nano Banana turnaround onto MakeHuman UV map at 2048x2048
    proj_mat = build_projection_material(mesh_obj, slices)
    tex_path = bake_albedo_texture(mesh_obj, proj_mat, cid, res=2048)
    apply_final_pbr_material(mesh_obj, tex_path, cid)

    # Add facial shape keys BEFORE armature parenting (keep full crisp MakeHuman quad topology!)
    add_facial_shape_keys(mesh_obj, height_m)

    # Build humanoid armature & bind with guaranteed smooth distance skin weights
    arm_obj = build_humanoid_armature(cid, height_m)
    assign_smooth_bone_weights(mesh_obj, arm_obj)

    if has_glasses:
        add_glasses_mesh(arm_obj, height_m)

    create_animations(arm_obj)

    out_path = os.path.join(OUT_DIR, f"{cid}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
        export_morph=True,
        export_yup=True,
    )
    print(f"[OK] Built genuine MakeHuman + Nano Banana 3D character: {out_path} (texture: {tex_path})")
    return True


TARGETS = [
    ("char_wilhelm", 1.80, True),
    ("char_mateo", 1.78, False),
    ("char_taxi_driver", 1.74, False),
    ("char_shopkeeper_market", 1.62, False),
    ("char_elena", 1.66, True),
    ("char_shopkeeper_cafe", 1.73, False),
    ("char_receptionist", 1.64, False),
    ("char_memory_01", 1.78, False),
]


def main():
    only = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None
    built = 0
    for cid, h, glasses in TARGETS:
        if only and cid != only:
            continue
        if build_one(cid, h, glasses):
            built += 1
    print(f"Finished building {built} genuine Nano Banana 3D characters.")


if __name__ == "__main__":
    main()
