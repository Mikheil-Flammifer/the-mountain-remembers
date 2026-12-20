"""Rebuild the original valley sounds offline with numpy, scipy, ffmpeg and Godot 4.
Run from the project root. Only native compressed streams ship with the game.
"""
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


def step(kind):
    t = np.arange(int(RATE*.38))/RATE
    soft = kind in ("grass", "earth", "water")
    # Boot heel, forefoot weight, and the scuff of the sole settling.
    x = np.zeros_like(t)
    for start, gain in [(.005, 1), (rand(.049, .098), rand(.34, .67))]:
        body = band(len(t), 63, rand(150, 245))
        x += gain * body * envelope(t, start, .005, .034)
        x += gain * .49 * band(len(t), 205, 580 if soft else 1480) * envelope(t, start, .0015, .018)
        if not soft:
            x += gain * .52 * band(len(t), 1300, 5600) * envelope(t, start, .0004, .008)
        if kind == "timber":
            for f, strength in [(116, .85), (282, .48), (633, .24)]:
                wave = np.sin(2*np.pi*f*rand(.95, 1.05)*(t-start))
                x += gain * strength * wave * envelope(t, start, .001, .068)
    x += .13 * band(len(t), 500, 2800) * envelope(t, .02, .05, .073)
    if kind in ("grass", "earth", "gravel"):
        count, low, high, width, amp = {
            "grass": (125, 1450, 8400, .009, .14),
            "earth": (82, 420, 3900, .006, .21),
            "gravel": (46, 870, 6900, .004, .54),
        }[kind]
        # Individual blades and grains crackle at different pressures.
        grain = np.arange(int(.037*RATE))/RATE
        for _ in range(count):
            i = int(RATE * (.005 + .23*rng.beta(1.3, 3)))
            snap = band(len(grain), low, high*rand(.55, 1.24))
            x[i:i+len(grain)] += amp * snap * envelope(grain, 0, .0005, width*rand(.35, 1.2))
    elif kind == "water":
        x += .39 * band(len(t), 600, 5500) * envelope(t, .003, .016, .066)
        droplets(x, 65, lambda: .009 + .299*rng.beta(1.25, 3))
    x = np.tanh(.86*x)
    x *= np.minimum(1, (t[-1]-t)/.05)
    if kind == "nave":
        # Bake diffuse stone reflections so the reverb tail is local to the boot.
        t = np.arange(int(RATE*1.38))/RATE
        ir = band(len(t), 145, 3100) * envelope(t, .027, .045, .213)
        ir *= .58/np.linalg.norm(ir)
        ir[0] = 1
        for delay, level in [(.034, .21), (.053, -.17), (.085, .13), (.111, .10)]:
            ir[int(delay*RATE)] += level
        x = signal.fftconvolve(x, ir)
    return .79*x / np.max(np.abs(x))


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


def build():
    OUT.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory() as scratch:
        folder = Path(scratch)
        for surface in ("stone", "grass", "earth", "gravel", "timber", "water", "nave"):
            for i in range(2):
                encode(folder, f"{surface}_{i}", step(surface))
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
    build()
