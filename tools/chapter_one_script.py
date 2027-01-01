"""Compile the supplied Chapter I reference into ordered dialogue and objective data."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "REQUIEM_TO_DIE_FOR_CHAPTER_I.md"
TARGET = ROOT / "data/campaign/chapter_one.json"
CAST = {
    "Wilhelm": "char_wilhelm", "Taxi driver": "char_taxi_driver",
    "Therapist": "char_elena", "Mateo": "char_mateo",
    "Gang member": "char_graviera_customer", "Antagonist": "char_antagonist",
}


def compile_chapter():
    source = SOURCE.read_text().split("## Implementation contract")[0]
    entries = []
    for section in re.split(r"(?m)^## (?=PROLOGUE|MISSION )", source)[1:]:
        key = re.search(r"\*\*ID:\*\* (\w+)", section)[1]
        title = section.splitlines()[0].split(" — ")[1]
        goals = re.search(r"\*\*Objectives:\*\* (.+)", section)
        objectives = goals[1].rstrip(".").split("; ") if goals else re.findall(r"(?m)^- (.+?)\.$", section)
        completion = re.search(r"\*\*Completion:\*\* (.+)", section)
        if key == "CH01_PROLOGUE":
            objectives = ["Confirm the title screen"]
        dialogue = []
        beat = title
        for line in section.splitlines():
            if line.startswith("### "):
                beat = line[4:]
            match = re.fullmatch(r'\*\*(.+?)( \(quietly\))?:\*\* "(.+)"', line)
            if match:
                actor, direction, text = match.groups()
                number = len(dialogue) + 1
                prefix = "ch01_arrival" if key == "CH01_M01" and number <= 4 else key.lower()
                dialogue.append(dict(dialogue_id=f"{prefix}_{number:02}", character_id=CAST[actor],
                                     section=beat, spoken_text=text, quietly=bool(direction)))
        entries.append(dict(id=key, title=title, prerequisite=entries[-1]["id"] if entries else None,
                            checkpoint=key + "/start", objectives=objectives, dialogue=dialogue,
                            completion=completion[1] if completion else "Title confirmed"))
        groups = re.search(r"\*\*Dialogue groups:\*\* (.+)", section)
        if groups:
            entries[-1]["dialogue_groups"] = groups[1].split()
    for index, entry in enumerate(entries):
        entry["next"] = entries[index + 1]["id"] if index + 1 < len(entries) else "CH01_COMPLETE"
    return entries


if __name__ == "__main__":
    chapter = compile_chapter()
    assert [m["id"] for m in chapter] == ["CH01_PROLOGUE"] + [f"CH01_M0{i}" for i in range(1, 6)]
    assert all(m["objectives"] for m in chapter)
    assert sum(len(m["dialogue"]) for m in chapter) == 52
    recorded = json.loads((ROOT / "data/dialogue/mission_01/airport_preview.json").read_text())["lines"]
    for actual, scripted in zip(recorded, chapter[1]["dialogue"][:4], strict=True):
        assert all(actual[k] == scripted[k] for k in ("dialogue_id", "character_id", "spoken_text"))
    TARGET.write_text(json.dumps(chapter, ensure_ascii=False, indent=2) + "\n")
