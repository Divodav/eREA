"""Génère les sons de notification eREA (synthèse, aucun droit d'auteur).

Timbres de cloche, marimba et carillon construits par synthèse additive
(partiels inharmoniques, décroissance par partiel), petite réverbération de
type Schroeder, limiteur doux. Sortie WAV 44,1 kHz 16 bits mono.

    python scripts/generate_sounds.py

Écrit :
- packages/erea_mobile/assets/sounds/*.wav   (sons joués dans l'app)
- apps/erea_{client,pro}/android/app/src/main/res/raw/*.wav
  (sons des canaux de notification Android, app fermée)
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, lfilter, sosfilt

SR = 44100
ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "packages" / "erea_mobile" / "assets" / "sounds"
RAW_DIRS = [
    ROOT / "apps" / app / "android" / "app" / "src" / "main" / "res" / "raw"
    for app in ("erea_client", "erea_pro")
]


def note(name: str) -> float:
    """'A4' → 440 Hz ; accepte les dièses ('C#5')."""
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    letter, rest = name[0], name[1:]
    shift = 0
    if rest.startswith("#"):
        shift, rest = 1, rest[1:]
    elif rest.startswith("b"):
        shift, rest = -1, rest[1:]
    semis = names[letter] + shift + (int(rest) - 4) * 12
    return 440.0 * 2 ** (semis / 12)


def silence(seconds: float) -> np.ndarray:
    return np.zeros(int(SR * seconds))


def _t(seconds: float) -> np.ndarray:
    return np.arange(int(SR * seconds)) / SR


def _attack(sig: np.ndarray, ms: float) -> np.ndarray:
    n = min(len(sig), int(SR * ms / 1000))
    if n > 0:
        sig[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    return sig


def partials(freq: float, dur: float, spec, attack_ms: float = 2.0) -> np.ndarray:
    """spec : liste (ratio, amplitude, durée de décroissance en s)."""
    t = _t(dur)
    out = np.zeros_like(t)
    for ratio, amp, decay in spec:
        f = freq * ratio
        if f >= SR / 2.2:
            continue
        out += amp * np.sin(2 * np.pi * f * t) * np.exp(-t / decay)
    return _attack(out, attack_ms)


def bell(freq: float, dur: float = 1.6, bright: float = 1.0) -> np.ndarray:
    """Cloche/carillon clair (partiels de cloche tubulaire)."""
    return partials(
        freq,
        dur,
        [
            (1.0, 1.0, 0.9),
            (2.0, 0.42 * bright, 0.55),
            (2.76, 0.30 * bright, 0.35),
            (4.07, 0.18 * bright, 0.22),
            (5.40, 0.10 * bright, 0.14),
            (6.80, 0.05 * bright, 0.09),
            (0.5, 0.12, 1.2),
        ],
        attack_ms=1.5,
    )


def marimba(freq: float, dur: float = 0.7) -> np.ndarray:
    """Lame de bois frappée : fondamentale ronde, partiels très brefs."""
    body = partials(
        freq,
        dur,
        [(1.0, 1.0, 0.32), (3.93, 0.32, 0.06), (9.2, 0.12, 0.02), (2.0, 0.08, 0.12)],
        attack_ms=1.0,
    )
    click = np.random.default_rng(7).normal(0, 1, int(SR * 0.006))
    click *= np.exp(-np.linspace(0, 6, len(click))) * 0.25
    body[: len(click)] += click
    return body


def soft(freq: float, dur: float = 0.9) -> np.ndarray:
    """Note douce et ronde (sinus + octave légère), pour les infos calmes."""
    return partials(
        freq,
        dur,
        [(1.0, 1.0, 0.45), (2.0, 0.22, 0.25), (3.0, 0.08, 0.15)],
        attack_ms=8.0,
    )


def place(track: np.ndarray, sig: np.ndarray, at: float, gain: float = 1.0) -> np.ndarray:
    start = int(SR * at)
    end = start + len(sig)
    if end > len(track):
        track = np.concatenate([track, np.zeros(end - len(track))])
    track[start:end] += sig * gain
    return track


def reverb(sig: np.ndarray, mix: float = 0.18, size: float = 1.0) -> np.ndarray:
    """Réverbération de Schroeder (4 filtres en peigne + 2 passe-tout)."""
    tail = np.concatenate([sig, np.zeros(int(SR * 0.6 * size))])
    wet = np.zeros_like(tail)
    for delay_ms, g in ((29.7, 0.78), (37.1, 0.76), (41.1, 0.74), (43.7, 0.72)):
        d = int(SR * delay_ms * size / 1000)
        b = np.zeros(d + 1)
        b[0] = 1.0
        a = np.zeros(d + 1)
        a[0], a[d] = 1.0, -g
        wet += lfilter(b, a, tail)
    for delay_ms, g in ((5.0, 0.7), (1.7, 0.7)):
        d = int(SR * delay_ms / 1000)
        b = np.zeros(d + 1)
        a = np.zeros(d + 1)
        b[0], b[d] = -g, 1.0
        a[0], a[d] = 1.0, -g
        wet = lfilter(b, a, wet)
    # Réverbération assombrie : pas de sifflement dans les aigus.
    wet = sosfilt(butter(2, 5500, "low", fs=SR, output="sos"), wet)
    wet /= max(np.max(np.abs(wet)), 1e-9)
    dry_peak = max(np.max(np.abs(sig)), 1e-9)
    return tail + mix * wet * dry_peak


def finish(sig: np.ndarray, peak_db: float = -1.0, fade_ms: float = 60) -> np.ndarray:
    sig = sig - np.mean(sig)
    # Coupe les infra-basses inaudibles sur un haut-parleur de téléphone.
    sig = sosfilt(butter(2, 120, "high", fs=SR, output="sos"), sig)
    sig = np.tanh(1.2 * sig / max(np.max(np.abs(sig)), 1e-9)) / np.tanh(1.2)
    n = int(SR * fade_ms / 1000)
    sig[-n:] *= np.linspace(1, 0, n) ** 2
    # Rogne le silence final.
    keep = np.nonzero(np.abs(sig) > 10 ** (-60 / 20))[0]
    if len(keep):
        sig = sig[: keep[-1] + int(SR * 0.02)]
    return sig * 10 ** (peak_db / 20)


# ─────────────────────────────────────────────────────────────────────────────
# Les sons
# ─────────────────────────────────────────────────────────────────────────────


def new_request() -> np.ndarray:
    """Pro : nouvelle demande — motif de marimba insistant, joué deux fois."""
    track = silence(0.1)
    motif = [("G5", 0.0), ("B5", 0.11), ("D6", 0.22), ("G6", 0.33)]
    for bar in (0.0, 0.95):
        for name, at in motif:
            track = place(track, marimba(note(name)), bar + at, 0.9)
            track = place(track, marimba(note(name) / 2), bar + at, 0.35)
        track = place(track, bell(note("D7"), 0.9, 0.6), bar + 0.33, 0.18)
    return finish(reverb(track, 0.16), peak_db=-0.5)


def new_request_ring() -> np.ndarray:
    """Pro, app fermée : sonnerie « appel entrant » d'environ 9 s.

    Le motif de la nouvelle demande, répété cinq fois avec une respiration,
    pour être entendu téléphone dans la poche pendant le temps de réponse.
    """
    track = silence(0.1)
    motif = [("G5", 0.0), ("B5", 0.11), ("D6", 0.22), ("G6", 0.33)]
    for ring in range(5):
        start = ring * 1.8
        for bar in (start, start + 0.62):
            for name, at in motif:
                track = place(track, marimba(note(name)), bar + at, 0.9)
                track = place(track, marimba(note(name) / 2), bar + at, 0.35)
            track = place(track, bell(note("D7"), 0.9, 0.6), bar + 0.33, 0.18)
    return finish(reverb(track, 0.14), peak_db=-0.5)


def order_confirmed() -> np.ndarray:
    """Client : demande envoyée — souffle montant puis « ping »."""
    dur = 0.32
    noise = np.random.default_rng(3).normal(0, 1, int(SR * dur))
    sweep = np.zeros_like(noise)
    sos_bank = [
        butter(2, [f, f * 1.6], "band", fs=SR, output="sos")
        for f in np.geomspace(500, 4000, 8)
    ]
    seg = len(noise) // len(sos_bank)
    for i, sos in enumerate(sos_bank):
        sweep[i * seg : (i + 1) * seg] = sosfilt(sos, noise)[i * seg : (i + 1) * seg]
    sweep *= np.sin(np.linspace(0, np.pi, len(sweep))) * 0.18
    track = place(silence(0.05), sweep, 0.0)
    track = place(track, bell(note("E6"), 1.0), 0.26, 0.9)
    track = place(track, bell(note("B6"), 0.8, 0.7), 0.34, 0.35)
    return finish(reverb(track, 0.2))


def offer_accepted() -> np.ndarray:
    """Client : un pro a accepté — arpège de carillon lumineux."""
    track = silence(0.05)
    for i, name in enumerate(["C6", "E6", "G6", "C7"]):
        track = place(track, bell(note(name), 1.4), i * 0.085, 0.85 - i * 0.08)
    track = place(track, soft(note("C5"), 1.2), 0.0, 0.35)
    return finish(reverb(track, 0.22))


def order_update() -> np.ndarray:
    """Canal « Suivi de commande » (push) : trois notes claires."""
    track = silence(0.03)
    for i, name in enumerate(["G5", "C6", "E6"]):
        track = place(track, bell(note(name), 1.1), i * 0.12, 0.85)
    return finish(reverb(track, 0.2))


def pro_arrived() -> np.ndarray:
    """Client : le pro est arrivé — « ding-dong » de sonnette."""
    track = silence(0.03)
    track = place(track, bell(note("E5"), 1.6, 0.8), 0.0, 1.0)
    track = place(track, bell(note("E6"), 1.0, 0.5), 0.0, 0.18)
    track = place(track, bell(note("C5"), 1.9, 0.8), 0.48, 1.0)
    track = place(track, bell(note("C6"), 1.2, 0.5), 0.48, 0.18)
    return finish(reverb(track, 0.24, 1.2))


def completed() -> np.ndarray:
    """Prestation terminée — accord majeur qui s'épanouit + étincelle."""
    track = silence(0.03)
    for i, name in enumerate(["C5", "E5", "G5", "C6"]):
        track = place(track, bell(note(name), 1.8), i * 0.06, 0.6)
    for i, name in enumerate(["E7", "G7"]):
        track = place(track, bell(note(name), 0.6, 0.4), 0.32 + i * 0.07, 0.16)
    return finish(reverb(track, 0.26, 1.2))


