"""Mixes the game's sound effects from raw CC0 recordings (see assets/audio/CREDITS.md).
Usage: blender -b --factory-startup -P build_sounds.py -- <folder with the raw packs> <output folder>
"""
import glob
import os
import sys
import wave

import aud
import numpy as np

RAW, OUT = sys.argv[sys.argv.index("--") + 1:]
RATE = 44100

PACKS = {
    "swish": "swish/x/swishes/swish-%s.wav", "sword": "sword/x/*/sword.%s.ogg",
    "clash": "clash/x/sword_clash.%s.ogg",
    "bang": "bang/x/%s.ogg", "brk": "breaking/x/bfh1_%s.ogg", "sfx": "sfx100/x/%s.ogg",
    "foot": "kenney/x/OGG/footstep%s.ogg", "ken": "kenney/x/OGG/%s.ogg",
    "rpg": "rpg/x/*/battle/%s.wav", "ui": "rpg/x/*/interface/%s.wav",
}


def load(name, pitch=1.0):
    pack, item = name.split(":")
    path = glob.glob(os.path.join(RAW, PACKS[pack] % item))[0]
    sound = aud.Sound.file(path)
    data = sound.data()
    data = data.reshape(len(data), -1).mean(1)
    step = sound.specs[0] / RATE * pitch
    data = np.interp(np.arange(0, len(data) - 1, step), np.arange(len(data)), data)
    # Start where the sound becomes audible, so it plays without a delay.
    start = max(int(np.argmax(abs(data) > 0.08 * abs(data).max())) - 88, 0)
    return data[start:] / abs(data).max()


def low_pass(data, hertz):
    spectrum = np.fft.rfft(data)
    spectrum *= 1 / (1 + (np.fft.rfftfreq(len(data), 1 / RATE) / hertz) ** 4)
    return np.fft.irfft(spectrum, len(data))


