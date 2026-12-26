"""Sounds nobody could record for us. Struck things ring in modes: each one a pitch that dies in its own time."""
import numpy as np
from scipy import signal
from dsp import SR, bp, hp, lp, db

rng = np.random.default_rng(7)


def modes(parts, length, hard=6000.0, seed=0):
    """parts: [Hz, strength, seconds to -60 dB, beat Hz]. hard: how much of the high modes the striker wakes."""
    r = np.random.default_rng(seed)
    t = np.arange(int(length * SR)) / SR
    y = np.zeros_like(t)
    for f, a, d, beat in parts:
        a = a / (1 + (f / hard) ** 2)
        env = 10 ** (-3 * t / d)
        p = r.uniform(0, 2 * np.pi)
        y += a * env * (np.sin(2 * np.pi * (f - beat / 2) * t + p) + (0.8 * np.sin(2 * np.pi * (f + beat / 2) * t + p * 0.7) if beat else 0))
    n = int(0.0012 * SR)
    y[:n] *= np.linspace(0, 1, n)
    m = min(int(0.25 * SR), len(y) // 3)
    y[-m:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))
    return y


def temple_bell(f0=108.0, length=9.0, seed=1, hard=900.0):
    """A bonsho: a thick bronze bell struck by a hanging log. A dull blow, then the long hum that swells and fades (unari)."""
    r = np.random.default_rng(seed)
    parts = [[f0, 1.0, 11.0, 0.9], [f0 * 1.63, 0.50, 7.0, 1.7], [f0 * 2.03, 0.62, 6.0, 1.3], [f0 * 2.61, 0.42, 4.5, 2.4],
             [f0 * 3.28, 0.30, 3.4, 3.1], [f0 * 4.05, 0.26, 2.4, 2.2], [f0 * 4.92, 0.20, 1.8, 4.0], [f0 * 5.83, 0.16, 1.3, 3.0], [f0 * 7.1, 0.12, 0.9, 5.0], [f0 * 8.6, 0.09, 0.6, 0]]
    y = modes([[f * r.uniform(0.997, 1.003), a * r.uniform(0.8, 1.2), d, b] for f, a, d, b in parts], length, hard, seed)
    n = int(0.09 * SR)
    thud = lp(r.normal(size=n), 420) * np.exp(-np.arange(n) / SR * 45)
    y[:n] += thud * 1.6
    return y


def blade(f0=2100.0, length=1.8, seed=0, long=1.4):
    """The after-ring of a good blade: a free bar (1 : 2.76 : 5.40 : 8.93), slightly bent by tang and curve."""
    r = np.random.default_rng(seed)
    parts = []
    for ratio, a, d in [(1.0, 1.0, 1.0), (1.51, 0.35, 0.8), (2.76, 0.70, 0.62), (3.9, 0.22, 0.45), (5.40, 0.35, 0.30), (8.93, 0.14, 0.14)]:
        f = f0 * ratio * r.uniform(0.985, 1.015)
        if f < 17000:
            parts.append([f, a * r.uniform(0.7, 1.2), long * d, r.uniform(1.5, 6.0)])
    return modes(parts, length, 9000, seed)


def rush(length, peak, lo, hi, seed=0, sharp=2.2, body=0.0):
    """Air torn by something that passes: noise whose pitch and strength rise to the moment of the strike and fall off behind it."""
    r = np.random.default_rng(seed)
    n = int(length * SR)
    t = np.arange(n) / SR
    s = np.where(t < peak, t / peak, np.maximum(1 - (t - peak) / (length - peak), 0) ** 1.6)
    s = np.clip(s, 0, 1)
    f, tt, Z = signal.stft(r.normal(size=n), SR, nperseg=512, noverlap=448)
    sp = np.interp(tt, t, s)
    centre = lo * (hi / lo) ** (sp ** 1.2)
    G = np.exp(-(np.log2(np.maximum(f, 20)[:, None] / centre[None]) / 0.75) ** 2) + body * np.exp(-(np.log2(np.maximum(f, 20)[:, None] / (centre[None] * 0.25)) / 0.6) ** 2)
    y = signal.istft(Z * G * sp[None] ** sharp, SR, nperseg=512, noverlap=448)[1]
    return np.pad(y, (0, max(n - len(y), 0)))[:n]


def thump(f0=62.0, length=0.45, drop=1.7, seed=0, t60=0.35):
    """The weight under a blow: a low tone that sinks as it dies."""
    t = np.arange(int(length * SR)) / SR
    f = f0 * (1 + (drop - 1) * np.exp(-t * 38))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * 10 ** (-3 * t / t60)
    n = int(0.002 * SR)
    y[:n] *= np.linspace(0, 1, n)
    return y


def grains(length, rate, lo, hi, seed=0, ms=(1.5, 7.0), shape=None):
    """Many tiny snaps: leaves, grit, sparks. rate: how many a second; shape(t) 0..1 thins them out over time."""
    r = np.random.default_rng(seed)
    n = int(length * SR)
    y = np.zeros(n)
    for _ in range(int(rate * length)):
        at = r.uniform(0, length)
        if shape and r.uniform() > shape(at):
            continue
        m = int(r.uniform(*ms) * SR / 1000)
        i = int(at * SR)
        if i + m >= n:
            continue
        y[i:i + m] += r.normal(size=m) * np.exp(-np.arange(m) / m * 5) * r.lognormal(-1, 0.8)
    return bp(y, lo, hi, 1)
