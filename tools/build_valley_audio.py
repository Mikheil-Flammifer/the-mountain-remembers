"""Rebuild the original valley sounds offline with numpy, scipy, ffmpeg and Godot 4.
Run from the project root. Only native compressed streams ship with the game.
"""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile

import numpy as np
from scipy import ndimage, signal

RATE = 32000
STEP_RATE = 48000
rng = np.random.default_rng(1678)
rand = rng.uniform
OUT = Path("assets/audio/valley")


def rms(x):
    return np.sqrt(np.mean(x*x))


def band(n, lo, hi, rate=RATE):
    sos = signal.butter(2, (lo, hi), btype="bandpass", fs=rate, output="sos")
    x = signal.sosfilt(sos, rng.normal(size=n))
    return x / rms(x)


def envelope(t, start, attack, decay):
    z = np.maximum(t-start, 0)
    return -np.expm1(-z/attack) * np.exp(-z/decay)


def droplets(x, number, spread):
    # Rising bubble resonances beneath the broadband turbulence.
    t = np.arange(int(.045*STEP_RATE))/STEP_RATE
    for _ in range(number):
        start = int(spread() * STEP_RATE)
        hz = np.exp(rand(np.log(380), np.log(4200)))
        tone = np.sin(2*np.pi * hz * t * (1 + t*rand(2, 8)))
        x[start:start+len(t)] += tone * envelope(t, 0, .0007, 5/hz) * rand(.1, .9)


# Kenney RPG Audio, CC0. Use actual heel and forefoot contacts as the base.
# The source directory is only needed for offline authoring.
SOURCES = {
    "stone": (0, 1, 2, 3), "nave": (0, 1, 2, 3), "timber": (6, 2, 4, 0),
    "earth": (2, 6, 4, 7), "grass": (5, 7, 6, 4), "gravel": (0, 2, 3, 1),
    "water": (5, 6, 7, 4),
}


def step(folder, kind, variant):
    rate = STEP_RATE
    source = folder / f"footstep_{SOURCES[kind][variant]}.ogg"
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(source),
                                   "-ar", str(rate), "-ac", "1", "-f", "f32le", "-"])
    boot = np.frombuffer(raw, dtype="<f4")
    # Align the onset with the animation, retaining a few ms before the strike.
    first = np.flatnonzero(np.abs(boot) > .05 * np.max(np.abs(boot)))[0]
    boot = boot[max(0, first - int(.004 * rate)):]
    t = np.arange(int(.32 * rate)) / rate
    contact = slice(0, int(.18 * rate))
    x = np.pad(boot, (0, len(t) - len(boot)))
    # Keep the boot's low mids and the leather detail above 3 kHz. Roll off
    # rumble once, with a gentler top end on yielding ground.
    cutoff = {"grass": 3800, "earth": 4800, "water": 4200}.get(kind, 7800)
    x = signal.sosfilt(signal.butter(3, (180, cutoff), fs=rate, btype="bandpass", output="sos"), x)
    x *= np.sin(.5 * np.pi * np.minimum(t / .008, 1))**2
    # Ease loud impacts over a short window without flattening individual peaks.
    power = ndimage.uniform_filter1d(x*x, int(.018 * rate))
    x /= (np.mean(x[contact]**2) + power)**.25
    x /= rms(x[contact])

    # Dry friction and brief scuffs follow the sole rolling onto the ground.
    if kind in ("grass", "earth", "gravel"):
        count, low, high, width, level = {
            "grass": (84, 1150, 5700, .009, .19),
            "earth": (54, 540, 3200, .005, .14),
            "gravel": (30, 1050, 6600, .003, .27),
        }[kind]
        scuff = np.zeros_like(x)
        grain = np.arange(int(.055 * rate)) / rate
        for _ in range(count):
            i = int(rate * (.008 + .16 * rng.beta(1.5, 2.4)))
            snap = band(len(grain), low, high * rand(.66, 1.12), rate)
            scuff[i:i+len(grain)] += snap * envelope(grain, 0, .0008, width * rand(.4, 1.3))
        x += level * scuff / rms(scuff[contact])
    elif kind == "timber":
        # A short board resonance, with no sustained bass note.
        for freq in (260, 463, 805):
            x += .85 * np.sin(2*np.pi*freq*rand(.97, 1.03)*t) * envelope(t, .005, .002, .032)
    elif kind == "water":
        x += 1.05 * band(len(t), 660, 5800, rate) * envelope(t, .008, .015, .056)
        drops = np.zeros_like(t)
        droplets(drops, 40, lambda: .009 + .24*rng.beta(1.25, 3))
        x += 2.1 * drops
    elif kind == "nave":
        # Diffuse, quiet stone reflections that decay before the next stride.
        tail = np.arange(int(.63 * rate)) / rate
        ir = band(len(tail), 340, 4000, rate) * envelope(tail, .024, .035, .114)
        ir *= .16 / np.linalg.norm(ir)
        ir[0] = 1
        ir[int(.051 * rate)] = .11
        x = signal.fftconvolve(x, ir)

    # Match energy over the contact, independent of silence and reverb length.
    x = np.tanh(x * .18)
    x[-int(.015 * rate):] *= np.linspace(1, 0, int(.015 * rate))
    target = {"grass": .053, "earth": .060, "gravel": .064, "water": .065}.get(kind, .059)
    return x * min(target / rms(x[contact]), .48 / np.max(np.abs(x)))


