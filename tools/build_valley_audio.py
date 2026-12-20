"""Rebuild the original valley sounds offline with numpy, scipy, ffmpeg and Godot 4.
Run from the project root. Only native compressed streams ship with the game.
"""
import argparse
from pathlib import Path
import subprocess
import tempfile

import numpy as np
from scipy import signal

RATE = 32000
rng = np.random.default_rng(1678)
rand = rng.uniform
OUT = Path("assets/audio/valley")


def rms(x):
    return np.sqrt(np.mean(x*x))


def band(n, lo, hi):
    sos = signal.butter(2, (lo, hi), btype="bandpass", fs=RATE, output="sos")
    x = signal.sosfilt(sos, rng.normal(size=n))
    return x / rms(x)


def envelope(t, start, attack, decay):
    z = np.maximum(t-start, 0)
    return -np.expm1(-z/attack) * np.exp(-z/decay)


def droplets(x, number, spread):
    # Rising bubble resonances beneath the broadband turbulence.
    t = np.arange(int(.045*RATE))/RATE
    for _ in range(number):
        start = int(spread() * RATE)
        hz = np.exp(rand(np.log(380), np.log(4200)))
        tone = np.sin(2*np.pi * hz * t * (1 + t*rand(2, 8)))
        x[start:start+len(t)] += tone * envelope(t, 0, .0007, 5/hz) * rand(.1, .9)


# Kenney RPG Audio, CC0. Use actual heel and forefoot contacts as the base.
# The source directory is only needed for offline authoring.
SOURCES = {
    "stone": (0, 1), "nave": (0, 1), "timber": (6, 2),
    "earth": (2, 6), "grass": (5, 7), "gravel": (0, 2), "water": (5, 6),
}


def step(folder, kind, variant):
    source = folder / f"footstep_{SOURCES[kind][variant]}.ogg"
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(source),
                                   "-ar", str(RATE), "-ac", "1", "-f", "f32le", "-"])
    boot = np.frombuffer(raw, dtype="<f4")
    # Align the onset with the animation, retaining a few ms before the strike.
    first = np.flatnonzero(np.abs(boot) > .05 * np.max(np.abs(boot)))[0]
    boot = boot[max(0, first - int(.004 * RATE)):]
    t = np.arange(int(.32 * RATE)) / RATE
    soft = kind in ("earth", "grass", "water")
    cutoff = 2600 if soft else 4900
    x = np.zeros_like(t)
    x[:len(boot)] = signal.sosfilt(signal.butter(3, (235, cutoff), fs=RATE, btype="bandpass",
                                               output="sos"), boot)
    x /= rms(x[:int(.15 * RATE)])

    # Dry friction and brief scuffs follow the sole rolling onto the ground.
    if kind in ("grass", "earth", "gravel"):
        count, low, high, width, level = {
            "grass": (84, 1150, 5800, .008, .78),
            "earth": (54, 540, 3200, .005, .56),
            "gravel": (30, 950, 4900, .003, .69),
        }[kind]
        scuff = np.zeros_like(x)
        grain = np.arange(int(.036 * RATE)) / RATE
        for _ in range(count):
            i = int(RATE * (.008 + .18 * rng.beta(1.5, 2.4)))
            snap = band(len(grain), low, high * rand(.66, 1.12))
            scuff[i:i+len(grain)] += snap * envelope(grain, 0, .0008, width * rand(.4, 1.3))
        x += level * scuff / rms(scuff[:int(.15 * RATE)])
    elif kind == "timber":
        # A short board resonance, with no sustained bass note.
        for freq in (365, 742, 1170):
            x += 1.5 * np.sin(2*np.pi*freq*rand(.97, 1.03)*t) * envelope(t, .005, .002, .023)
    elif kind == "water":
        x += 1.9 * band(len(t), 660, 4200) * envelope(t, .008, .015, .056)
        drops = np.zeros_like(t)
        droplets(drops, 40, lambda: .009 + .24*rng.beta(1.25, 3))
        x += 3.5 * drops
    elif kind == "nave":
        # Diffuse, quiet stone reflections that decay before the next stride.
        tail = np.arange(int(.63 * RATE)) / RATE
        ir = band(len(tail), 440, 3000) * envelope(tail, .024, .035, .114)
        ir *= .27 / np.linalg.norm(ir)
        ir[0] = 1
        ir[int(.051 * RATE)] = .11
        x = signal.fftconvolve(x, ir)

    # Match energy over the contact, independent of silence and reverb length.
    # Soften isolated clicks and remove any low end introduced by saturation.
    x = np.tanh(x * .24)
    x = signal.sosfilt(signal.butter(4, 225, btype="highpass", fs=RATE, output="sos"), x)
    target = {"grass": .059, "earth": .074, "nave": .068}.get(kind, .082)
    return x * min(target / rms(x[:int(.18 * RATE)]), .46 / np.max(np.abs(x)))