def mix(layers, length):
    out = np.zeros(int(length * RATE))
    for name, gain, *rest in layers:
        options = rest[0] if rest else {}
        data = load(name, options.get("pitch", 1.0))
        if "low" in options:
            data = low_pass(data, options["low"])
            data /= abs(data).max()
        at = int(options.get("at", 0) * RATE)
        data = data[:len(out) - at]
        out[at:at + len(data)] += data * gain
    fade = min(int(0.15 * RATE), len(out) // 3)
    out[-fade:] *= np.linspace(1, 0, fade) ** 2
    return out


def rise(layers, length):
    """A swell made of reversed sounds. It is loudest at the very end."""
    out = np.zeros(int(length * RATE))
    for name, gain, *rest in layers:
        data = load(name, (rest[0] if rest else {}).get("pitch", 1.0))[:len(out)][::-1]
        out[len(out) - len(data):] += data * gain
    out *= np.linspace(0, 1, len(out)) ** 1.3
    out[-220:] *= np.linspace(1, 0, 220)
    return out


def save(name, data, level):
    """Level is the loudness of the loudest tenth of a second, in decibels."""
    window = RATE // 10
    power = np.convolve(data ** 2, np.ones(window) / window, "same").max()
    data = data * 10 ** (level / 20) / np.sqrt(power)
    data = np.tanh(data / 0.9) * 0.9  # Rounds off peaks instead of clipping them.
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((data * 32767).astype("<i2").tobytes())
    print("SOUND %-20s %.2fs peak %.2f" % (name, len(data) / RATE, abs(data).max()))


for i, (air, ring) in enumerate([("4", "3"), ("9", "4"), ("1", "6")], 1):
    save("swing_%d" % i, mix([("swish:" + air, 1, {"pitch": 0.75}), ("sword:" + ring, 0.16)], 0.45), -17)
for i, (air, ring) in enumerate([("7", "7"), ("3", "1")], 1):
    save("swing_heavy_%d" % i, mix([("swish:" + air, 1, {"pitch": 0.5}), ("sword:" + ring, 0.22, {"pitch": 0.85})], 0.6), -15)
for i, (thud, steel) in enumerate([("hit_07", "2"), ("wood_hit_02", "4"), ("metal_hit_05", "5"), ("hit_06", "8")], 1):
    save("blade_hit_%d" % i, mix([("brk:" + thud, 1, {"pitch": 0.9}), ("clash:" + steel, 0.22, {"pitch": 0.9}), ("ken:knifeSlice2", 0.18)], 0.5), -14)
for i, (thud, body) in enumerate([("hit_02", "wood_hit_01"), ("wood_hit_02", "hit_08"), ("hit_07", "wood_hit_03")], 1):
    save("player_hurt_%d" % i, mix([("brk:" + thud, 1, {"pitch": 0.85}), ("brk:" + body, 0.7)], 0.45), -13)

for i, (boom, rock, glass) in enumerate([("cannon_01", "rock_breaking_01", "glass_breaking_04"), ("cannon_04", "rock_falling_01", "glass_breaking_03")], 1):
    save("slam_%d" % i, mix([("bang:" + boom, 1, {"pitch": 0.8}), ("sfx:slam_02", 0.8), ("brk:" + rock, 0.4, {"at": 0.03}), ("brk:" + glass, 0.2, {"at": 0.05, "pitch": 0.9})], 1.2), -11)
    save("landing_%d" % i, mix([("bang:bang_03", 0.9, {"pitch": 0.8}), ("sfx:slam_0%d" % (i + 1), 0.8, {"pitch": 0.8}), ("brk:" + rock, 0.4, {"at": 0.05, "pitch": 0.85}), ("brk:glass_falling_02", 0.2, {"at": 0.09})], 1.3), -11)
    save("enemy_slam_%d" % i, mix([("bang:" + boom, 1, {"pitch": 0.6}), ("sfx:slam_03", 0.8, {"pitch": 0.7}), ("brk:" + rock, 0.5, {"at": 0.03, "pitch": 0.7})], 1.3), -11)
save("enemy_charge_hit", mix([("sfx:slam_07", 1, {"pitch": 0.8}), ("brk:hit_07", 0.8, {"pitch": 0.8}), ("brk:rock_falling_01", 0.4, {"at": 0.04})], 0.9), -12)

save("strike_charge", rise([("sfx:gong_01", 1, {"pitch": 1.3}), ("sfx:bell_01", 0.25)], 1.0), -20)
save("enemy_strike_charge", rise([("sfx:gong_01", 1, {"pitch": 0.65}), ("bang:cannon_01", 0.6, {"pitch": 0.7})], 1.0), -18)
save("enemy_rush_warning", rise([("sfx:gong_02", 1, {"pitch": 0.9}), ("bang:cannon_04", 0.6, {"pitch": 0.8})], 0.8), -18)
save("enemy_rush", mix([("swish:3", 1, {"pitch": 0.25}), ("brk:rock_falling_03", 0.35, {"pitch": 0.7}), ("bang:bang_03", 0.4, {"pitch": 0.7, "low": 500})], 0.8), -15)
save("enemy_shot", mix([("rpg:magic1", 1, {"pitch": 1.1}), ("bang:shot_01", 0.4, {"pitch": 0.7})], 0.6), -17)
save("projectile_hit", mix([("bang:bang_08", 1), ("brk:hit_01", 0.4)], 0.7), -15)
save("jump", mix([("swish:9", 1, {"pitch": 0.45}), ("ken:cloth1", 0.35)], 0.5), -17)
save("ability_ready", mix([("ui:interface2", 0.8, {"pitch": 1.2}), ("sfx:bell_02", 0.3)], 0.5), -24)
for i, step in enumerate(["00", "01", "02", "03", "07", "08"], 1):
    save("footstep_%d" % i, mix([("foot:" + step, 1)], 0.25), -27)

# The pistol character.
for i, (crack, body) in enumerate([("shot_01", "bang_05"), ("shot_02", "bang_06"), ("shot_03", "bang_07")], 1):
    save("pistol_shot_%d" % i, mix([("bang:" + crack, 1, {"pitch": 1.15}), ("bang:" + body, 0.35, {"pitch": 1.3}), ("ken:metalClick", 0.12, {"at": 0.02})], 0.35), -16)
save("heavy_aim", mix([("ken:metalLatch", 1, {"pitch": 0.9}), ("sfx:metal_03", 0.3, {"at": 0.12, "pitch": 1.2})], 0.4), -19)
save("heavy_shot", mix([("bang:cannon_02", 1, {"pitch": 1.1}), ("bang:shot_01", 0.8, {"pitch": 0.6}), ("sfx:gong_01", 0.12, {"pitch": 1.6})], 0.9), -11)
save("reload", mix([("ken:metalClick", 0.9, {"at": 0.10}), ("ken:metalLatch", 0.7, {"at": 0.48, "pitch": 1.1}), ("ken:metalLatch", 0.7, {"at": 0.62, "pitch": 1.2}), ("ken:metalClick", 1, {"at": 1.02, "pitch": 0.85}), ("ken:handleSmallLeather", 0.4, {"at": 0.30})], 1.25), -22)
save("dash", mix([("swish:9", 1, {"pitch": 0.6}), ("swish:4", 0.6, {"pitch": 0.4}), ("ken:cloth2", 0.35)], 0.45), -15)
for i, (thud, body) in enumerate([("hit_01", "wood_hit_01"), ("hit_04", "hit_08"), ("hit_02", "wood_hit_03")], 1):
    save("bullet_hit_%d" % i, mix([("brk:" + thud, 1, {"pitch": 1.25}), ("brk:" + body, 0.5, {"pitch": 1.1})], 0.3), -15)
for i, (rock, ring) in enumerate([("rock_hit_01", "metal_hit_02"), ("rock_falling_02", "metal_hit_04")], 1):
    save("bullet_wall_%d" % i, mix([("brk:" + rock, 1, {"pitch": 1.3}), ("brk:" + ring, 0.25, {"pitch": 1.5})], 0.3), -20)

# Status effects.
save("stuck", mix([("ken:metalLatch", 1, {"pitch": 0.6}), ("brk:rock_hit_01", 0.6, {"pitch": 0.9})], 0.5), -16)
save("pull", mix([("swish:9", 1, {"pitch": 0.5}), ("ken:cloth2", 0.4, {"pitch": 0.8})], 0.45), -17)
