"""Rebuild from the project root with Python 3 and NumPy. Keep the donors intact."""

import json
import struct
import numpy as np


def read(name):
    f = open("assets/kits/cast/" + name + ".glb", "rb")
    f.seek(12)
    n = int.from_bytes(f.read(4), "little")
    f.read(4)
    d = json.loads(f.read(n))
    f.read(8)
    return d, bytearray(f.read())


def arr(d, b, i):
    a = d["accessors"][i]
    v = d["bufferViews"][a["bufferView"]]
    return np.frombuffer(
        b,
        {5121: "u1", 5123: "u2", 5125: "u4", 5126: "f4"}[a["componentType"]],
        offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
        count=a["count"]
        * {"VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16, "SCALAR": 1}[a["type"]],
    ).reshape(a["count"], -1)


from pathlib import Path
from copy import deepcopy
from hashlib import sha256

# Rig donor, role, complexion, hair, shirt, trousers, head width, jaw fullness,
# stature, build. The first sixteen entries follow the atlas in reading order.
roles = [
    ("mateo", "mateo", "ae704d", "321e17", "537793", "594534", 1.05, 1.04, 1.78, 1.06),
    ("elena", "elena", "b77d5c", "302727", "e5d3b6", "775a48", 0.96, 0.89, 1.66, 1),
    ("driver", "hector", "a76b49", "685850", "dfd3b7", "514c44", 1.07, 1.1, 1.72, 1.09),
    ("market", "rosa", "ab704f", "60504a", "b95b3e", "71734d", 1.04, 1.1, 1.60, 1.1),
    ("elena", "carmen", "c18a68", "713728", "db9b9a", "784355", 0.99, 0.9, 1.65, 0.97),
    ("driver", "tomas", "a76947", "301d16", "e4c997", "60392b", 1.1, 1.16, 1.74, 1.14),
    (
        "attendant",
        "security",
        "a9704e",
        "261918",
        "ab9264",
        "726043",
        1.04,
        1.01,
        1.82,
        1.04,
    ),
    (
        "traveler",
        "traveler",
        "cc9371",
        "c49254",
        "e4b367",
        "995438",
        0.97,
        0.93,
        1.68,
        0.99,
    ),
    (
        "driver",
        "fisherman",
        "965f41",
        "b09a83",
        "425972",
        "363e47",
        1.03,
        1.1,
        1.71,
        1.04,
    ),
    (
        "mateo",
        "neighbor",
        "a46748",
        "33221d",
        "bf8146",
        "583727",
        1.01,
        1.07,
        1.76,
        0.98,
    ),
    (
        "traveler",
        "resident",
        "834b32",
        "271917",
        "d47748",
        "e4c895",
        1.03,
        0.95,
        1.70,
        1.05,
    ),
    (
        "attendant",
        "greeter",
        "bc835e",
        "84502a",
        "a7b5c9",
        "38445b",
        1,
        0.96,
        1.79,
        0.98,
    ),
    (
        "attendant",
        "visitor",
        "ac7354",
        "251b19",
        "42373d",
        "42373d",
        0.98,
        1.06,
        1.84,
        1.01,
    ),
    (
        "driver",
        "customer",
        "b27651",
        "634739",
        "e2bf8a",
        "775944",
        1.13,
        1.19,
        1.71,
        1.2,
    ),
    (
        "market",
        "assistant",
        "b77852",
        "412319",
        "a1b47e",
        "565236",
        0.96,
        0.87,
        1.64,
        0.96,
    ),
    (
        "squad_field",
        "memory_field",
        "a96e4a",
        "301e18",
        "5a6039",
        "464b2e",
        1.03,
        1,
        1.79,
        1,
    ),
]
# Separate portraits for the seven flanking soldiers and the memory figure.
for number, (tone, hair_color, breadth, chin, stature) in enumerate(
    [
        ("89583e", "271913", 1.09, 1.08, 1.82),
        ("c58c6d", "936944", 0.94, 0.98, 1.76),
        ("613c2c", "211815", 1.08, 1.09, 1.85),
        ("a66e4c", "271d18", 1.0, 0.97, 1.74),
        ("bf8366", "65371e", 1.05, 1.12, 1.80),
        ("935f42", "271917", 0.96, 0.95, 1.78),
        ("72472e", "2e231f", 1.07, 1.08, 1.83),
    ]
):
    roles.append(
        (
            "squad_field",
            f"squad_{number}_field",
            tone,
            hair_color,
            "565b38",
            "44482e",
            breadth,
            chin,
            stature,
            1.0,
        )
    )

root = Path("assets/kits/cast")
source, blob = read("wilhelm")


def color(hexcode):
    return [(i / 255) ** 2.2 for i in bytes.fromhex(hexcode)] + [1]


def append_view(d, b, raw):
    b.extend(bytes(-len(b) % 4))
    d["bufferViews"].append(dict(buffer=0, byteOffset=len(b), byteLength=len(raw)))
    b.extend(raw)
    return len(d["bufferViews"]) - 1


def transplant(d, b, i, source=source, blob=blob):
    a = deepcopy(source["accessors"][i])
    refs = [a] if "bufferView" in a else []
    if "sparse" in a:
        refs += [a["sparse"][k] for k in ["indices", "values"]]
    for ref in refs:
        v = source["bufferViews"][ref["bufferView"]]
        start = v.get("byteOffset", 0)
        ref["bufferView"] = append_view(d, b, blob[start : start + v["byteLength"]])
    d["accessors"].append(a)
    return len(d["accessors"]) - 1


def material(d, name, shade):
    d["materials"].append(
        dict(
            name=name,
            doubleSided=True,
            pbrMetallicRoughness=dict(
                baseColorFactor=color(shade), metallicFactor=0, roughnessFactor=0.78
            ),
        )
    )
    return len(d["materials"]) - 1


def bounds(d, b, i):
    v = arr(d, b, i)
    d["accessors"][i].update(min=v.min(axis=0).tolist(), max=v.max(axis=0).tolist())


def accessory(d, b, head, shade, forms):
    # Batch ellipsoidal locks, hat panels and jewelry as one weighted surface per material.
    points = []
    normals = []
    triangles = []
    for center, radii in forms:
        start = len(points)
        for j in range(11):
            t = np.pi * j / 10
            for k in range(16):
                a = k * np.pi / 8
                unit = np.array(
                    [np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)]
                )
                points.append(center + unit * radii)
                n = unit / radii
                normals.append(n / np.linalg.norm(n))
                if j:
                    u = start + j * 16 + k
                    v = start + j * 16 + (k + 1) % 16
                    triangles.extend([u - 16, v, u, v, u - 16, v - 16])

    def pack(data, kind, dtype="f4", component=5126):
        a = dict(
            bufferView=append_view(d, b, np.asarray(data, dtype=dtype).tobytes()),
            count=len(data),
            type=kind,
            componentType=component,
        )
        d["accessors"].append(a)
        return len(d["accessors"]) - 1

    attrs = dict(
        POSITION=pack(points, "VEC3"),
        NORMAL=pack(normals, "VEC3"),
        JOINTS_0=pack([[7, 0, 0, 0]] * len(points), "VEC4", "u1", 5121),
        WEIGHTS_0=pack([[1, 0, 0, 0]] * len(points), "VEC4"),
    )
    bounds(d, b, attrs["POSITION"])
    prim = dict(
        attributes=attrs,
        indices=pack(triangles, "SCALAR", "u2", 5123),
        material=material(d, "Detail" + shade, shade),
    )
    node = dict(name="Detail" + shade, mesh=len(d["meshes"]), skin=head["skin"])
    d["meshes"].append(dict(name=node["name"], primitives=[prim]))
    parent = next(
        n for n in d["nodes"] if d["nodes"].index(head) in n.get("children", [])
    )
    parent["children"].append(len(d["nodes"]))
    d["nodes"].append(node)


