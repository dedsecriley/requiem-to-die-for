# Reference-guided concepts

From the game root, use the adjacent Game Studio installation. Check the port is free and create a fresh work folder. The model is sd_xl_base_1.0.safetensors. Keep the server local and stop only the process you launched after all jobs finish.

```bash
studio=$(realpath ../../game-studio)
comfy="$studio/.local-comfy"
work=$(mktemp -d)
mkdir "$work/input" "$work/output"
cp art/turnarounds/char_mateo_turnaround.png "$work/input/"
"$comfy/venv/bin/python" "$comfy/ComfyUI-master/main.py" --listen 127.0.0.1 --port 8197 --lowvram --disable-all-custom-nodes --disable-api-nodes --input-directory "$work/input" --output-directory "$work/output" >"$work/server.log" 2>&1 &
server_pid=$!
```

Wait for /system_stats. Inspect the source dimensions and use the crop for the selected view only. Adjust the filename, prompt, seed, crop and size for each character. Keep aspect ratios close. Start at modest denoise to retain identity. Reuse a saved API graph to reproduce a previous concept.

```bash
python3 -S .agents/skills/character-generator/scripts/concept.py char_mateo_turnaround.png "1976 mechanic in a faded chambray shirt, full-length natural photograph" --crop 0 0 361 756 --size 680 1424 --seed 7611 --strength .38 > "$work/request.json"
curl -fsS -H 'Content-Type: application/json' --data-binary @"$work/request.json" http://127.0.0.1:8197/prompt
```

Check /history/<prompt_id> for success and inspect the output PNG. After the queue finishes, run `kill "$server_pid"` in the same shell. Archive the graph beside the chosen image. Never present a generated concept as a model render.
