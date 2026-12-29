"""Generate original boot contacts for the opening's damp ground."""
from pathlib import Path
from math import exp, pi
from random import Random
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
RATE = 24000


def contact(running, variant):
    rng = Random(1976 + variant + 100 * running)
    samples = [0.] * int(RATE * (.275 if running else .39))

    def layer(start, attack, decay, low, high, level):
        # Band-limited surface noise, with independent heel and toe envelopes.
        a, b = [1 - exp(-2*pi*hz/RATE) for hz in (low, high)]
        slow = fast = 0.
        for i in range(round(start * RATE), len(samples)):
            t = i/RATE-start
            noise = rng.uniform(-1, 1)
            slow += a*(noise-slow)
            fast += b*(noise-fast)
            env = (1-exp(-max(0, t)/attack))*exp(-t/decay)
            samples[i] += (fast-slow)*env*level

    toe = rng.uniform(.035, .056) if running else rng.uniform(.073, .108)
    layer(0, .006, .055, 38, rng.uniform(120, 175), 2.8)
    layer(.004, .003, .025, 140, 560, .48)
    layer(toe, .014, .044, 55, 235, 1.22)
    layer(toe*.55, .03, .068, 350, 2600, .12)
    for _ in range(34):
        start = rng.triangular(.002, toe+.112, toe)
        layer(start, .001, rng.uniform(.002, .012), 650, rng.uniform(1600, 5100),
              rng.uniform(.014, .087))
    gain = .72 / max(map(abs, samples))
    return [round(32767*x*gain*min(1, (len(samples)-i)/480)) for i,x in enumerate(samples)]


if __name__ == "__main__":
    for gait in ("walk", "run"):
        for index in range(4):
            path = ROOT / f"assets/audio/sfx/field_{gait}_{index}.wav"
            data = contact(gait == "run", index)
            with wave.open(str(path), "wb") as out:
                out.setparams((1, 2, RATE, 0, "NONE", ""))
                out.writeframes(struct.pack(f"<{len(data)}h", *data))
