"""Everything the sound workshop needs: load, cut takes, clean, filter, layer, place in a yard, bring to one loudness.
Mono sounds are 1-D arrays, stereo ones have the shape (2, n). 44.1 kHz throughout."""
import glob, os, re, subprocess
import numpy as np
from scipy import signal

SR = 44100
RAW = os.environ.get("SOUND_SOURCES", "/tmp/sfx/raw")
used = {}                       # sound being built -> set of source files (for the table of licences)
now = None


def db(x):
    return 10.0 ** (x / 20.0)


def src(pack, pattern):
    """All files of a pack whose name matches, sorted. One copy each, the best format first."""
    rank = {".wav": 0, ".flac": 0, ".aif": 0, ".ogg": 1, ".mp3": 2}
    best = {}
    for f in glob.glob(glob.escape(os.path.join(RAW, pack)) + "/**/*", recursive=True):
        stem, ext = os.path.splitext(os.path.basename(f))
        if ext.lower() in rank and re.search(pattern, stem) and (stem not in best or rank[ext.lower()] < best[stem][0]):
            best[stem] = (rank[ext.lower()], f)
    out = [best[k][1] for k in sorted(best)]
    if not out:
        raise SystemExit("no source: %s / %s" % (pack, pattern))
    return out


def load(f, start=0.0, length=None, stereo=False):
    if os.sep + "kept" + os.sep in f:            # approved: made of these two takes
        used.setdefault(now, set()).update("15-vocal-male-strainhurtpainjump-sounds/slightscreams/slightscream-%s.flac" % k for k in ("03", "04"))
    else:
        used.setdefault(now, set()).add(os.path.relpath(f, RAW))
    cut = ["-ss", str(start)] if start else []
    cut += ["-t", str(length)] if length else []
    r = subprocess.run(["ffmpeg", "-v", "error", *cut, "-i", f, "-f", "f32le", "-ac", "2" if stereo else "1", "-ar", str(SR), "-"], capture_output=True).stdout
    x = np.frombuffer(r, np.float32).astype(np.float64)
    if stereo:
        x = x.reshape(-1, 2).T
    return x - x.mean(-1, keepdims=stereo)


# ---------- filters ----------
def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "high", fs=SR, output="sos"), x)


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "low", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return lp(hp(x, lo, order), hi, order)


def bell(x, f, gain, q=1.0):
    a = db(gain / 2)
    w = 2 * np.pi * f / SR
    al = np.sin(w) / (2 * q)
    b = [1 + al * a, -2 * np.cos(w), 1 - al * a]
    c = [1 + al / a, -2 * np.cos(w), 1 - al / a]
    return signal.lfilter(np.array(b) / c[0], np.array(c) / c[0], x)


def shelf(x, f, gain, high=True):
    """A soft shelf: what lies above (or below) f comes out louder or quieter."""
    part = hp(x, f, 1) if high else lp(x, f, 1)
    return x + part * (db(gain) - 1)


# ---------- shape ----------
def fade(x, a=0.002, b=0.02):
    x = x.copy()
    n, m = min(int(a * SR), x.shape[-1] // 2), min(int(b * SR), x.shape[-1] // 2)
    if n:
        x[..., :n] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))
    if m:
        x[..., -m:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))
    return x


def env(x, ms=5.0):
    n = max(int(ms * SR / 1000), 1)
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "same") + 1e-20)


def trim(x, on=-34.0, off=-55.0, pre=0.003, tail=0.05, most=None):
    """Starts just before the sound does, ends where it has died away."""
    e = env(x)
    top = e.max()
    i = np.argmax(e > top * db(on))
    j = len(e) - np.argmax(e[::-1] > top * db(off))
    y = x[max(i - int(pre * SR), 0):min(j + int(tail * SR), len(x))]
    if most:
        y = y[:int(most * SR)]
    return fade(y, min(pre, 0.003), tail if not most else max(tail, min(most * 0.35, 0.25)))


def takes(x, gap=0.18, on=-26.0, floor=-34.0, least=0.03):
    """Cuts a recording with several tries into single ones."""
    e = env(x, 12)
    loud = e > e.max() * db(on)
    idx = np.flatnonzero(loud)
    if len(idx) == 0:
        return []
    cuts = np.flatnonzero(np.diff(idx) > gap * SR)
    starts = [idx[0]] + [idx[c + 1] for c in cuts]
    out = []
    for k, s in enumerate(starts):
        end = starts[k + 1] - int(0.02 * SR) if k + 1 < len(starts) else len(x)
        s0 = s
        while s0 > 0 and s - s0 < 0.12 * SR and e[s0] > e[s:s + 2000].max() * db(floor):
            s0 -= 32
        if end - s > least * SR:
            out.append(x[max(s0 - 130, 0):end])
    return out