def cancelled() -> np.ndarray:
    """Commande annulée — deux notes douces descendantes (sans alarme)."""
    track = silence(0.03)
    track = place(track, soft(note("A5"), 0.7), 0.0, 1.0)
    track = place(track, soft(note("E5"), 1.0), 0.24, 1.0)
    return finish(reverb(track, 0.15), peak_db=-3.0)


def expired() -> np.ndarray:
    """Recherche expirée — trois notes descendantes, discrètes."""
    track = silence(0.03)
    for i, name in enumerate(["G5", "E5", "C5"]):
        track = place(track, soft(note(name), 0.8), i * 0.17, 1.0 - i * 0.1)
    return finish(reverb(track, 0.15), peak_db=-3.0)


def countdown() -> np.ndarray:
    """Dernières secondes — tic de bois sec."""
    tick = marimba(note("E6"), 0.12)
    noise = np.random.default_rng(11).normal(0, 1, int(SR * 0.02))
    noise = sosfilt(butter(2, [1800, 4200], "band", fs=SR, output="sos"), noise)
    noise *= np.exp(-np.linspace(0, 8, len(noise))) * 0.5
    tick[: len(noise)] += noise
    return finish(tick, peak_db=-4.0, fade_ms=15)


def payment() -> np.ndarray:
    """Recharge réussie — pièces qui tintent."""
    track = silence(0.03)
    for i, (name, gain) in enumerate([("B6", 0.9), ("E7", 0.8), ("B6", 0.35), ("E7", 0.3)]):
        track = place(track, bell(note(name), 0.9, 1.3), i * 0.075, gain)
    return finish(reverb(track, 0.18))


