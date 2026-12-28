#!/usr/bin/env python3
"""Áudio original sintetizado de Coroa em Ruínas (Fase 3, Etapa B).

Sem custo e sem assets de terceiros: todos os sons são gerados aqui por
síntese (senoides, ruído filtrado e envelopes) e gravados em WAV, depois
convertidos para OGG Vorbis com ffmpeg (arquivos pequenos p/ a Web).

Uso: python3 game/audio/generate_audio.py
Saída: game/audio/sound/*.ogg (+ WAV intermediários em /tmp).
Registro de origem: docs/ASSET_LICENSES.md.
"""
import math
import os
import random
import struct
import subprocess
import wave

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sound")
TMP_DIR = "/tmp/coroa-audio-wav"
rng = random.Random(20261228)


def envelope(n, attack=0.005, decay_pow=2.0):
    env = []
    attack_n = max(1, int(attack * SR))
    for i in range(n):
        a = min(1.0, i / attack_n)
        d = (1.0 - i / max(1, n - 1)) ** decay_pow
        env.append(a * d)
    return env


def tone(freq, seconds, amp=0.5, harmonics=(1.0,), glide_to=None,
         decay_pow=2.0, attack=0.005):
    n = int(seconds * SR)
    env = envelope(n, attack, decay_pow)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = freq if glide_to is None else freq + (glide_to - freq) * (i / n)
        phase += 2 * math.pi * f / SR
        value = 0.0
        for k, h_amp in enumerate(harmonics, start=1):
            value += h_amp * math.sin(phase * k)
        out.append(amp * env[i] * value)
    return out


def noise(seconds, amp=0.5, lowpass=0.2, decay_pow=2.0, sweep_to=None):
    """Ruído branco com passa-baixas de 1 polo; sweep_to muda o corte."""
    n = int(seconds * SR)
    env = envelope(n, 0.003, decay_pow)
    out = []
    state = 0.0
    for i in range(n):
        alpha = lowpass if sweep_to is None else \
            lowpass + (sweep_to - lowpass) * (i / n)
        state += alpha * (rng.uniform(-1, 1) - state)
        out.append(amp * env[i] * state * 2.2)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for track in tracks:
        for i, value in enumerate(track):
            out[i] += value
    return out


def sequence(notes):
    """notes: lista de (início_s, amostras)."""
    n = max(int(start * SR) + len(s) for start, s in notes)
    out = [0.0] * n
    for start, samples in notes:
        offset = int(start * SR)
        for i, value in enumerate(samples):
            out[offset + i] += value
    return out


def normalize(samples, peak=0.85):
    top = max(1e-6, max(abs(s) for s in samples))
    gain = peak / top
    return [s * gain for s in samples]


def write_wav(name, samples):
    os.makedirs(TMP_DIR, exist_ok=True)
    path = os.path.join(TMP_DIR, name + ".wav")
    frames = b"".join(
        struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767))
        for s in samples)
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(frames)
    return path


def note_freq(semitones_from_a4):
    return 440.0 * (2.0 ** (semitones_from_a4 / 12.0))