def decay(x, t60, start=0.0):
    """Lets a sound die away in t60 seconds, from `start` on."""
    t = np.maximum(np.arange(x.shape[-1]) / SR - start, 0)
    return x * 10 ** (-3 * t / t60)


def one(x, hold=0.03, fall=0.30):
    """A single blow: whatever strikes again after it in the recording is held down. It may lose 40 dB in `fall` seconds, never gain."""
    e = env(x, 4)
    k = int(np.argmax(e))
    t = np.maximum((np.arange(len(x)) - k) / SR - hold, 0)
    top = e[k] * 10 ** (-2 * t / fall)
    g = np.where(np.arange(len(x)) > k, np.minimum(1, top / e), 1.0)
    return x * signal.filtfilt(np.ones(180) / 180, 1, g) if len(x) > 600 else x * g


def pitch(x, semis):
    """Like a tape: lower and longer, or higher and shorter."""
    if abs(semis) < 0.01:
        return x
    n = int(round(x.shape[-1] * 2 ** (-semis / 12)))
    return signal.resample(np.pad(x, (0, 256)), n + int(256 * 2 ** (-semis / 12)))[:n] if x.ndim == 1 else np.stack([pitch(c, semis) for c in x])


def voice(x, f0=1.0, size=1.0, slow=1.0):
    """Another throat for the same voice: f0 = pitch factor, size > 1 = a bigger body (its resonances lie lower)."""
    import pyworld as pw
    f, t = pw.harvest(x, SR, f0_floor=60, f0_ceil=900)
    v = f[f > 0]
    if len(v):                       # the finder sometimes jumps an octave, and then the voice breaks: back to where the throat is
        m = np.median(v)
        f = np.where(f <= 0, 0, np.where(f < m * 0.62, np.minimum(f * 2, m * 1.4), np.where(f > m * 1.7, f / 2, f)))
        on = f > 0
        f = np.where(on, signal.medfilt(np.where(on, f, m), 7), 0)
    sp = pw.cheaptrick(x, f, t, SR)
    ap = pw.d4c(x, f, t, SR)
    if size != 1.0:
        n = sp.shape[1]
        at = np.minimum(np.arange(n) * size, n - 1)
        for m in (sp, ap):
            for i in range(len(m)):
                m[i] = np.interp(at, np.arange(n), m[i])
    y = pw.synthesize(f * f0, sp, ap, SR, frame_period=5.0 * slow)
    return y


def same_man(x, f0=0.56, size=1.12):
    """The ronin's throat: the treatment of his two approved grunts, but with the pitch measured by Praat.
    The old finder lost the pitch of rough voices, and then they sounded like machines."""
    import parselmouth as pm
    import pyworld as pw
    p = pm.Sound(x, SR).to_pitch_ac(time_step=0.005, pitch_floor=180, pitch_ceiling=480, octave_cost=0.03, octave_jump_cost=0.9, voicing_threshold=0.30)
    v = p.selected_array["frequency"]
    t = np.arange(0, len(x) / SR, 0.005)
    f = np.interp(t, p.xs(), v, 0, 0)
    f[f < 170] = 0
    sp = pw.cheaptrick(x, f, t, SR)
    ap = pw.d4c(x, f, t, SR)
    n = sp.shape[1]
    at = np.minimum(np.arange(n) * size, n - 1)
    for m in (sp, ap):
        for i in range(len(m)):
            m[i] = np.interp(at, np.arange(n), m[i])
    return pw.synthesize(f * f0, sp, ap, SR)


def plain(f, low=70, high=14000, semis=0.0, most=None, **k):
    """A recording as it is: cut out, faded, nothing else worth the name."""
    x = lp(hp(trim(load(f), on=-32, off=-46, most=most, **k), low), high)
    return pitch(x, semis)


