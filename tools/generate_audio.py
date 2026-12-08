"""Generates every sound used by the game into ../audio.

Run:  python tools/generate_audio.py
Requires: numpy, and ffmpeg on PATH (for the music OGG).
All sounds are synthesized from scratch, so there are no third-party licences.
"""

import os
import subprocess
import wave

import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "audio"))
os.makedirs(OUT, exist_ok=True)

rng = np.random.default_rng(1234)


# ----------------------------------------------------------------- helpers

def lowpass(x, cutoff, taps=101):
    if cutoff >= SR / 2:
        return x
    n = np.arange(taps) - (taps - 1) / 2
    fc = cutoff / SR
    h = 2 * fc * np.sinc(2 * fc * n)
    h *= np.hamming(taps)
    h /= np.sum(h)
    return np.convolve(x, h, mode="same")


def highpass(x, cutoff, taps=101):
    return x - lowpass(x, cutoff, taps)


def normalize(x, peak=0.9):
    m = float(np.max(np.abs(x))) if len(x) else 0.0
    return x * (peak / m) if m > 1e-9 else x


def fade(x, ms=5):
    n = int(SR * ms / 1000)
    if n * 2 >= len(x):
        return x
    env = np.ones(len(x))
    env[:n] = np.linspace(0.0, 1.0, n)
    env[-n:] = np.linspace(1.0, 0.0, n)
    return x * env


def write_wav(name, x, peak=0.9):
    x = np.clip(normalize(fade(x, 4), peak), -1.0, 1.0)
    data = (x * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"  {name:24s} {len(x) / SR:5.2f}s")


def write_wav_stereo(name, left, right, peak=0.9):
    peak_val = max(float(np.max(np.abs(left))), float(np.max(np.abs(right))), 1e-9)
    left = np.clip(left * (peak / peak_val), -1.0, 1.0)
    right = np.clip(right * (peak / peak_val), -1.0, 1.0)
    data = np.empty(len(left) * 2, dtype="<i2")
    data[0::2] = (left * 32767).astype("<i2")
    data[1::2] = (right * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"  {name:24s} {len(left) / SR:5.2f}s")


# ----------------------------------------------------------------- sfx

def gen_shoot():
    n = int(SR * 0.35)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    body = lowpass(noise, 3200) * np.exp(-t * 22)
    thump = np.sin(2 * np.pi * 85 * t) * np.exp(-t * 16) * 0.9
    crack = highpass(noise, 2600) * np.exp(-t * 60) * 0.8
    return np.tanh((body * 0.75 + thump + crack) * 1.7)


def gen_impact():
    n = int(SR * 0.18)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    x = highpass(noise, 1700) * np.exp(-t * 45) * 0.9
    x += np.sin(2 * np.pi * 640 * t) * np.exp(-t * 40) * 0.25
    return x


def gen_enemy_hit():
    n = int(SR * 0.25)
    t = np.arange(n) / SR
    freq = 240 * np.exp(-t * 6) + 110
    tone = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t * 14)
    noise = lowpass(rng.standard_normal(n), 2800) * np.exp(-t * 28) * 0.5
    return tone + noise


def gen_enemy_death():
    n = int(SR * 1.1)
    t = np.arange(n) / SR
    freq = 300 * np.exp(-t * 1.8) + 55
    phase = 2 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) * np.exp(-t * 2.6)
    tone += 0.4 * np.sin(phase * 2.01) * np.exp(-t * 3.2)
    noise = lowpass(rng.standard_normal(n), 1200) * np.exp(-t * 5) * 0.35
    return tone + noise


def gen_player_hit():
    n = int(SR * 0.45)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * 65 * t) * np.exp(-t * 9)
    body = lowpass(rng.standard_normal(n), 900) * np.exp(-t * 12) * 0.6
    return thump + body


def gen_footstep(index):
    r = np.random.default_rng(100 + index)
    n = int(SR * 0.13)
    t = np.arange(n) / SR
    noise = r.standard_normal(n)
    x = highpass(lowpass(noise, 900 + 300 * index), 180) * np.exp(-t * (50 - 6 * index))
    x += lowpass(noise, 300) * np.exp(-t * 30) * 0.4
    return x


def gen_swing():
    n = int(SR * 0.35)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    env = np.exp(-((t - 0.13) ** 2) / (2 * 0.06 ** 2))
    return lowpass(highpass(noise, 500), 4200) * env