def build_sounds():
    sounds = {}
    # UI: clique curto e amigável.
    sounds["ui_click"] = tone(880, 0.08, 0.35, (1.0, 0.3), glide_to=660)
    # Soltar/encaixe: batida macia de madeira.
    sounds["drop"] = mix(
        tone(180, 0.16, 0.55, (1.0, 0.4, 0.15), glide_to=110),
        noise(0.08, 0.18, lowpass=0.25))
    # Colisão forte: baque com ruído.
    sounds["impact"] = mix(
        tone(120, 0.22, 0.6, (1.0, 0.5), glide_to=65),
        noise(0.18, 0.45, lowpass=0.35, sweep_to=0.08))
    # Magias por mago.
    sounds["magic_fogo"] = mix(
        noise(0.75, 0.8, lowpass=0.5, sweep_to=0.04, decay_pow=1.6),
        tone(90, 0.7, 0.65, (1.0, 0.6, 0.3), glide_to=42, decay_pow=1.6))
    sounds["magic_gelo"] = sequence([
        (0.00, tone(1568, 0.5, 0.32, (1.0, 0.25))),
        (0.09, tone(2093, 0.5, 0.30, (1.0, 0.25))),
        (0.18, tone(2637, 0.55, 0.28, (1.0, 0.2))),
        (0.00, noise(0.4, 0.10, lowpass=0.9, sweep_to=0.5)),
    ])
    sounds["magic_natureza"] = mix(
        tone(294, 0.75, 0.42, (1.0, 0.5, 0.2), glide_to=587, decay_pow=1.4),
        tone(147, 0.75, 0.30, (1.0, 0.4), glide_to=294, decay_pow=1.4),
        noise(0.6, 0.12, lowpass=0.15, sweep_to=0.05))
    sounds["magic_arcano"] = mix(
        tone(1319, 0.6, 0.36, (1.0, 0.35, 0.15), glide_to=330, decay_pow=1.5),
        tone(1976, 0.6, 0.20, (1.0, 0.2), glide_to=494, decay_pow=1.5))
    # Puzzle.
    sounds["puzzle_ok"] = sequence([
        (0.00, tone(note_freq(7), 0.32, 0.4, (1.0, 0.3))),    # E5
        (0.13, tone(note_freq(12), 0.45, 0.4, (1.0, 0.3))),   # A5
    ])
    sounds["puzzle_erro"] = sequence([
        (0.00, tone(note_freq(-5), 0.22, 0.35, (1.0, 0.45, 0.2))),
        (0.16, tone(note_freq(-8), 0.34, 0.35, (1.0, 0.45, 0.2))),
    ])
    # Vitória / derrota: frases curtas, sem exagero.
    sounds["vitoria"] = sequence([
        (0.00, tone(note_freq(3), 0.5, 0.42, (1.0, 0.35))),   # C5
        (0.16, tone(note_freq(7), 0.5, 0.42, (1.0, 0.35))),   # E5
        (0.32, tone(note_freq(10), 0.5, 0.42, (1.0, 0.35))),  # G5
        (0.48, tone(note_freq(15), 0.85, 0.46, (1.0, 0.4, 0.15))),  # C6
    ])
    sounds["derrota"] = sequence([
        (0.00, tone(note_freq(0), 0.5, 0.4, (1.0, 0.35))),    # A4
        (0.24, tone(note_freq(-4), 0.5, 0.4, (1.0, 0.35))),   # F4
        (0.48, tone(note_freq(-7), 0.9, 0.42, (1.0, 0.3))),   # D4
    ])
    sounds["musica_loop"] = build_music_loop()
    return sounds


def build_music_loop():
    """Loop de 16 s: Am–F–C–G, pad suave + arpejo de sininhos.

    Envelopes zeram nas fronteiras de cada acorde e as frequências são
    quantizadas para múltiplos de 1/16 Hz, então o loop fecha sem clique.
    """
    seconds = 16.0
    n = int(seconds * SR)
    out = [0.0] * n
    # Acordes (semitons a partir de A2=110 Hz): Am, F, C, G.
    chords = [
        [0, 3, 7, 12],      # Am: A C E A
        [-4, 0, 3, 8],      # F:  F A C F
        [-9, -5, -2, 3],    # C:  C E G C (oitava abaixo p/ pad)
        [-2, 2, 5, 10],     # G:  G B D G
    ]
    base = 110.0
    for bar, chord in enumerate(chords):
        start = int(bar * 4.0 * SR)
        bar_n = int(4.0 * SR)
        # Pad: senoides com envelope em sino dentro do compasso.
        for semis in chord:
            freq = base * (2.0 ** (semis / 12.0))
            freq = round(freq * 16) / 16.0
            for i in range(bar_n):
                env = math.sin(math.pi * i / bar_n) ** 1.5
                out[start + i] += 0.055 * env * math.sin(
                    2 * math.pi * freq * i / SR)
        # Arpejo: 8 colcheias subindo/descendo o acorde (+9 semitons).
        pattern = [0, 1, 2, 3, 2, 3, 1, 2]
        for step, idx in enumerate(pattern):
            semis = chord[idx] + 12
            freq = base * (2.0 ** (semis / 12.0))
            bell = tone(freq, 0.9, 0.16, (1.0, 0.35, 0.12), decay_pow=2.6)
            offset = start + int(step * 0.5 * SR)
            for i, value in enumerate(bell):
                if offset + i < n:
                    out[offset + i] += value
    return normalize(out, peak=0.62)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    sounds = build_sounds()
    for name, samples in sounds.items():
        wav_path = write_wav(name, normalize(samples))
        ogg_path = os.path.join(OUT_DIR, name + ".ogg")
        quality = "2" if name == "musica_loop" else "3"
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", wav_path,
             "-c:a", "libvorbis", "-q:a", quality, ogg_path],
            check=True)
        print("%s.ogg  %.2f s  %d bytes" % (
            name, len(samples) / SR, os.path.getsize(ogg_path)))


if __name__ == "__main__":
    main()