def clean(x, amount=12.0, quiet=20):
    """Takes steady noise out: every frequency that is not clearly above its own quiet level is turned down."""
    n = 2048
    f, t, Z = signal.stft(x, SR, nperseg=n, noverlap=n * 3 // 4)
    m = np.abs(Z)
    floor = np.percentile(m, quiet, axis=1, keepdims=True) * 2.4
    g = np.clip((m / (floor + 1e-12) - 1) / 2.0, 0, 1)
    g = signal.convolve2d(g, np.ones((5, 3)) / 15, "same")
    g = db(-amount) + (1 - db(-amount)) * g
    return signal.istft(Z * g, SR, nperseg=n, noverlap=n * 3 // 4)[1][:x.shape[-1]]


def mix(*parts):
    """mix((sound, dB, seconds later), ...): each part is first brought to one loudness, so the dB mean what they say."""
    n = max(int((p[2] if len(p) > 2 else 0) * SR) + len(p[0]) for p in parts)
    y = np.zeros(n)
    for p in parts:
        i = int((p[2] if len(p) > 2 else 0) * SR)
        y[i:i + len(p[0])] += p[0] * db(p[1] - loud(p[0]))
    return y


def warm(x, drive=1.5):
    k = np.abs(x).max() + 1e-12
    return np.tanh(x / k * drive) / np.tanh(drive) * k


# ---------- the open air ----------
_rooms = {}


def outside(x, wet=-20.0, kind="yard", seed=1):
    """Early reflections of rock and wall, and a dark, short tail. No hall: they stand outdoors."""
    key = (kind, seed)
    if key not in _rooms:
        r = np.random.default_rng(seed)
        T, first, lo, hi = {"yard": (1.1, 0.020, 180, 3200), "forest": (1.6, 0.030, 200, 2400), "far": (3.2, 0.050, 120, 1700)}[kind]
        n = int(T * SR)
        t = np.arange(n) / SR
        h = r.normal(size=n) * 10 ** (-3 * t / T) * np.clip((t - first) / 0.05, 0, 1) * 0.045
        for _ in range(9):
            h[int(r.uniform(first, 0.14) * SR)] += r.choice([-1, 1]) * r.uniform(0.25, 0.8)
        _rooms[key] = bp(h, lo, hi, 1) / np.sqrt((bp(h, lo, hi, 1) ** 2).sum())
    h = _rooms[key]
    y = signal.fftconvolve(x, h)
    return np.pad(x, (0, len(h) - 1)) + y * db(wet)


# ---------- loudness ----------
def kweight(x):
    b, a = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585]      # ITU-R BS.1770 at 48 kHz: near enough at 44.1
    x = signal.lfilter(b, a, x)
    return signal.lfilter([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621], x)


def loud(x, ms=100.0):
    """The loudest tenth of a second, weighted like the ear does it."""
    if x.ndim == 2:
        return 10 * np.log10(sum(10 ** (loud(c, ms) / 10) for c in x) / 2)
    n = int(ms * SR / 1000)
    p = kweight(np.pad(x, (0, n))) ** 2
    c = np.cumsum(np.insert(p, 0, 0))
    return 10 * np.log10(((c[n:] - c[:-n]) / n).max() + 1e-12) - 0.691


def limit(x, top=-1.5):
    """Holds single peaks down without touching the rest."""
    c = db(top)
    p = np.abs(x) if x.ndim == 1 else np.abs(x).max(0)
    if p.max() <= c:
        return x
    need = np.minimum(1.0, c / np.maximum(p, 1e-9))
    n = int(0.0015 * SR) * 2 + 1
    from scipy.ndimage import minimum_filter1d
    g = minimum_filter1d(need, n)
    g = signal.fftconvolve(np.pad(g, n, mode="edge"), signal.windows.hann(n) / signal.windows.hann(n).sum(), "same")[n:-n]
    y = x * np.minimum(g, 1)
    return np.clip(y, -c, c)


def finish(x, level=-14.0):
    x = x - x.mean(-1, keepdims=x.ndim == 2)
    x = hp(x, 28, 1)
    if x.ndim == 1:
        x = fade(x, 0.0008, 0.015)
    for _ in range(3):                 # the limiter eats a little: ask again
        x = limit(x * db(min(level - loud(x), 30)))
    return x


# ---------- loops ----------
def loop(x, cross=2.0):
    """The end is laid over the beginning, so nothing marks the seam."""
    n = int(cross * SR)
    t = np.linspace(0, 1, n)
    a, b = np.sqrt(0.5 - 0.5 * np.cos(np.pi * t)), np.sqrt(0.5 + 0.5 * np.cos(np.pi * t))
    y = x[..., :-n].copy()
    y[..., :n] = x[..., :n] * a + x[..., -n:] * b
    return y


def even(x, ms=400, amount=0.6):
    """Quiets the loudest spots of an ambience, so that no single noise betrays the loop."""
    p = x if x.ndim == 1 else x.mean(0)
    e = env(p, ms)
    g = (np.median(e) / np.maximum(e, np.median(e) * 0.5)) ** amount
    return x * np.minimum(g, 1.6)
