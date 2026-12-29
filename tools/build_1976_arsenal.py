"""Original stylised, period-appropriate gameplay props. Run: blender -b -P this file."""
import bpy, json, math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/weapons"; OUT.mkdir(exist_ok=True)
def mat(name,c,metal=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*c,1); m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF"); p.inputs["Base Color"].default_value=(*c,1); p.inputs["Metallic"].default_value=metal; p.inputs["Roughness"].default_value=.56
    return m
def reset():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def box(name,loc,scale,material,bevel=.005):
    # Author in glTF coordinates: Blender Y = -Godot Z, Blender Z = Godot Y.
    x,y,z=loc; sx,sy,sz=scale
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,-z,y)); o=bpy.context.object; o.name=name; o.dimensions=(sx,sz,sy)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Edge chamfer",'BEVEL'); mod.width=bevel; mod.segments=1
    return o
def rod(name,y,z,length,r,material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=length,location=(0,-z,y), rotation=(math.pi/2,0,0)); o=bpy.context.object; o.name=name; o.data.materials.append(material); return o
def export(path):
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_apply=True)
wood=mat("Oiled walnut",(.30,.13,.055)); steel=mat("Blued steel",(.12,.14,.15),.7); edge=mat("Ground steel",(.43,.45,.44),.7); rubber=mat("Dark grip",(.07,.065,.055)); painted=mat("Oxide red",(.48,.08,.045)); olive=mat("Olive enamel",(.27,.30,.14))
# ID, display, slot, kind, gameplay length, capacity, base reload time, move list
spec=[
("baseball_bat","Baseball bat",2,"melee",.70,0,0,["bat_swing","bat_backhand"]),
("crowbar","Crowbar",2,"melee",.57,0,0,["crowbar_swing","crowbar_overhead"]),
("kabar","KA-BAR knife",3,"melee",.28,0,0,["knife_slash","knife_thrust"]),
("machete","Tropical machete",3,"melee",.57,0,0,["machete_cut","machete_backhand"]),
("fire_axe","Fire axe",4,"melee",.72,0,0,["axe_chop"]),
("sledgehammer","Workshop sledgehammer",4,"melee",.77,0,0,["sledge_swing","sledge_overhead"]),
("m1911","Service pistol",5,"firearm",.22,7,1.8,[]),
("revolver","Service revolver",5,"firearm",.27,6,2.4,[]),
("m3","M3 submachine gun",5,"firearm",.56,20,2.1,[]),
("m16","M16 rifle",6,"firearm",.80,20,2.4,[]),
("akm","AKM rifle",6,"firearm",.72,30,2.5,[]),
("shotgun","Pump shotgun",6,"firearm",.83,5,3.0,[]),
("hunting_rifle","Wood-stock hunting rifle",6,"firearm",.90,5,2.8,[]),
("m79","M79 launcher",6,"launcher",.52,1,3.0,[]),
("m67","M67 frag",6,"throwable",.10,1,2.0,[])]
catalog=[{"id":"unarmed","name":"Unarmed","slot":1,"kind":"unarmed","mesh":"","moves":[]}]
for id,name,slot,kind,L,capacity,reload,moves in spec:
    reset()
    if kind=="melee":
        if id=="baseball_bat":
            rod("Handle",0,-.08,.26,.025,wood); rod("Barrel",0,-.44,.50,.042,wood)
        elif id=="crowbar":
            rod("Steel shaft",0,-.23,.55,.018,steel); box("Hook",(0,.065,-.51),(.035,.15,.055),edge)
        elif id in ("kabar","machete"):
            rod("Grip",0,.02,.13,.022,rubber if id=="kabar" else wood)
            box("Guard",(0,0,-.06),(.09,.025,.025),steel)
            box("Blade",(0,.025,-L*.50),(.018,.075 if id=="machete" else .047,L*.79),edge,.008)
        else:
            rod("Ash handle",0,-L*.36,L*.88,.026,wood); rod("Grip",0,.025,.16,.035,rubber)
            box("Head",(0,.025,-L*.88),(.12,.20,.12),painted if id=="fire_axe" else steel)
            if id=="fire_axe": box("Cutting edge",(0,.13,-L*.88),(.09,.035,.14),edge)
    elif kind=="throwable":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.05); bpy.context.object.data.materials.append(olive)
        box("Cap",(0,.052,0),(.04,.025,.04),steel)
    else:
        pistol=L<.3
        box("Grip",(0,-.025,.035),(.035,.12,.055),wood if pistol or id in ("akm","shotgun","hunting_rifle","m79") else rubber)
        box("Receiver",(0,.065,-L*.19),(.047,.08,L*.44),steel)
        rod("Barrel",.085,-L*.69,L*.55,.018 if id!="m79" else .037,steel)
        if not pistol:
            box("Stock",(0,.048,.16),(.055,.10,.30),wood if id!="m16" else rubber)
            box("Fore-end",(0,.055,-L*.53),(.067,.085,L*.29),wood if id!="m16" else rubber)
            if id in ("akm","m16","m3"): box("Magazine",(0,-.04,-.13),(.032,.15,.085),steel)
        box("Rear sight",(0,.12,-.02),(.02,.023,.025),steel)
        box("Front sight",(0,.12,-L*.85),(.016,.022,.017),steel)
    export(OUT/(id+".glb"))
    catalog.append({"id":id,"name":name,"slot":slot,"kind":kind,"mesh":"res://assets/weapons/"+id+".glb","length":L,"grip_offset":[0,0,0],"grip_rot_deg":[90,0,0],
                    "capacity":capacity,"reserve":capacity*4,"reload_time":reload,"aim_time":.32 if kind=="firearm" else .45,"draw_time":.35,"projectile_damage":14 if id=="shotgun" else 22,
                    "spread":.045 if id=="shotgun" else .012,"pellets":6 if id=="shotgun" else 1,"two_handed":L>.65 or (kind=="firearm" and L>.30),
                    "moves":moves,"audio":"res://assets/audio/sfx/valley_burst.wav"})
(ROOT/"data/combat/weapons_catalog.json").write_text(json.dumps({"weapons":catalog},indent=2)+"\n")
reset()
for x in (-1.65,1.65):
    for z in (-1.65,1.65):
        box("Post",(x,1.45,z),(.15,2.9,.15),wood)
for i in range(13): box("Deck plank",(0,.22,(i-6)*.27),(3.65,.12,.25),wood,.008)
for z in (-1.65,1.65): box("Crossbeam",(0,2.8,z),(3.62,.18,.19),wood)
for x in (-1.65,1.65): box("Crossbeam",(x,2.8,0),(.19,.18,3.62),wood)
# Four simple hipped roof meshes.
roof=mat("Weathered corrugated roof",(.35,.25,.18),.15)
verts=[(-2.1,-2.1,2.9),(2.1,-2.1,2.9),(2.1,2.1,2.9),(-2.1,2.1,2.9),(0,0,4.0)]
mesh=bpy.data.meshes.new("Hipped roof"); mesh.from_pydata(verts,[],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)]); mesh.update()
o=bpy.data.objects.new("Roof",mesh); bpy.context.collection.objects.link(o); o.data.materials.append(roof)
for i in range(3): box("Step",(0,.06+i*.065,2.2-i*.24),(1.1,.12,.25),wood)
export(ROOT/"assets/props/tropical_gazebo_1976.glb")