# ----------------------------------------------------------------- music

def midi_hz(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def add_wrapped(buf, start, sig):
    n = len(buf)
    i = int(start) % n
    end = i + len(sig)
    if end <= n:
        buf[i:end] += sig
    else:
        buf[i:] += sig[: n - i]
        buf[: end - n] += sig[n - i:]


def gen_music():
    """24 s seamless ambient loop: Am - F - C - G."""
    dur = 24.0
    n = int(SR * dur)
    chords = [(57, 60, 64), (53, 57, 60), (48, 52, 55), (55, 59, 62)]
    seg = n // len(chords)
    overlap = int(SR * 1.6)

    pad = np.zeros(n)
    bass = np.zeros(n)

    for ci, chord in enumerate(chords):
        length = seg + overlap
        tloc = np.arange(length) / SR
        env = np.ones(length)
        env[:overlap] = np.linspace(0.0, 1.0, overlap)
        env[-overlap:] = np.linspace(1.0, 0.0, overlap)

        voice = np.zeros(length)
        for m in chord:
            f = midi_hz(m)
            for detune in (-0.18, 0.0, 0.18):
                voice += np.sin(2 * np.pi * (f + detune) * tloc + ci * 0.7) / 9.0
            voice += 0.25 * np.sin(4 * np.pi * f * tloc) / 9.0
        add_wrapped(pad, ci * seg, voice * env * 0.55)

        bass_env = np.ones(length)
        bass_env[:overlap] = np.linspace(0.0, 1.0, overlap)
        bass_env[-overlap:] = np.linspace(1.0, 0.0, overlap)
        f = midi_hz(chord[0] - 12)
        add_wrapped(bass, ci * seg, np.sin(2 * np.pi * f * tloc) * bass_env * 0.32)

    # Gentle harp-like arpeggio over the chords.
    arp = np.zeros(n)
    notes = [m + 12 for chord in chords for m in chord]
    step = 0.5
    pos = 0.0
    k = 0
    while pos < dur:
        f = midi_hz(notes[k % len(notes)])
        length = int(SR * 0.9)
        tloc = np.arange(length) / SR
        tone = (np.sin(2 * np.pi * f * tloc) + 0.3 * np.sin(4 * np.pi * f * tloc))
        tone *= np.exp(-tloc * 5.0)
        add_wrapped(arp, int(pos * SR), tone * 0.09)
        pos += step
        k += 1

    def circ_delay(x, delay_s, gain):
        d = int(SR * delay_s)
        y = x.copy()
        for k in range(1, 4):
            y += (gain ** k) * np.roll(x, d * k)
        return y

    pad = circ_delay(pad, 0.29, 0.35)
    arp = circ_delay(arp, 0.375, 0.45)

    mono = pad * 0.75 + bass * 0.9 + arp * 0.8
    left = mono + 0.12 * np.roll(mono, 311)
    right = mono - 0.12 * np.roll(mono, 311)
    return left, right


# ----------------------------------------------------------------- main

def main():
    print("Generating sounds in", OUT)
    write_wav("sfx_shoot.wav", gen_shoot(), 0.85)
    write_wav("sfx_impact.wav", gen_impact(), 0.7)
    write_wav("sfx_enemy_hit.wav", gen_enemy_hit(), 0.75)
    write_wav("sfx_enemy_death.wav", gen_enemy_death(), 0.8)
    write_wav("sfx_player_hit.wav", gen_player_hit(), 0.85)
    write_wav("sfx_swing.wav", gen_swing(), 0.55)
    for i in range(1, 4):
        write_wav(f"sfx_footstep_{i}.wav", gen_footstep(i), 0.5)

    print("Generating music...")
    left, right = gen_music()
    wav_path = os.path.join(OUT, "music_town.wav")
    write_wav_stereo("music_town.wav", left, right, 0.72)

    ogg_path = os.path.join(OUT, "music_town.ogg")
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
             "-c:a", "libvorbis", "-q:a", "5", ogg_path],
            check=True,
        )
        os.remove(wav_path)
        print("  music_town.ogg          (ogg loop)")
    except Exception as exc:  # ffmpeg missing or failed
        print("  ffmpeg failed, keeping music_town.wav:", exc)


if __name__ == "__main__":
    main()
