"""Import CC0 Quaternius pack bodies; rolling wheels remain physics-driven."""
import bpy, sys, json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
source=Path(sys.argv[sys.argv.index("--")+1])
# Source extents, wheel centres derived from OBJ bounds; body-only geometry.
presets={
"Cop":("Police Cruiser",1430,2600,130,1.12,.71,1.15,1.155,.275,False),
"NormalCar1":("Standard Sedan",1380,2450,115,1.0,.83,1.36,1.36,.36,False),
"NormalCar2":("Calle Flores Compact",1050,1900,105,1.12,.66,1.04,.955,.25,False),
"SUV":("4×4 SUV",1820,3200,108,1.12,.77,1.315,1.25,.33,True),
"SportsCar":("Sports Coupe",1260,3000,148,1.12,.72,1.19,1.25,.26,False),
"SportsCar2":("GT Muscle Coupe",1550,3350,142,1.12,.72,1.19,1.32,.285,False),
"Taxi":("Taxi",1460,2400,110,1.0,.83,1.36,1.36,.36,False),
}
data={}
for name,(label,mass,force,speed,scale,track,front,rear,radius,awd) in presets.items():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    bpy.ops.wm.obj_import(filepath=str(source/(name+".obj")),forward_axis='NEGATIVE_Z',up_axis='Y')
    for o in list(bpy.context.scene.objects):
        if "wheel" in o.name.lower(): bpy.data.objects.remove(o,do_unlink=True)
    # Existing sedan/taxi bodies are curated project variants; preserve them.
    if name not in ("NormalCar1","Taxi"):
        bpy.ops.export_scene.gltf(filepath=str(ROOT/"assets/kits/vehicles"/(name+".glb")),export_format='GLB')
    data[name]={"name":label,"mass":mass,"engine_force":force,"top_speed":speed,"model_scale":scale,
                "track":track*scale,"front_axle":front*scale,"rear_axle":rear*scale,"radius":radius*scale,
                "rest_length":.23 if awd else .19,"travel":.28 if awd else .22,"stiffness":37 if awd else 42,
                "grip":3.3 if awd else 3.0,"awd":awd}
(ROOT/"data/vehicles/vehicle_presets.json").write_text(json.dumps(data,indent=2)+"\n")