def review() -> np.ndarray:
    """Nouvel avis — scintillement pentatonique ascendant."""
    track = silence(0.03)
    for i, name in enumerate(["C6", "D6", "E6", "G6", "A6", "C7"]):
        track = place(track, bell(note(name), 0.8, 0.8), i * 0.045, 0.55)
    return finish(reverb(track, 0.25))


def notification() -> np.ndarray:
    """Information de compte — « pop » à deux notes, doux."""
    track = silence(0.03)
    track = place(track, bell(note("A5"), 0.9, 0.7), 0.0, 0.9)
    track = place(track, bell(note("E6"), 1.1, 0.7), 0.12, 0.9)
    return finish(reverb(track, 0.2), peak_db=-2.0)


SOUNDS = {
    "new_request": new_request,
    "new_request_ring": new_request_ring,
    "confirm": order_confirmed,
    "accepted": offer_accepted,
    "order_update": order_update,
    "pro_arrived": pro_arrived,
    "completed": completed,
    "cancelled": cancelled,
    "expired": expired,
    "countdown": countdown,
    "payment": payment,
    "review": review,
    "notification": notification,
}

# Sons des canaux Android (app fermée). Noms de ressource : [a-z0-9_].
RAW = {
    "erea_new_request": "new_request",
    "erea_new_request_ring": "new_request_ring",
    "erea_order_update": "order_update",
    "erea_pro_arrived": "pro_arrived",
    "erea_notification": "notification",
}

PRO_ONLY_RAW = {"erea_new_request_ring"}


def write_wav(path: Path, sig: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(sig, -1, 1)
    pcm = (pcm * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def main() -> None:
    rendered = {}
    for name, make in SOUNDS.items():
        sig = make()
        rendered[name] = sig
        write_wav(ASSETS / f"{name}.wav", sig)
        print(f"{name}.wav  {len(sig) / SR:.2f} s")
    for raw_name, source in RAW.items():
        for folder in RAW_DIRS:
            # La sonnerie de nouvelle demande ne sert qu'à eREA Pro.
            if raw_name in PRO_ONLY_RAW and "erea_pro" not in str(folder):
                continue
            write_wav(folder / f"{raw_name}.wav", rendered[source])
    print(f"Canaux Android : {', '.join(RAW)}")


if __name__ == "__main__":
    main()
