"""Bake the supplied CC0 UAL2 LayToIdle into a Godot clip for Wilhelm.
Run with Python and NumPy from the project root. Both rigs use glTF Y-up.
"""
import json
import struct
from pathlib import Path

import numpy as np


def read(path):
    binary = Path(path).read_bytes()
    size = struct.unpack_from('<I', binary, 12)[0]
    return json.loads(binary[20:20 + size]), binary[28 + size:]


def unpack(data, index):
    document, binary = data
    accessor = document['accessors'][index]
    view = document['bufferViews'][accessor['bufferView']]
    width = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[accessor['type']]
    offset = view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
    values = np.frombuffer(binary, '<f4', count=accessor['count'] * width, offset=offset)
    return values.reshape(accessor['count'], width)


def mat(q):
    x, y, z, w = q
    return np.array([
        [1 - 2*(y*y + z*z), 2*(x*y - w*z), 2*(x*z + w*y)],
        [2*(x*y + w*z), 1 - 2*(x*x + z*z), 2*(y*z - w*x)],
        [2*(x*z - w*y), 2*(y*z + w*x), 1 - 2*(x*x + y*y)],
    ])


def pose(data, clip=None, frame=0):
    """Evaluate the dense 30 Hz glTF tracks in skeleton space."""
    document = data[0]
    nodes = document['nodes']
    tracks = {}
    if clip:
        animation = next(item for item in document['animations'] if item['name'] == clip)
        for channel in animation['channels']:
            sampler = animation['samplers'][channel['sampler']]
            samples = unpack(data, sampler['output'])
            key = channel['target']
            tracks[key['node'], key['path']] = samples[min(frame, len(samples) - 1)]

    poses = {}
    def walk(index, origin, basis):
        node = nodes[index]
        translation = tracks.get((index, 'translation'), node.get('translation', [0, 0, 0]))
        rotation = tracks.get((index, 'rotation'), node.get('rotation', [0, 0, 0, 1]))
        position = origin + basis @ translation
        orientation = basis @ mat(rotation)
        poses[node['name']] = position, orientation
        for child in node.get('children', []):
            walk(child, position, orientation)

    for root in document['scenes'][0]['nodes']:
        walk(root, np.zeros(3), np.eye(3))
    return poses


def quaternion(matrix):
    """Convert an orthonormal basis to a glTF xyzw rotation."""
    x, y, z = matrix
    k = np.array([[x[0]-y[1]-z[2],x[1]+y[0],x[2]+z[0],z[1]-y[2]],
                  [x[1]+y[0],y[1]-x[0]-z[2],y[2]+z[1],x[2]-z[0]],
                  [x[2]+z[0],y[2]+z[1],z[2]-x[0]-y[1],y[0]-x[1]],
                  [z[1]-y[2],x[2]-z[0],y[0]-x[1],np.trace(matrix)]])
    return np.linalg.eigh(k)[1][:,-1]


def align(a, b):
    axis = np.cross(a, b)
    x, y, z = axis
    skew = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + skew + skew @ skew / (1 + np.dot(a, b))


def unit(v):
    return v / np.linalg.norm(v)


def bake():
    pack = Path('art/inbox/puerto_solis_packs/Universal Animation Library 2[Standard]')
    lib = read(pack / 'Unreal-Godot/UAL2_Standard.glb')
    target = read('assets/kits/cast/wilhelm_field.glb')
    source_rest = pose(lib)
    rest = pose(target)
    parents = {target[0]['nodes'][child]['name']:node['name']
               for node in target[0]['nodes'] for child in node.get('children',[])}
    bones = {'Body':'pelvis','Hips':'pelvis','Abdomen':'spine_01','Torso':'spine_02',
             'Chest':'spine_03','Neck':'neck_01','Head':'Head'}
    for suffix, side in [('.L','_l'),('.R','_r')]:
        for name, src in [('Shoulder','clavicle'),('UpperArm','upperarm'),('LowerArm','lowerarm'),
                         ('Wrist','hand'),('UpperLeg','thigh'),('LowerLeg','calf')]:
            bones[name+suffix] = src+side
    tracks = {'Body':[]}
    rotations = {name:[] for name in bones}
    center = (rest["UpperLeg.L"][0] + rest["UpperLeg.R"][0]) / 2
    offset = rest["Body"][0] - center
    for frame in range(47):
        motion = pose(lib, 'LayToIdle', frame)
        global_basis = {'Root':rest['Root'][1]}
        for name, src in bones.items():
            delta = motion[src][1] @ source_rest[src][1].T
            basis = delta @ rest[name][1]
            if name.startswith(('UpperArm','LowerArm','UpperLeg','LowerLeg')):
                # Match the actual limb direction despite different bind poses.
                direction = motion[src][1][:,1]
                basis = align(unit(basis[:, 1]), unit(direction)) @ basis
            global_basis[name] = basis
            local = global_basis[parents[name]].T @ basis
            q = quaternion(local)
            if rotations[name] and np.dot(rotations[name][-1][2:], q) < 0:
                q = -q
            rotations[name].append([frame / 30, 1, *q])
        # The modular rig's Body is below the actual hip joint.
        pos = motion['pelvis'][0]+global_basis['Body']@rest['Body'][1].T@offset
        pos[1] += .095
        tracks['Body'].append([frame / 30, 1, *(pos-rest['Root'][0])])
    lines = ['[gd_resource type="Animation" format=3]', '', '[resource]',
             'resource_name = "LayToIdle"', 'length = 1.53333333', 'step = 0.03333333']
    for i, (name, values) in enumerate(list(tracks.items())+list(rotations.items())):
        kind = 'position_3d' if i == 0 else 'rotation_3d'
        data = ', '.join(f'{x:.7g}' for row in values for x in row)
        lines += [f'tracks/{i}/type = "{kind}"',f'tracks/{i}/path = NodePath("CharacterArmature/Skeleton3D:{name}")',
                  f'tracks/{i}/keys = PackedFloat32Array({data})']
    Path('assets/kits/cast/wilhelm_lay_to_idle.tres').write_text('\n'.join(lines)+'\n')


if __name__ == '__main__':
    bake()
