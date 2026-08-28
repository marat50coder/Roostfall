#!/usr/bin/env python3
"""Tone down every SFX: lower gain, fade edges, gentle low-pass."""

import os
import struct
import subprocess
import wave

import numpy as np

SRC = "/Users/imoortal/flutter_projects/roostfall/assets/Roostfall_sounds_assets"
TMP = "/tmp/roostfall_sfx"

# Peak gain after processing. Enemy_Repelled is extra quiet.
GAIN = {
    "Enemy_Repelled_asset.mp3": 0.14,
    "Button_Tap_asset.mp3": 0.20,
    "Menu_Open_asset.mp3": 0.22,
    "Menu_Close_asset.mp3": 0.22,
    "Coin_Pickup_asset.mp3": 0.24,
    "Light_Crystal_Pickup_asset.mp3": 0.24,
    "Lantern_Activation_asset.mp3": 0.22,
    "Egg_Break_asset.mp3": 0.18,
    "Chase_Start_asset.mp3": 0.28,
    "Victory_asset.mp3": 0.30,
    "Defeat_asset.mp3": 0.26,
    "Reward_Received_asset.mp3": 0.28,
    "Egg_Delivery_asset.mp3": 0.28,
}


def to_wav(src, dst):
    subprocess.check_call(
        ["afconvert", "-f", "WAVE", "-d", "LEI16", src, dst],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def read_wav(path):
    with wave.open(path, "rb") as w:
        ch = w.getnchannels()
        rate = w.getframerate()
        n = w.getnframes()
        raw = w.readframes(n)
    data = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    if ch > 1:
        data = data.reshape(-1, ch).mean(axis=1)
    return data, rate


def write_wav(path, data, rate):
    clipped = np.clip(data, -1, 1)
    pcm = (clipped * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())


def lowpass(x, rate, hz=2800.0):
    dt = 1.0 / rate
    rc = 1.0 / (2 * np.pi * hz)
    a = dt / (rc + dt)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def process(name):
    src = os.path.join(SRC, name)
    wav_in = os.path.join(TMP, name + ".in.wav")
    wav_out = os.path.join(SRC, name.replace(".mp3", ".wav"))
    to_wav(src, wav_in)
    x, rate = read_wav(wav_in)
    if x.size == 0:
        return
    # Remove DC, tame peaks, fade, low-pass.
    x = x - x.mean()
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak
    # Soft knee on remaining spikes.
    x = np.tanh(x * 1.15)
    x = lowpass(x, rate, 2600 if "Repelled" in name else 3200)
    fade_in = int(rate * 0.014)
    fade_out = int(rate * (0.22 if "Repelled" in name else 0.09))
    fade_in = min(fade_in, x.size // 3)
    fade_out = min(fade_out, x.size // 3)
    if fade_in:
        x[:fade_in] *= np.linspace(0, 1, fade_in)
    if fade_out:
        x[-fade_out:] *= np.linspace(1, 0, fade_out)
    x *= GAIN.get(name, 0.24)
    write_wav(wav_out, x, rate)
    print(f"{name:40s} -> {os.path.basename(wav_out)}  gain={GAIN.get(name, 0.24)}")


def main():
    os.makedirs(TMP, exist_ok=True)
    for name in sorted(os.listdir(SRC)):
        if name.endswith(".mp3"):
            process(name)


if __name__ == "__main__":
    main()