def air_loop(kind, length):
    # Equal-power overlap of two seconds at the seam, including stereo channels.
    overlap = 2*RATE
    n = RATE*length + overlap

    def gust(period, depth=.31):
        control = band(n, .45/period, 1.6/period)
        return .76 + depth*np.tanh(control)

    def air():
        if kind == "nave_air":
            return band(n, 59, 159)*.75 + .32*band(n, 200, 534) + .067*band(n, 880, 2500)
        # Keep the breeze soft and steady, with only a little leaf noise.
        return (band(n, 100, 280) + .37*band(n, 280, 740)*gust(3, .18)
                + .095*band(n, 900, 3050)*gust(1.6, .16))

    common = air()
    x = np.stack([common + .53*air() for _ in range(2)], axis=1)
    x *= gust(6, .17 if kind == "wind" else .31)[:, None]
    x = crossfade(x, overlap)
    return .139*x/rms(x)


def crossfade(x, overlap):
    """Join independent head and tail material without a dip at the wrap."""
    phase = np.linspace(0, np.pi/2, overlap)
    if x.ndim == 2:
        phase = phase[:, None]
    x[:overlap] = x[:overlap]*np.sin(phase) + x[-overlap:]*np.cos(phase)
    return x[:-overlap]


# gluckose, stream2 (CC0). Keep the recording's native rate until encoding.
RIVER_RATE = 44100


def river_source(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != "ce372c5db561168636647dd7d4aac39ef1785ae5d415ad0e589186ce1b7c5796":
        raise ValueError("Use the pinned stream.ogg in THIRD_PARTY_NOTICES.md")
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path),
                                   "-ar", str(RIVER_RATE), "-ac", "1", "-f", "f32le", "-"])
    return np.frombuffer(raw, dtype="<f4")


def river_loop(source, name):
    # Independent stretches of water at different scales. Slower layers give
    # the channel depth while the surface retains the detail of real ripples.
    quick = name == "aragvi"
    duration = 29 if quick else 31
    overlap = 3 * RIVER_RATE
    n = duration * RIVER_RATE + overlap
    mix = np.zeros(n)
    # Start second, playback speed (%), passband (Hz), relative level.
    layers = [
        (71, 14, 100, 470, .77), (78, 24, 155, 920, .86),
        (88, 42, 340, 2300, .84), (104, 76, 820, 5500, .67),
        (109, 100, 1500, 11400, .61),
    ] if quick else [
        (2, 10, 82, 345, 1.0), (7, 17, 115, 620, .91),
        (14, 28, 210, 1280, .75), (25, 51, 435, 3050, .59),
        (36, 90, 1050, 9300, .44),
    ]
    for start, speed, low, high, level in layers:
        begin = start * RIVER_RATE
        segment = source[begin:begin + n * speed // 100]
        current = signal.resample_poly(segment, 100, speed)
        filt = signal.butter(2, (low, high), btype="bandpass", fs=RIVER_RATE, output="sos")
        layer = signal.sosfilt(filt, current)
        # A close splash should never dominate the whole river. Smooth each
        # channel separately so the quieter ripples remain audible under it.
        power = ndimage.uniform_filter1d(layer**2, int(.12 * RIVER_RATE))
        layer /= np.sqrt(.25 * np.mean(power) + .75 * power)
        mix += level * np.tanh(layer / 4)

    mix = crossfade(mix, overlap)
    # Match the previous mono loops, measured after decoding in Godot.
    target = .1385 if quick else .1375
    return mix * target / rms(mix)


def encode(folder, name, x, rate=RATE, quality=3):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(rate),
                    "-ac", str(x.ndim), "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality),
                    str(folder/f"{name}.ogg")], input=x.astype("<f4").tobytes(), check=True)


def build(footsteps, rivers):
    OUT.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory() as scratch:
        folder = Path(scratch)
        if footsteps:
            for surface, takes in SOURCES.items():
                for i in range(len(takes)):
                    encode(folder, f"{surface}_{i}", step(footsteps, surface, i), STEP_RATE, 7)
        elif rivers:
            source = river_source(rivers)
            for name in ("mtkvari", "aragvi"):
                encode(folder, name, river_loop(source, name), RIVER_RATE, 5)
        else:
            # Retain the wind and room tone exactly when rebuilding them alone.
            state = rng.bit_generator.state
            state["state"]["state"] = 93526715254487591572479167133272528215
            rng.bit_generator.state = state
            for name, seconds in [("wind", 19), ("nave_air", 15)]:
                encode(folder, name, air_loop(name, seconds))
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
        subprocess.run([shutil.which("godot_console") or "godot", "--headless", "--script", str(script), "--",
                        str(folder), str(OUT.resolve())], check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--footsteps", type=Path, help="Build only steps from the Kenney RPG Audio directory")
    group.add_argument("--rivers", type=Path, help="Build only the rivers from the CC0 stream.ogg recording")
    args = parser.parse_args()
    build(args.footsteps, args.rivers)