def build(index, row):
    donor, name, skin, hair, shirt, pants, width, jaw, height, build = row
    d, b = read(donor)
    assert d["nodes"][d["skins"][0]["joints"][7]]["name"] == "Head"
    head = next(n for n in d["nodes"] if "Head" in n["name"] and "mesh" in n)
    for node in d["nodes"]:
        if node["name"] == "Pistol":
            node.pop("mesh")
            node.pop("skin", None)
        if "mesh" not in node or node is head:
            continue
        for p in d["meshes"][node["mesh"]]["primitives"]:
            mat = d["materials"][p["material"]]["name"]
            shade = (
                skin
                if mat == "Skin"
                else pants
                if "Legs" in node["name"]
                else "493329"
                if "Feet" in node["name"]
                else shirt
            )
            if "Body" in node["name"]:
                shade = {
                    "Tie": "723932" if name == "visitor" else "353139",
                    "White": "f1e3cb" if donor == "attendant" else shirt,
                    "Gold": "b48a43",
                    "Worker_Vest": {
                        "rosa": "edddbb",
                        "tomas": "734438",
                        "assistant": "ede0c8",
                        "fisherman": "263843",
                    }.get(name, shirt),
                }.get(mat, shade)
            label = "Cloth"
            if "Body" in node["name"] and index < 15:
                if mat == "Skin" and index in [1, 4]:
                    label = "Sleeve"
                elif mat not in ["Skin", "Gold", "Tie"] and donor != "attendant":
                    label = "Shirt"
                if label != "Cloth":
                    # Rest-space coordinates stay attached to the garment as it bends.
                    pos = arr(d, b, p["attributes"]["POSITION"])
                    uv = arr(d, b, p["attributes"]["TEXCOORD_0"])
                    uv[:, 0] = pos[:, 0]
                    uv[:, 1] = (
                        pos[:, 1]
                        if label == "Sleeve"
                        else pos[:, 1] + np.where(pos[:, 2] < 0.05, 2.0, 0.0)
                    )
                    del uv, pos
            p["material"] = material(
                d, label + str(index) + "_" + str(len(d["materials"])), shade
            )
            i = p["attributes"]["POSITION"]
            v = arr(d, b, i)
            v[:, 0] *= build
            v[:, 2] *= 1 + (build - 1) * 0.85
            bounds(d, b, i)
            del v
    m = deepcopy(source["meshes"][2])
    m["name"] = name + "Portrait"
    d["meshes"][head["mesh"]] = m
    for p in m["primitives"]:
        for group in [p["attributes"]] + p["targets"]:
            for key, i in group.items():
                group[key] = transplant(d, b, i)
        p["indices"] = transplant(d, b, p["indices"])
        mat = source["materials"][p["material"]]["name"]
        shade = {"SweptHair": hair, "Cornea": "ffffff", "MouthInterior": "492221"}.get(
            mat, skin
        )
        p["material"] = material(
            d,
            {"Portrait": "Solis" + str(index), "SweptHair": "Locks"}.get(mat, mat),
            shade,
        )
        i = p["attributes"]["POSITION"]
        v = arr(d, b, i)
        x, y, z = v.T
        x *= width * (1 + (jaw - 1) * np.clip((1.67 - y) / 0.075, 0, 1))
        # Leave clearance beneath the lowered crowns on close-cut styles.
        if mat == "Portrait" and index in [3, 5, 12, 13]:
            y[:] -= 0.021 * np.clip((y - 1.74) / 0.056, 0, 1)
        if mat == "SweptHair":
            if index in [2, 6, 8] or index >= 15:
                y[:] = np.minimum(y, 1.73 + (y - 1.73) * 0.44)
                z[:] = np.minimum(z, 0.128)
            if index in [3, 5, 12, 13]:
                z[:] = np.minimum(z, 0.144)
                y[:] = np.minimum(y, 1.735 + (y - 1.735) * 0.77)
            if index in [0, 4, 7, 9, 11]:
                y[:] += (
                    0.005 * np.cos(x * 164 + index) * np.clip((y - 1.7) / 0.06, 0, 1)
                )
            if index in [0, 9, 14]:
                z[:] = np.minimum(z, 0.15)
            if index in [1, 4, 7, 10, 14]:
                x *= 1.08
            if index == 13:
                # Recede the hairline over the crown while keeping sideburns.
                crown = np.clip((y - 1.68) / 0.06, 0, 1)
                z[:] -= 0.088 * crown * np.clip(1 - (x / 0.092) ** 2, 0, 1)
            if index in [1, 4, 9, 11, 12]:
                x *= -1
                arr(d, b, p["indices"]).reshape(-1, 3)[:, [0, 1]] = arr(
                    d, b, p["indices"]
                ).reshape(-1, 3)[:, [1, 0]]
                arr(d, b, p["attributes"]["NORMAL"])[:, 0] *= -1
        bounds(d, b, i)
        del v, x, y, z
    locks = []
    if index in [1, 4, 7, 10, 14, 0, 9]:
        length = {1: 0.119, 4: 0.098, 7: 0.14, 10: 0.081, 14: 0.059}.get(index, 0.068)
        for side in [-1, 1]:
            for j in range(4):
                locks.append(
                    (
                        (
                            side * (0.076 - j * 0.014) * width,
                            1.72 - length * 0.57 + 0.007 * (j % 2),
                            (0.002 if index in [0, 9] else 0.031) - j * 0.023,
                        ),
                        (
                            0.022 if index in [0, 9] else 0.032,
                            length * (1 - 0.07 * j),
                            0.046,
                        ),
                    )
                )
    if index in [3, 14]:
        locks.append(
            ((0, 1.62 if index == 3 else 1.755, -0.061), (0.067, 0.061, 0.063))
        )
    if index == 10:
        for t in np.arange(16) * np.pi / 8:
            locks.append(
                (
                    (
                        0.089 * np.cos(t),
                        1.776 + 0.014 * np.sin(3 * t),
                        0.023 + 0.074 * np.sin(t),
                    ),
                    (0.038, 0.051, 0.042),
                )
            )
    if index in [0, 4, 5, 7, 9, 11]:
        for t in np.arange(12) * np.pi / 6:
            locks.append(
                (
                    (
                        0.074 * width * np.cos(t),
                        1.753 + 0.018 * np.sin(3 * t + index),
                        0.031 + 0.062 * np.sin(t),
                    ),
                    (0.025, 0.037, 0.036),
                )
            )
    if index == 1:
        accessory(
            d,
            b,
            head,
            "827471",
            [((side * 0.085, 1.696, 0.066), (0.005, 0.041, 0.012)) for side in [-1, 1]],
        )
    if locks:
        accessory(d, b, head, hair, locks)
    if index in [2, 6, 8]:
        accessory(
            d,
            b,
            head,
            {2: "796348", 6: "897347", 8: "36343e"}[index],
            [
                ((0, 1.769, 0.043), (0.119, 0.058, 0.139)),
                ((0, 1.738, 0.138), (0.094, 0.009, 0.062)),
            ],
        )
    if index in [1, 3, 4, 7, 10, 14]:
        accessory(
            d,
            b,
            head,
            "ce9f55",
            [
                ((side * 0.085 * width, 1.644, 0.054), (0.007, 0.011, 0.007))
                for side in [-1, 1]
            ],
        )
    if index >= 15:
        field, field_blob = read("wilhelm_field")
        helmet = deepcopy(
            next(n for n in field["nodes"] if n["name"] == "WilhelmHelmet")
        )
        shell = deepcopy(field["meshes"][helmet["mesh"]])
        for part, shade in zip(
            shell["primitives"], ["596040", "383b24", "2d301b"], strict=True
        ):
            part["material"] = material(d, "Canvas" + shade, shade)
            for key, i in part["attributes"].items():
                part["attributes"][key] = transplant(d, b, i, field, field_blob)
            part["indices"] = transplant(d, b, part["indices"], field, field_blob)
            i = part["attributes"]["POSITION"]
            arr(d, b, i)[:, 0] *= max(width, 1)
            bounds(d, b, i)
        helmet["mesh"] = len(d["meshes"])
        d["meshes"].append(shell)
        parent = next(
            n for n in d["nodes"] if d["nodes"].index(head) in n.get("children", [])
        )
        parent["children"].append(len(d["nodes"]))
        d["nodes"].append(helmet)
    b.extend(bytes(-len(b) % 4))
    d["buffers"][0]["byteLength"] = len(b)
    raw = json.dumps(d, separators=(",", ":")).encode()
    raw += b" " * (-len(raw) % 4)
    path = root / ("solis_" + name + ".glb")
    path.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(raw) + len(b), len(raw), b"JSON")
        + raw
        + struct.pack("<I4s", len(b), b"BIN\0")
        + b
    )
    return path


if __name__ == "__main__":
    paths = [build(i, row) for i, row in enumerate(roles)] + [
        root / "solis.png",
        root / "solis_field.png",
    ]
    registry = Path("ASSET_REGISTRY.json")
    data = json.loads(registry.read_text())
    for path in paths:
        assets = data["assets"]
        entry = next((a for a in assets if a["path"] == str(path)), None)
        if entry is None:
            entry = {"id": "cast_" + path.stem, "path": str(path)}
            assets.append(entry)
        atlas = path.suffix == ".png"
        entry.update(
            type="texture" if atlas else "character",
            source="OpenAI image generation, stylized Puerto Solís cast sheet using the project Wilhelm portrait as art reference"
            if atlas
            else "tools/build_solis_cast.py, Quaternius modular rig and project facial topology",
            author="Requiem to Die For studio",
            license="Project asset"
            if atlas
            else "CC0 1.0 base, project additions (LICENSES.md)",
            status="integrated",
            bytes=path.stat().st_size,
            sha256=sha256(path.read_bytes()).hexdigest(),
        )
    registry.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