def loop(kind, length):
    # Equal-power overlap of two seconds at the seam, including stereo channels.
    overlap = 2*RATE
    n = RATE*length + overlap

    def gust(period):
        control = band(n, .45/period, 1.6/period)
        return .76 + .31*np.tanh(control)

    def air():
        if kind == "nave_air":
            return band(n, 59, 159)*.75 + .32*band(n, 200, 534) + .067*band(n, 880, 2500)
        return band(n, 72, 245) + .42*band(n, 280, 750)*gust(3) + .21*band(n, 950, 4800)*gust(1.6)

    if kind in ("wind", "nave_air"):
        common = air()
        x = np.stack([common + .53*air() for _ in range(2)], axis=1)
        x *= gust(6)[:, None]
    else:
        quick = kind == "aragvi"
        x = band(n, 64, 310) * (.62 if quick else 1)
        x += .73*band(n, 310, 1170) * gust(2.5)
        x += (.60 if quick else .35)*band(n, 1150, 6100)*gust(.48)
        x += .19*band(n, 4400, 9300)*gust(.12)
        bubbles = np.zeros(n)
        droplets(bubbles, length*(130 if quick else 86), lambda: rand(0, n/RATE-.05))
        x += (1.75 if quick else 1.24)*bubbles
    phase = np.linspace(0, np.pi/2, overlap)
    if x.ndim == 2:
        phase = phase[:, None]
    x[:overlap] = x[:overlap]*np.sin(phase) + x[-overlap:]*np.cos(phase)
    x = x[:-overlap]
    return .139*x/rms(x)


def encode(folder, name, x):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE),
                    "-ac", str(x.ndim), "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    str(folder/f"{name}.ogg")], input=x.astype("<f4").tobytes(), check=True)


def build(footsteps):
    OUT.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory() as scratch:
        folder = Path(scratch)
        if footsteps:
            for surface in SOURCES:
                for i in range(2):
                    encode(folder, f"{surface}_{i}", step(footsteps, surface, i))
        else:
            # Preserve the original ambience generator's starting state independently of steps.
            state = rng.bit_generator.state
            state["state"]["state"] = 251567607787932719279090949228093344061
            rng.bit_generator.state = state
            for name, seconds in [("mtkvari", 13), ("aragvi", 11), ("wind", 19), ("nave_air", 15)]:
                encode(folder, name, loop(name, seconds))
        # Embed Vorbis packets in portable native resources, without import-time dependencies.
        script = folder/"pack.gd"
        script.write_text('''extends SceneTree
func _initialize():
    var args = OS.get_cmdline_user_args()
    for file in DirAccess.get_files_at(args[0]):
        if not file.ends_with(".ogg"):
            continue
        var stream = AudioStreamOggVorbis.load_from_file(args[0].path_join(file))
        stream.loop = stream.get_length() > 2.0
        stream.packet_sequence.resource_scene_unique_id = "Packets"
        if ResourceSaver.save(stream, args[1].path_join(file.get_basename()+".tres")) != OK:
            quit(1)
            return
    quit()
''')
        subprocess.run(["godot", "--headless", "--script", str(script), "--",
                        str(folder), str(OUT.resolve())], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--footsteps", type=Path, help="Build only steps from the Kenney RPG Audio directory")
    build(parser.parse_args().footsteps)
