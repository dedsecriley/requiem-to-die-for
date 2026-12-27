"""Build self-contained Godot models from the two local CC0 source packs."""
import json
from pathlib import Path
import struct
import shutil

ROOT = Path(__file__).resolve().parents[1]
INBOX = ROOT / "art/inbox"
DEST = ROOT / "assets/kits"
CITY = INBOX / "Downtown City MegaKit[Standard]/Exports/glTF (Godot)"
GARAGE = INBOX / "Auto_Garage_Gas_Station_Kit_Sampler/glTF"

# Linear RGB, shared sun-faded paint, terracotta, sea glass and iron.
PALETTE = {
    "MI_RedBrick_Pale": (.67, .36, .20),
    "MI_RedBrick": (.40, .16, .085),
    "MI_Trim": (.79, .66, .45),
    "MI_Trim_Dark": (.085, .115, .105),
    "MI_Trim_Green": (.075, .24, .20),
    "MI_Trim_MetalConcrete": (.28, .32, .30),
    "MI_Glass": (.055, .155, .18),
    "MI_Concrete": (.54, .49, .39),
    "MI_Asphalt": (.11, .10, .085),
    "MI_Dirt": (.12, .065, .03),
    "MI_Ornaments": (.09, .085, .07),
    "shop_red": (.55, .044, .018),
    "shop_red_dark": (.25, .025, .012),
    "garage_teal": (.04, .28, .25),
    "safety_yellow": (.87, .46, .045),
    "wall_cream": (.85, .73, .52),
}


def pack(document, binary, output):
    header = json.dumps(document, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    binary += b"\0" * (-len(binary) % 4)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(binary),
                                   len(header), b"JSON") + header +
                       struct.pack("<I4s", len(binary), b"BIN\0") + binary)


def city_model(name):
    doc = json.loads((CITY / (name + ".gltf")).read_text())
    buffer, = doc["buffers"]
    binary = (CITY / buffer.pop("uri")).read_bytes()
    # Opaque tinted windows replace the pack's engine-specific interior shaders.
    for key in ("textures", "images", "samplers", "extensionsUsed", "extensionsRequired"):
        doc.pop(key, None)
    for material in doc["materials"]:
        label = material["name"]
        color = PALETTE.get(label, (.64, .55, .38))
        if "FakeInterior" in label:
            color = (.035, .075, .082)
        material.clear()
        material.update(name=label, pbrMetallicRoughness={
            "baseColorFactor": [*color, 1], "metallicFactor": 0.08,
            "roughnessFactor": .32 if label == "MI_Glass" else .81})
    pack(doc, binary, DEST / "downtown" / (name + ".glb"))


def road_markings():
    # Share one atlas between both decals. Masked pixels avoid sorting with traffic glass.
    target = DEST / "downtown"
    for name in ("Decal_Crosswalk_Wide", "Decal_DoubleYellow_Straight"):
        source = CITY / (name + ".gltf")
        doc = json.loads(source.read_text())
        for resource in doc["buffers"] + doc["images"]:
            shutil.copyfile(CITY / resource["uri"], target / resource["uri"])
        paint, = doc["materials"]
        paint.update(alphaMode="MASK", alphaCutoff=0.28)
        paint["pbrMetallicRoughness"].update(roughnessFactor=0.96, baseColorFactor=[0.83, 0.74, 0.53, 1])
        (target / source.name).write_text(json.dumps(doc, indent=2) + "\n")


def garage_model(source):
    raw = source.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    for material in doc["materials"]:
        if material["name"] in PALETTE:
            material["pbrMetallicRoughness"]["baseColorFactor"] = [*PALETTE[material["name"]], 1]
    # Preserve moving parts, their pivots and all original animation accessors.
    pack(doc, raw[28 + size:], DEST / "garage" / source.name)


if __name__ == "__main__":
    for name in ("Building_Small_1", "Building_Medium_2_001", "Prop_Drain",
                 "Prop_ManholeCover", "Prop_Planter_Single", "Prop_Bollard"):
        city_model(name)
    road_markings()
    for name in ("Rolling_Tool_Chest", "Floor_Jack_Stands_Creeper",
                 "Fuel_Pump_Dispenser", "Exterior_Lot_Props_Set"):
        garage_model(GARAGE / (name + ".glb"))
