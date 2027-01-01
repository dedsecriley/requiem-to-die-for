#!/usr/bin/env python3
"""Cross-process checkpoint probes in disposable profiles; run from project root."""
import argparse, json, os, pathlib, shutil, subprocess, tempfile
p=argparse.ArgumentParser(description=__doc__)
p.add_argument("--godot",default=os.environ.get("GODOT","godot"))
p.add_argument("--confirm-disposable-profile",action="store_true",required=True)
a=p.parse_args()
out=pathlib.Path(tempfile.mkdtemp(prefix="requiem-reload-"))
print("Evidence directory",out,flush=True)
def run(name,profile,reader=False):
    profile.mkdir(exist_ok=True)
    env={**os.environ,**{k:str(profile) for k in ("XDG_DATA_HOME","XDG_CACHE_HOME","XDG_CONFIG_HOME","APPDATA","LOCALAPPDATA")}}
    args=[a.godot,"--headless","--fixed-fps","60","--script","tests/run_living_city_reload.gd"]
    if reader: args += ["--","--read"]
    try:
        proc=subprocess.run(args,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=180)
        log=proc.stdout.decode(errors="replace")
        passed=proc.returncode==0 and "failures=0" in log and not any(x in log for x in ("SCRIPT ERROR","ERROR:","FAIL "))
    except subprocess.TimeoutExpired as exc:
        log=(exc.stdout or b"").decode(errors="replace")+"\nTIMEOUT"
        passed=False
    (out/(name+".log")).write_text(log)
    print(name,passed,flush=True)
    return passed
writer=out/"writer"
results={"writer":run("writer",writer)}
if results["writer"]:
    saves=next(writer.rglob("saves"))
    for name in ("train_2","train_1","train_0","bus_2","bus_1","bus_0","interrupted_train","manual","commute","legacy"):
        profile=out/name
        relative=saves.relative_to(writer)
        destination=profile/relative/"chapter_one_preview.json"
        destination.parent.mkdir(parents=True)
        shutil.copyfile(saves/(name+".json"),destination)
        results[name]=run(name,profile,True)
(out/"results.json").write_text(json.dumps(results,indent=2))
raise SystemExit(0 if all(results.values()) else 1)
