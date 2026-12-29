"""Author compact, original, skeleton-local gameplay pose trajectories (not motion capture)."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
# name, group, striking joint, duration, stamina, contact path (x,y,z), torso yaw
MOVES=[
("jab","light","Wrist.L",.38,4,(.13,.12,.56),-.18),
("cross","light","Wrist.R",.48,5,(-.10,.10,.58),.38),
("hook","light","Wrist.L",.58,7,(-.19,.12,.37),-.58),
("uppercut","light","Wrist.R",.64,8,(-.10,.25,.32),.31),
("haymaker","heavy","Wrist.R",.84,14,(.12,.10,.40),.72),
("body_hook","heavy","Wrist.L",.72,12,(-.14,-.20,.38),-.60),
("spinning_backfist","heavy","Wrist.R",.91,15,(.18,.13,.43),.92),
("teep","kick","Foot.R",.72,12,(-.18,.63,.66),.10),
("low_kick","kick","Foot.R",.64,10,(.19,.25,.48),.42),
("roundhouse","kick","Foot.L",.90,15,(-.20,.68,.50),-.65),
("clinch_knee","kick","Foot.R",.67,11,(-.15,.62,.26),.16),
("leg_sweep","kick","Foot.L",.83,13,(-.32,.13,.48),-.42),
("horizontal_elbow","grapple","Wrist.R",.56,8,(.05,.12,.25),.57),
("collar_clinch","grapple","Wrist.L",.66,8,(.15,.10,.48),-.07),
("judo_hip_throw","grapple","Wrist.R",1.10,18,(-.30,-.13,.39),.73),
("two_hand_shove","grapple","Wrist.L",.60,8,(.18,.02,.48),0),
("non_lethal_subdue","grapple","Wrist.R",1.10,14,(-.15,-.05,.42),.10),
("guard","defense","",.36,0,(0,0,0),0),
("parry","defense","Wrist.L",.30,3,(.28,.16,.40),-.17),
("counter_cross","light","Wrist.R",.41,6,(-.10,.14,.56),.40),
("slip_left","defense","",.30,4,(0,0,0),-.15),
("slip_right","defense","",.30,4,(0,0,0),.15),
("backstep","defense","",.43,6,(0,0,0),0),
("bat_swing","blunt","Wrist.R",.79,12,(.17,.11,.38),.63),
("bat_backhand","blunt","Wrist.R",.83,13,(-.29,.15,.42),-.55),
("crowbar_swing","blunt","Wrist.R",.70,11,(.10,.05,.40),.49),
("crowbar_overhead","blunt","Wrist.R",.83,13,(-.14,-.13,.43),.27),
("knife_slash","blade","Wrist.R",.48,6,(.11,.08,.43),.36),
("knife_thrust","blade","Wrist.R",.51,7,(-.12,-.06,.56),.20),
("machete_cut","blade","Wrist.R",.66,10,(.15,-.14,.45),.50),
("machete_backhand","blade","Wrist.R",.69,11,(-.29,.05,.39),-.46),
("blade_check","defense","Wrist.R",.40,4,(-.15,.12,.38),.16),
("axe_chop","heavy_weapon","Wrist.R",.96,17,(-.10,-.12,.48),.25),
("sledge_swing","heavy_weapon","Wrist.R",1.12,20,(.14,-.14,.43),.65),
("sledge_overhead","heavy_weapon","Wrist.R",1.20,22,(-.10,-.20,.44),.26),
]
GUARD={"Wrist.L":[.19,.14,.31],"Wrist.R":[-.19,.12,.29],"Foot.L":[.16,.055,.12],"Foot.R":[-.16,.055,-.16]}
def lerp(a,b,t): return [round(x+(y-x)*t,5) for x,y in zip(a,b)]
rows=[]
for name,group,joint,duration,stamina,contact,yaw in MOVES:
    samples=[]
    for i in range(9):
        t=i/8
        # Smooth endpoints, separate anticipation and contact.
        env=[0,.23,.65,.93,1,.82,.45,.12,0][i]
        joints={k:list(v) for k,v in GUARD.items()}
        if joint:
            start=GUARD[joint]
            if i in (1,2) and group!="defense":
                wind=[start[0]*1.15,start[1]+(.12 if "overhead" in name or "chop" in name else .025),start[2]-.10]
                if joint.startswith("Foot"): wind=[start[0],.23,start[2]-.03]
                joints[joint]=lerp(start,wind,env)
            else: joints[joint]=lerp(start,contact,env)
            if group in ("grapple","heavy_weapon") and joint.startswith("Wrist"):
                other="Wrist.L" if joint=="Wrist.R" else "Wrist.R"
                joints[other]=lerp(GUARD[other],[-contact[0]*.55,contact[1]-.03,contact[2]-.10],env)
        samples.append({"t":t,"joints":joints,"yaw":round(yaw*env,5),"drop":round((.065 if group=="kick" else .035)*env,5),
                        "lean":round((.10 if name.startswith("slip") else .035)*env*(1 if yaw>=0 else -1),5)})
    rows.append({"id":name,"group":group,"joint":joint,"duration":duration,"stamina":stamina,"active":[.40,.64],"samples":samples,
                 "damage":0 if group=="defense" else round(5+stamina*.65,2),"poise":stamina*1.6,"subdue":name=="non_lethal_subdue"})
(ROOT/"data/combat/melee_moveset_data.json").write_text(json.dumps({"coordinate_system":"+Z forward, +Y up, +X left","moves":rows},indent=2)+"\n")
