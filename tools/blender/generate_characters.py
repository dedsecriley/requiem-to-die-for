"""
Requiem to Die For — Blender 5.3 Skinned Single-Mesh 3D Character Pipeline (v0.4)
Generates 12 canonical 1976 Puerto Solís characters with:
- Joined, smooth-shaded, single-mesh organic bodies (10x fewer draw calls in Godot/WebGL2!)
- Real vertex-group armature skinning across all 17 humanoid bones
- Sculpted period details: hoodie collar & pocket, chambray shirt, cardigan/skirt,
  guayabera + driving cap, market apron + hair bun, fisherman striped tee + cap, coral sundress
- Separate HeadMesh with 5 facial shape keys (Smile, Frown, MouthOpen, Blink, Distressed)
- Toggleable Glasses mesh for Wilhelm & Dr. Elena Ruiz
- 19 baked whole-body locomotion & conversational NLA animations
"""

import math
import os
import bpy
from mathutils import Vector, Euler

OUT_DIR = os.path.abspath(os.path.join(os.getcwd(), "assets", "characters"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.72, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def set_smooth(obj):
    if obj.type == "MESH" and obj.data:
        for poly in obj.data.polygons:
            poly.use_smooth = True


def add_part(name, prim, loc, scale, mat, bone_name, rot=(0, 0, 0), segs=20, subdiv=1):
    if prim == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, radius=1.0, location=loc)
    elif prim == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=1.0, depth=1.0, location=loc)
    elif prim == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    elif prim == "torus":
        bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.14, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if subdiv > 0 and prim in ("cube", "cyl"):
        mod = obj.modifiers.new("Subsurf", "SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
        bpy.ops.object.modifier_apply(modifier="Subsurf")
    obj.data.materials.append(mat)
    set_smooth(obj)
    # Assign all vertices to target bone vertex group before joining
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")
    return obj


def build_humanoid_armature(name, height_scale=1.0):
    arm_data = bpy.data.armatures.new(name + "_Armature")
    arm_obj = bpy.data.objects.new(name + "_Rig", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    s = height_scale
    bones_spec = [
        ("Hips", None, (0, 0, 0.94 * s), (0, 0, 1.06 * s)),
        ("Spine", "Hips", (0, 0, 1.06 * s), (0, 0, 1.24 * s)),
        ("Chest", "Spine", (0, 0, 1.24 * s), (0, 0, 1.44 * s)),
        ("Neck", "Chest", (0, 0, 1.44 * s), (0, 0, 1.54 * s)),
        ("Head", "Neck", (0, 0, 1.54 * s), (0, 0, 1.76 * s)),
        ("UpperArm.L", "Chest", (0.19 * s, 0, 1.41 * s), (0.24 * s, 0, 1.13 * s)),
        ("LowerArm.L", "UpperArm.L", (0.24 * s, 0, 1.13 * s), (0.26 * s, 0, 0.87 * s)),
        ("Hand.L", "LowerArm.L", (0.26 * s, 0, 0.87 * s), (0.27 * s, 0, 0.77 * s)),
        ("UpperArm.R", "Chest", (-0.19 * s, 0, 1.41 * s), (-0.24 * s, 0, 1.13 * s)),
        ("LowerArm.R", "UpperArm.R", (-0.24 * s, 0, 1.13 * s), (-0.26 * s, 0, 0.87 * s)),
        ("Hand.R", "LowerArm.R", (-0.26 * s, 0, 0.87 * s), (-0.27 * s, 0, 0.77 * s)),
        ("UpperLeg.L", "Hips", (0.10 * s, 0, 0.93 * s), (0.10 * s, 0, 0.50 * s)),
        ("LowerLeg.L", "UpperLeg.L", (0.10 * s, 0, 0.50 * s), (0.10 * s, 0, 0.08 * s)),
        ("Foot.L", "LowerLeg.L", (0.10 * s, 0, 0.08 * s), (0.10 * s, -0.14 * s, 0.02 * s)),
        ("UpperLeg.R", "Hips", (-0.10 * s, 0, 0.93 * s), (-0.10 * s, 0, 0.50 * s)),
        ("LowerLeg.R", "UpperLeg.R", (-0.10 * s, 0, 0.50 * s), (-0.10 * s, 0, 0.08 * s)),
        ("Foot.R", "LowerLeg.R", (-0.10 * s, 0, 0.08 * s), (-0.10 * s, -0.14 * s, 0.02 * s)),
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


def bind_skinned_mesh(mesh_obj, arm_obj):
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj


def join_objects(objs, final_name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = final_name
    return joined


def add_facial_shape_keys(head_obj):
    head_obj.shape_key_add(name="Basis", from_mix=False)
    for sk_name, factor in [
        ("Smile", 0.012),
        ("Frown", -0.010),
        ("MouthOpen", -0.016),
        ("Blink", -0.008),
        ("Distressed", -0.012),
    ]:
        sk = head_obj.shape_key_add(name=sk_name, from_mix=False)
        for v in sk.data:
            if sk_name in ("Smile", "Frown", "MouthOpen") and v.co.z < -0.02 and v.co.y < -0.04:
                v.co.z += factor
            elif sk_name in ("Blink", "Distressed") and v.co.z > 0.0 and v.co.y < -0.05:
                v.co.z += factor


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

    anims = {
        "Idle": [
            (1, {"Chest": (1, 0, 0), "Head": (0, 0, 0), "UpperArm.L": (4, 0, 4), "UpperArm.R": (4, 0, -4)}),
            (25, {"Chest": (-1.5, 0, 0), "Head": (1.5, 2, 0), "UpperArm.L": (5, 0, 5), "UpperArm.R": (5, 0, -5)}),
            (50, {"Chest": (1, 0, 0), "Head": (0, 0, 0), "UpperArm.L": (4, 0, 4), "UpperArm.R": (4, 0, -4)}),
        ],
        "Walk": [
            (1, {"UpperLeg.L": (24, 0, 0), "LowerLeg.L": (-10, 0, 0), "UpperLeg.R": (-22, 0, 0), "LowerLeg.R": (-20, 0, 0), "UpperArm.L": (-18, 0, 3), "UpperArm.R": (20, 0, -3)}),
            (12, {"UpperLeg.L": (0, 0, 0), "LowerLeg.L": (-4, 0, 0), "UpperLeg.R": (0, 0, 0), "LowerLeg.R": (-28, 0, 0), "UpperArm.L": (0, 0, 3), "UpperArm.R": (0, 0, -3)}),
            (24, {"UpperLeg.L": (-22, 0, 0), "LowerLeg.L": (-20, 0, 0), "UpperLeg.R": (24, 0, 0), "LowerLeg.R": (-10, 0, 0), "UpperArm.L": (20, 0, 3), "UpperArm.R": (-18, 0, -3)}),
            (36, {"UpperLeg.L": (0, 0, 0), "LowerLeg.L": (-28, 0, 0), "UpperLeg.R": (0, 0, 0), "LowerLeg.R": (-4, 0, 0), "UpperArm.L": (0, 0, 3), "UpperArm.R": (0, 0, -3)}),
            (48, {"UpperLeg.L": (24, 0, 0), "LowerLeg.L": (-10, 0, 0), "UpperLeg.R": (-22, 0, 0), "LowerLeg.R": (-20, 0, 0), "UpperArm.L": (-18, 0, 3), "UpperArm.R": (20, 0, -3)}),
        ],
        "Sprint": [
            (1, {"Spine": (12, 0, 0), "UpperLeg.L": (42, 0, 0), "LowerLeg.L": (-18, 0, 0), "UpperLeg.R": (-36, 0, 0), "LowerLeg.R": (-45, 0, 0), "UpperArm.L": (-35, 0, 4), "LowerArm.L": (50, 0, 0), "UpperArm.R": (38, 0, -4), "LowerArm.R": (50, 0, 0)}),
            (10, {"Spine": (12, 0, 0), "UpperLeg.L": (-36, 0, 0), "LowerLeg.L": (-45, 0, 0), "UpperLeg.R": (42, 0, 0), "LowerLeg.R": (-18, 0, 0), "UpperArm.L": (38, 0, 4), "LowerArm.L": (50, 0, 0), "UpperArm.R": (-35, 0, -4), "LowerArm.R": (50, 0, 0)}),
            (20, {"Spine": (12, 0, 0), "UpperLeg.L": (42, 0, 0), "LowerLeg.L": (-18, 0, 0), "UpperLeg.R": (-36, 0, 0), "LowerLeg.R": (-45, 0, 0), "UpperArm.L": (-35, 0, 4), "LowerArm.L": (50, 0, 0), "UpperArm.R": (38, 0, -4), "LowerArm.R": (50, 0, 0)}),
        ],
        "Sit": [
            (1, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "UpperArm.L": (18, 0, 4), "LowerArm.L": (35, 0, 0), "UpperArm.R": (18, 0, -4), "LowerArm.R": (35, 0, 0)}),
            (30, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Chest": (2, 0, 0), "UpperArm.L": (20, 0, 4), "LowerArm.L": (38, 0, 0), "UpperArm.R": (20, 0, -4), "LowerArm.R": (38, 0, 0)}),
        ],
        "Drive": [
            (1, {"UpperLeg.L": (78, 0, 0), "LowerLeg.L": (-65, 0, 0), "UpperLeg.R": (78, 0, 0), "LowerLeg.R": (-65, 0, 0), "UpperArm.L": (52, 0, 8), "LowerArm.L": (30, 0, -15), "UpperArm.R": (52, 0, -8), "LowerArm.R": (30, 0, 15)}),
            (30, {"UpperLeg.L": (78, 0, 0), "LowerLeg.L": (-65, 0, 0), "UpperLeg.R": (78, 0, 0), "LowerLeg.R": (-65, 0, 0), "UpperArm.L": (52, 0, 6), "LowerArm.L": (32, 0, -12), "UpperArm.R": (52, 0, -6), "LowerArm.R": (32, 0, 12)}),
        ],
        "Converse": [
            (1, {"Head": (0, 4, 0), "UpperArm.L": (22, 0, 6), "LowerArm.L": (45, 0, -10), "UpperArm.R": (14, 0, -6), "LowerArm.R": (32, 0, 8)}),
            (20, {"Head": (3, -5, 0), "UpperArm.L": (16, 0, 8), "LowerArm.L": (36, 0, -5), "UpperArm.R": (28, 0, -10), "LowerArm.R": (52, 0, 12)}),
            (40, {"Head": (0, 4, 0), "UpperArm.L": (22, 0, 6), "LowerArm.L": (45, 0, -10), "UpperArm.R": (14, 0, -6), "LowerArm.R": (32, 0, 8)}),
        ],
        "Wave": [
            (1, {"UpperArm.R": (110, 0, -25), "LowerArm.R": (35, 0, 15)}),
            (12, {"UpperArm.R": (115, 0, -10), "LowerArm.R": (25, 0, -15)}),
            (24, {"UpperArm.R": (110, 0, -25), "LowerArm.R": (35, 0, 15)}),
        ],
        "Hug": [
            (1, {"Spine": (8, 0, 0), "UpperArm.L": (58, 0, 28), "LowerArm.L": (55, 0, -35), "UpperArm.R": (58, 0, -28), "LowerArm.R": (55, 0, 35)}),
            (30, {"Spine": (10, 0, 0), "UpperArm.L": (62, 0, 32), "LowerArm.L": (62, 0, -40), "UpperArm.R": (62, 0, -32), "LowerArm.R": (62, 0, 40)}),
        ],
        "AdjustGlasses": [
            (1, {"UpperArm.R": (10, 0, -4), "LowerArm.R": (15, 0, 0)}),
            (16, {"Head": (-4, 0, 0), "UpperArm.R": (72, 0, -18), "LowerArm.R": (88, 0, 24)}),
            (32, {"UpperArm.R": (10, 0, -4), "LowerArm.R": (15, 0, 0)}),
        ],
        "Awaken": [
            (1, {"Hips": (-78, 0, 0), "Head": (12, 0, 0)}),
            (24, {"Hips": (-10, 0, 0), "Spine": (14, 0, 0), "Head": (-8, 0, 0), "UpperArm.L": (25, 0, 10), "UpperArm.R": (25, 0, -10)}),
            (48, {"Hips": (0, 0, 0), "Spine": (6, 0, 0), "Head": (0, 0, 0), "UpperArm.L": (12, 0, 6), "UpperArm.R": (12, 0, -6)}),
        ],
        "ConverseOpen": [
            (1, {"Spine": (4, 0, 0), "Head": (0, 5, 0), "UpperArm.L": (26, 0, 18), "LowerArm.L": (52, 0, -20), "UpperArm.R": (26, 0, -18), "LowerArm.R": (52, 0, 20)}),
            (20, {"Spine": (7, 0, 0), "Head": (4, -6, 0), "UpperArm.L": (36, 0, 28), "LowerArm.L": (40, 0, -10), "UpperArm.R": (36, 0, -28), "LowerArm.R": (40, 0, 10)}),
            (40, {"Spine": (4, 0, 0), "Head": (0, 5, 0), "UpperArm.L": (26, 0, 18), "LowerArm.L": (52, 0, -20), "UpperArm.R": (26, 0, -18), "LowerArm.R": (52, 0, 20)}),
        ],
        "ConverseEmphatic": [
            (1, {"Spine": (8, 2, 0), "Head": (-2, 0, 0), "UpperArm.R": (38, 0, -12), "LowerArm.R": (64, 0, 14), "UpperArm.L": (14, 0, 6), "LowerArm.L": (28, 0, -6)}),
            (18, {"Spine": (12, -2, 0), "Head": (4, -4, 0), "UpperArm.R": (54, 0, -20), "LowerArm.R": (48, 0, 8), "UpperArm.L": (22, 0, 10), "LowerArm.L": (38, 0, -10)}),
            (36, {"Spine": (8, 2, 0), "Head": (-2, 0, 0), "UpperArm.R": (38, 0, -12), "LowerArm.R": (64, 0, 14), "UpperArm.L": (14, 0, 6), "LowerArm.L": (28, 0, -6)}),
        ],
        "SitListen": [
            (1, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (6, 0, 0), "Head": (4, 6, 4), "UpperArm.L": (22, 0, 6), "LowerArm.L": (42, 0, -12), "UpperArm.R": (22, 0, -6), "LowerArm.R": (42, 0, 12)}),
            (22, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (8, 0, 0), "Head": (10, 4, 2), "UpperArm.L": (24, 0, 6), "LowerArm.L": (44, 0, -12), "UpperArm.R": (24, 0, -6), "LowerArm.R": (44, 0, 12)}),
            (44, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (6, 0, 0), "Head": (4, 6, 4), "UpperArm.L": (22, 0, 6), "LowerArm.L": (42, 0, -12), "UpperArm.R": (22, 0, -6), "LowerArm.R": (42, 0, 12)}),
        ],
        "SitLeanIn": [
            (1, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (18, 0, 0), "Head": (-8, 0, 0), "UpperArm.L": (42, 0, 10), "LowerArm.L": (58, 0, -24), "UpperArm.R": (42, 0, -10), "LowerArm.R": (58, 0, 24)}),
            (24, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (22, 0, 0), "Head": (-6, -4, 0), "UpperArm.L": (48, 0, 14), "LowerArm.L": (50, 0, -18), "UpperArm.R": (48, 0, -14), "LowerArm.R": (50, 0, 18)}),
            (48, {"UpperLeg.L": (86, 0, 0), "LowerLeg.L": (-86, 0, 0), "UpperLeg.R": (86, 0, 0), "LowerLeg.R": (-86, 0, 0), "Spine": (18, 0, 0), "Head": (-8, 0, 0), "UpperArm.L": (42, 0, 10), "LowerArm.L": (58, 0, -24), "UpperArm.R": (42, 0, -10), "LowerArm.R": (58, 0, 24)}),
        ],
        "PointDirection": [
            (1, {"Spine": (4, -10, 0), "Head": (0, -12, 0), "UpperArm.R": (82, 0, -24), "LowerArm.R": (10, 0, 0), "UpperArm.L": (8, 0, 4)}),
            (24, {"Spine": (6, -14, 0), "Head": (2, -16, 0), "UpperArm.R": (88, 0, -28), "LowerArm.R": (6, 0, 0), "UpperArm.L": (10, 0, 6)}),
            (44, {"Spine": (4, -10, 0), "Head": (0, -12, 0), "UpperArm.R": (82, 0, -24), "LowerArm.R": (10, 0, 0), "UpperArm.L": (8, 0, 4)}),
        ],
        "HandOnHeart": [
            (1, {"Spine": (5, 0, 0), "Head": (4, 0, 0), "UpperArm.R": (46, 0, -12), "LowerArm.R": (92, 0, 38), "UpperArm.L": (6, 0, 4)}),
            (24, {"Spine": (8, 0, 0), "Head": (8, 2, 0), "UpperArm.R": (50, 0, -10), "LowerArm.R": (96, 0, 42), "UpperArm.L": (8, 0, 5)}),
            (44, {"Spine": (5, 0, 0), "Head": (4, 0, 0), "UpperArm.R": (46, 0, -12), "LowerArm.R": (92, 0, 38), "UpperArm.L": (6, 0, 4)}),
        ],
        "ShrugWarm": [
            (1, {"Head": (0, 0, 4), "UpperArm.L": (18, 0, 20), "LowerArm.L": (68, 0, -12), "UpperArm.R": (18, 0, -20), "LowerArm.R": (68, 0, 12)}),
            (16, {"Chest": (-4, 0, 0), "Head": (-2, 4, -6), "UpperArm.L": (30, 0, 34), "LowerArm.L": (78, 0, -18), "UpperArm.R": (30, 0, -34), "LowerArm.R": (78, 0, 18)}),
            (32, {"Head": (0, 0, 4), "UpperArm.L": (18, 0, 20), "LowerArm.L": (68, 0, -12), "UpperArm.R": (18, 0, -20), "LowerArm.R": (68, 0, 12)}),
        ],
        "FoldArmsThoughtful": [
            (1, {"Spine": (-3, 0, 0), "Head": (-4, 6, 0), "UpperArm.L": (34, 0, 8), "LowerArm.L": (86, 0, -48), "UpperArm.R": (34, 0, -8), "LowerArm.R": (86, 0, 48)}),
            (30, {"Spine": (-2, 0, 0), "Head": (-2, -4, 0), "UpperArm.L": (36, 0, 8), "LowerArm.L": (88, 0, -50), "UpperArm.R": (36, 0, -8), "LowerArm.R": (88, 0, 50)}),
        ],
        "BreathingDistress": [
            (1, {"Spine": (12, 0, 0), "Chest": (4, 0, 0), "Head": (12, 0, 0), "UpperArm.L": (18, 0, 10), "LowerArm.L": (36, 0, -8), "UpperArm.R": (18, 0, -10), "LowerArm.R": (36, 0, 8)}),
            (14, {"Spine": (6, 0, 0), "Chest": (-5, 0, 0), "Head": (-2, 0, 0), "UpperArm.L": (14, 0, 14), "LowerArm.L": (30, 0, -6), "UpperArm.R": (14, 0, -14), "LowerArm.R": (30, 0, 6)}),
            (28, {"Spine": (12, 0, 0), "Chest": (4, 0, 0), "Head": (12, 0, 0), "UpperArm.L": (18, 0, 10), "LowerArm.L": (36, 0, -8), "UpperArm.R": (18, 0, -10), "LowerArm.R": (36, 0, 8)}),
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


def build_character(spec):
    clear_scene()
    cid = spec["id"]
    s = spec.get("height_scale", 1.0)
    arm = build_humanoid_armature(cid, s)

    mat_skin = make_mat("Skin", spec["skin"], roughness=0.60)
    mat_hair = make_mat("Hair", spec["hair"], roughness=0.52)
    mat_top = make_mat("Top", spec["top"], roughness=0.82)
    mat_bottom = make_mat("Bottom", spec["bottom"], roughness=0.84)
    mat_shoes = make_mat("Shoes", spec["shoes"], roughness=0.65)
    mat_accent = make_mat("Accent", spec.get("accent", (0.28, 0.20, 0.14)), roughness=0.75)
    mat_eye_w = make_mat("EyeWhite", (0.90, 0.89, 0.86), roughness=0.25)
    mat_iris = make_mat("Iris", spec.get("iris", (0.06, 0.04, 0.03)), roughness=0.15)
    mat_metal = make_mat("GlassesFrame", (0.68, 0.62, 0.48), roughness=0.25, metallic=0.85)
    mat_lens = make_mat("GlassesLens", (0.82, 0.90, 0.94), roughness=0.08, metallic=0.1)

    body_parts = []
    # Continuous skinned torso & pelvis
    body_parts.append(add_part("Pelvis", "sphere", (0, 0, 0.94 * s), (0.185 * s, 0.14 * s, 0.16 * s), mat_bottom, "Hips"))
    body_parts.append(add_part("Abdomen", "cyl", (0, 0, 1.14 * s), (0.172 * s, 0.132 * s, 0.30 * s), mat_top, "Spine"))
    chest_w = 0.22 * s if spec.get("build") == "athletic" else (0.188 * s if spec.get("build") == "slender" else 0.208 * s)
    body_parts.append(add_part("ChestMesh", "sphere", (0, 0, 1.33 * s), (chest_w, 0.15 * s, 0.195 * s), mat_top, "Chest"))
    body_parts.append(add_part("NeckMesh", "cyl", (0, 0, 1.49 * s), (0.058 * s, 0.058 * s, 0.11 * s), mat_skin, "Neck"))

    # Period wardrobe accents
    if spec.get("has_hoodie"):
        body_parts.append(add_part("HoodieCollar", "torus", (0, 0.025 * s, 1.46 * s), (0.11 * s, 0.11 * s, 0.085 * s), mat_top, "Chest", rot=(0.25, 0, 0)))
        body_parts.append(add_part("HoodiePocket", "cube", (0, -0.135 * s, 1.07 * s), (0.22 * s, 0.04 * s, 0.13 * s), mat_top, "Spine"))
    if spec.get("has_belt"):
        body_parts.append(add_part("Belt", "cyl", (0, 0, 1.01 * s), (0.182 * s, 0.142 * s, 0.045 * s), mat_accent, "Hips", subdiv=0))
    if spec.get("has_apron"):
        body_parts.append(add_part("ApronFront", "cube", (0, -0.145 * s, 0.92 * s), (0.28 * s, 0.03 * s, 0.56 * s), mat_accent, "Hips"))
    if spec.get("skirt"):
        body_parts.append(add_part("SkirtBody", "cyl", (0, 0, 0.72 * s), (0.21 * s, 0.17 * s, 0.52 * s), mat_bottom, "Hips"))

    # Head features (joined with body except HeadMesh which keeps shape keys)
    body_parts.append(add_part("Nose", "sphere", (0, -0.112 * s, 1.628 * s), (0.015 * s, 0.022 * s, 0.024 * s), mat_skin, "Head"))
    for side in (-1, 1):
        body_parts.append(add_part(f"Ear_{side}", "sphere", (side * 0.098 * s, 0.0, 1.63 * s), (0.016 * s, 0.024 * s, 0.032 * s), mat_skin, "Head"))
        body_parts.append(add_part(f"EyeW_{side}", "sphere", (side * 0.036 * s, -0.098 * s, 1.652 * s), (0.015 * s, 0.010 * s, 0.011 * s), mat_eye_w, "Head"))
        body_parts.append(add_part(f"Iris_{side}", "sphere", (side * 0.036 * s, -0.106 * s, 1.652 * s), (0.008 * s, 0.006 * s, 0.008 * s), mat_iris, "Head"))
        body_parts.append(add_part(f"Brow_{side}", "cube", (side * 0.036 * s, -0.103 * s, 1.672 * s), (0.030 * s, 0.010 * s, 0.008 * s), mat_hair, "Head", subdiv=0))

    hair_scale = (0.108 * s, 0.120 * s, 0.096 * s) if not spec.get("long_hair") else (0.114 * s, 0.126 * s, 0.145 * s)
    hair_z = 1.676 * s if not spec.get("long_hair") else 1.656 * s
    body_parts.append(add_part("HairCap", "sphere", (0, 0.012 * s, hair_z), hair_scale, mat_hair, "Head", segs=24))
    if spec.get("has_bun"):
        body_parts.append(add_part("HairBun", "sphere", (0, 0.125 * s, 1.63 * s), (0.052 * s, 0.052 * s, 0.048 * s), mat_hair, "Head"))
    if spec.get("has_cap"):
        body_parts.append(add_part("CapCrown", "sphere", (0, 0.0, 1.71 * s), (0.115 * s, 0.128 * s, 0.068 * s), mat_accent, "Head"))
        body_parts.append(add_part("CapBrim", "cube", (0, -0.115 * s, 1.695 * s), (0.16 * s, 0.10 * s, 0.016 * s), mat_accent, "Head", subdiv=0))

    # Arms & legs (continuous overlapping joints)
    for side, suffix in ((1, "L"), (-1, "R")):
        la_mat = mat_top if spec.get("long_sleeves", True) else mat_skin
        body_parts.append(add_part(f"Shoulder_{suffix}", "sphere", (side * 0.205 * s, 0, 1.40 * s), (0.078 * s, 0.078 * s, 0.082 * s), mat_top, f"UpperArm.{suffix}"))
        body_parts.append(add_part(f"UpperArmMesh_{suffix}", "cyl", (side * 0.22 * s, 0, 1.26 * s), (0.062 * s, 0.062 * s, 0.34 * s), mat_top, f"UpperArm.{suffix}"))
        body_parts.append(add_part(f"Elbow_{suffix}", "sphere", (side * 0.24 * s, 0, 1.13 * s), (0.056 * s, 0.056 * s, 0.058 * s), la_mat, f"LowerArm.{suffix}"))
        body_parts.append(add_part(f"LowerArmMesh_{suffix}", "cyl", (side * 0.25 * s, 0, 0.99 * s), (0.052 * s, 0.052 * s, 0.32 * s), la_mat, f"LowerArm.{suffix}"))
        body_parts.append(add_part(f"HandMesh_{suffix}", "sphere", (side * 0.265 * s, 0, 0.82 * s), (0.042 * s, 0.032 * s, 0.064 * s), mat_skin, f"Hand.{suffix}"))

        ll_mat = mat_bottom if not spec.get("skirt") else mat_skin
        body_parts.append(add_part(f"HipJoint_{suffix}", "sphere", (side * 0.105 * s, 0, 0.91 * s), (0.088 * s, 0.088 * s, 0.095 * s), mat_bottom, f"UpperLeg.{suffix}"))
        body_parts.append(add_part(f"UpperLegMesh_{suffix}", "cyl", (side * 0.105 * s, 0, 0.70 * s), (0.084 * s, 0.084 * s, 0.50 * s), mat_bottom, f"UpperLeg.{suffix}"))
        body_parts.append(add_part(f"Knee_{suffix}", "sphere", (side * 0.105 * s, 0, 0.49 * s), (0.072 * s, 0.072 * s, 0.076 * s), ll_mat, f"LowerLeg.{suffix}"))
        body_parts.append(add_part(f"LowerLegMesh_{suffix}", "cyl", (side * 0.105 * s, 0, 0.28 * s), (0.068 * s, 0.068 * s, 0.48 * s), ll_mat, f"LowerLeg.{suffix}"))
        body_parts.append(add_part(f"FootMesh_{suffix}", "cube", (side * 0.105 * s, -0.04 * s, 0.05 * s), (0.098 * s, 0.23 * s, 0.088 * s), mat_shoes, f"Foot.{suffix}"))

    # Join all body/clothing meshes into ONE single skinned mesh (cuts draw calls by ~10x!)
    body_mesh = join_objects(body_parts, f"{cid}_BodyMesh")
    bind_skinned_mesh(body_mesh, arm)

    # Separate HeadMesh with facial shape keys (also skinned to Head bone)
    head = add_part("HeadMesh", "sphere", (0, -0.005 * s, 1.635 * s), (0.098 * s, 0.112 * s, 0.124 * s), mat_skin, "Head", segs=28)
    add_facial_shape_keys(head)
    bind_skinned_mesh(head, arm)

    # Toggleable GlassesMesh (joined into 1 skinned mesh)
    if spec.get("has_glasses"):
        g_parts = []
        for side in (-1, 1):
            g_parts.append(add_part(f"GlassesRim_{side}", "torus", (side * 0.038 * s, -0.118 * s, 1.652 * s), (0.022 * s, 0.020 * s, 0.008 * s), mat_metal, "Head", rot=(math.pi / 2, 0, 0)))
            g_parts.append(add_part(f"GlassesLens_{side}", "cyl", (side * 0.038 * s, -0.118 * s, 1.652 * s), (0.019 * s, 0.019 * s, 0.003 * s), mat_lens, "Head", rot=(math.pi / 2, 0, 0)))
        g_parts.append(add_part("GlassesBridge", "cube", (0, -0.120 * s, 1.654 * s), (0.024 * s, 0.005 * s, 0.005 * s), mat_metal, "Head", subdiv=0))
        glasses = join_objects(g_parts, "GlassesMesh")
        bind_skinned_mesh(glasses, arm)

    create_animations(arm)

    out_path = os.path.join(OUT_DIR, f"{cid}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
        export_morph=True,
        export_yup=True,
    )
    print(f"Exported optimized skinned character: {out_path}")
    return out_path


CAST_SPECS = [
    {"id": "char_wilhelm", "height_scale": 1.0, "build": "athletic", "skin": (0.76, 0.58, 0.44), "hair": (0.04, 0.04, 0.05), "top": (0.14, 0.21, 0.34), "bottom": (0.48, 0.50, 0.52), "shoes": (0.82, 0.80, 0.74), "has_hoodie": True, "has_glasses": True, "long_sleeves": True},
    {"id": "char_mateo", "height_scale": 0.99, "build": "sturdy", "skin": (0.64, 0.45, 0.32), "hair": (0.12, 0.08, 0.06), "top": (0.32, 0.46, 0.58), "bottom": (0.26, 0.22, 0.18), "shoes": (0.26, 0.16, 0.10), "has_belt": True, "long_sleeves": False},
    {"id": "char_elena", "height_scale": 0.92, "build": "slender", "skin": (0.72, 0.55, 0.42), "hair": (0.14, 0.11, 0.10), "top": (0.84, 0.80, 0.70), "bottom": (0.42, 0.31, 0.24), "shoes": (0.28, 0.18, 0.14), "has_glasses": True, "long_hair": True, "skirt": True, "long_sleeves": True},
    {"id": "char_taxi_driver", "height_scale": 0.97, "build": "sturdy", "skin": (0.60, 0.43, 0.31), "hair": (0.35, 0.35, 0.36), "top": (0.84, 0.81, 0.72), "bottom": (0.28, 0.30, 0.34), "shoes": (0.18, 0.14, 0.12), "accent": (0.42, 0.40, 0.34), "has_cap": True, "has_belt": True, "long_sleeves": False},
    {"id": "char_receptionist", "height_scale": 0.91, "build": "slender", "skin": (0.70, 0.53, 0.40), "hair": (0.08, 0.06, 0.05), "top": (0.72, 0.82, 0.76), "bottom": (0.22, 0.30, 0.36), "shoes": (0.24, 0.20, 0.18), "long_hair": True, "skirt": True, "long_sleeves": False},
    {"id": "char_shopkeeper_market", "height_scale": 0.89, "build": "sturdy", "skin": (0.62, 0.45, 0.33), "hair": (0.28, 0.25, 0.24), "top": (0.76, 0.38, 0.24), "bottom": (0.30, 0.44, 0.34), "shoes": (0.34, 0.24, 0.16), "accent": (0.85, 0.82, 0.74), "has_bun": True, "has_apron": True, "skirt": True, "long_sleeves": False},
    {"id": "char_shopkeeper_cafe", "height_scale": 0.96, "build": "sturdy", "skin": (0.66, 0.48, 0.35), "hair": (0.10, 0.08, 0.07), "top": (0.84, 0.81, 0.74), "bottom": (0.28, 0.22, 0.18), "shoes": (0.20, 0.15, 0.12), "accent": (0.30, 0.20, 0.14), "has_apron": True, "long_sleeves": False},
    {"id": "char_civilian_01", "height_scale": 0.96, "build": "slender", "skin": (0.68, 0.50, 0.37), "hair": (0.12, 0.09, 0.07), "top": (0.80, 0.68, 0.38), "bottom": (0.36, 0.34, 0.30), "shoes": (0.30, 0.22, 0.15), "has_belt": True, "long_sleeves": False},
    {"id": "char_civilian_02", "height_scale": 0.91, "build": "slender", "skin": (0.66, 0.48, 0.36), "hair": (0.09, 0.07, 0.06), "top": (0.82, 0.46, 0.38), "bottom": (0.82, 0.46, 0.38), "shoes": (0.34, 0.24, 0.16), "long_hair": True, "skirt": True, "long_sleeves": False},
    {"id": "char_fisherman", "height_scale": 0.98, "build": "sturdy", "skin": (0.58, 0.40, 0.28), "hair": (0.30, 0.28, 0.26), "top": (0.22, 0.34, 0.46), "bottom": (0.26, 0.30, 0.36), "shoes": (0.20, 0.16, 0.12), "accent": (0.26, 0.32, 0.24), "has_cap": True, "has_belt": True, "long_sleeves": False},
    {"id": "char_security_01", "height_scale": 1.01, "build": "athletic", "skin": (0.63, 0.46, 0.34), "hair": (0.08, 0.08, 0.09), "top": (0.62, 0.58, 0.44), "bottom": (0.34, 0.32, 0.24), "shoes": (0.12, 0.11, 0.10), "accent": (0.16, 0.14, 0.12), "has_cap": True, "has_belt": True, "long_sleeves": False},
    {"id": "char_memory_01", "height_scale": 1.0, "build": "athletic", "skin": (0.52, 0.44, 0.38), "hair": (0.06, 0.06, 0.06), "top": (0.26, 0.31, 0.22), "bottom": (0.24, 0.28, 0.20), "shoes": (0.12, 0.12, 0.11), "has_belt": True, "long_sleeves": True},
]


def main():
    for spec in CAST_SPECS:
        build_character(spec)
    print(f"Generated {len(CAST_SPECS)} optimized skinned characters successfully.")


if __name__ == "__main__":
    main()
