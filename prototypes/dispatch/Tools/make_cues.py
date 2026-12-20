"""Render original, mono game cues into Xcode data assets."""
import json
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
ROOT = Path(__file__).resolve().parents[1] / "Sources/Assets.xcassets"


def render(name, notes):
    rng = random.Random(413)
    pcm = [0.] * int(RATE * (max(t+d for t,d,*_ in notes)+.015))
    for start, duration, f, end, volume, decay, noise in notes:
        for i in range(int(RATE * duration)):
            t = i / RATE
            phase = math.tau * t * (f + (end-f)*t/(2*duration))
            envelope = min(1,t/.003,(duration-t)/.014) * math.exp(-decay*t)
            sample = math.sin(phase) + .18*math.sin(2*phase) + noise*rng.uniform(-1,1)
            pcm[int(start*RATE)+i] += sample * envelope * volume
    folder = ROOT / (name + ".dataset")
    folder.mkdir(exist_ok=True)
    with wave.open(str(folder / (name+".wav")), "wb") as wav:
        wav.setparams((1,2,RATE,0,"NONE","NONE"))
        wav.writeframes(b"".join(struct.pack("<h",round(22500*math.tanh(v))) for v in pcm))
    contents = dict(info=dict(author="xcode",version=1),
                    data=[dict(filename=name+".wav",idiom="universal")])
    (folder/"Contents.json").write_text(json.dumps(contents,indent=2)+"\n")


if __name__ == "__main__":
    render("ItemCue", [(0,.15,740,784,.62,18,0),(.065,.24,1175,1175,.57,14,0)])
    render("ChaseCue", [(0,.15,190,65,.86,15,.09),(0,.18,460,890,.49,2,0),
                         (.165,.15,890,550,.42,2,0),(.30,.22,550,1040,.51,3,0),
                         (.50,.18,1040,720,.37,10,0)])
    # Two ratchet clicks, then a metallic latch and a low impact.
    render("CuffCue", [(0,.08,2020,880,.53,40,1.5),(.055,.09,2280,1140,.47,35,1.4),
                        (.17,.14,630,320,.82,24,.9),(.17,.32,133,64,.84,12,0),
                        (.17,.37,1830,1820,.48,14,0),(.17,.28,2590,2580,.28,19,0)])
