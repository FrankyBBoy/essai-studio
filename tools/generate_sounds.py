"""Génère les effets sonores du jeu (assets/sounds/*.wav) par synthèse.

Aucun fichier externe ni licence : tout est calculé ici. Relancer après modification :
    python3 tools/generate_sounds.py
"""
import wave
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
RNG = np.random.default_rng(7)


def t(duration: float) -> np.ndarray:
    return np.arange(int(RATE * duration)) / RATE


def env(n: int, attack: float = 0.005, decay: float = 8.0) -> np.ndarray:
    x = np.arange(n) / RATE
    a = np.clip(x / max(attack, 1e-4), 0, 1)
    return a * np.exp(-decay * x)


def tone(freq, duration, decay=8.0, shape="sine", attack=0.005):
    x = t(duration)
    f = np.full_like(x, freq) if np.isscalar(freq) else freq
    phase = 2 * np.pi * np.cumsum(f) / RATE
    if shape == "square":
        w = np.sign(np.sin(phase)) * 0.5
    elif shape == "triangle":
        w = 2 / np.pi * np.arcsin(np.sin(phase))
    else:
        w = np.sin(phase)
    return w * env(len(x), attack, decay)


def noise(duration, decay=6.0, lowpass=0.2):
    n = int(RATE * duration)
    w = RNG.uniform(-1, 1, n)
    out = np.zeros(n)
    acc = 0.0
    for i in range(n):  # filtre passe-bas simple
        acc += lowpass * (w[i] - acc)
        out[i] = acc
    return out / (np.abs(out).max() + 1e-9) * env(n, 0.002, decay)


def seq(*parts, gap=0.0):
    silence = np.zeros(int(RATE * gap))
    chunks = []
    for p in parts:
        chunks += [p, silence]
    return np.concatenate(chunks)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def save(name, data, volume=0.7):
    data = data / (np.abs(data).max() + 1e-9) * volume
    pcm = (data * 32767).astype(np.int16)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(pcm.tobytes())


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    save("hit", mix(tone(988, 0.12, 18), 0.5 * tone(1480, 0.12, 22)), 0.5)
    save("miss", mix(tone(np.linspace(300, 160, int(RATE * 0.2)), 0.2, 12, "square"), 0.3 * noise(0.08, 40)), 0.5)
    save("game_over", seq(*[tone(f, 0.18, 9, "triangle") for f in (392, 330, 262)], tone(196, 0.6, 4, "triangle")), 0.6)
    save("click", tone(660, 0.04, 70, "triangle"), 0.35)


if __name__ == "__main__":
    main()
