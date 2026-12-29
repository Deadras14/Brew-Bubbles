#!/usr/bin/env python3
"""Generate original, cozy, lightweight WAV sound effects and a gentle daytime music loop
for Sampay & Kape (Phase 5). All sounds are synthesized procedurally from scratch (CC0 / Original)."""

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
OUT_SFX = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx")
OUT_MUSIC = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "music")


def write_wav(path: str, samples: list[float]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.95, min(0.95, s))
            frames += struct.pack("<h", int(clamped * 32767))
        wf.writeframes(bytes(frames))


def sine_note(freq: float, dur: float, amp: float = 0.35, attack: float = 0.01, decay: float = 1.0) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / max(0.001, attack)) * math.exp(-decay * t / max(0.05, dur) * 2.5)
        val = (math.sin(2.0 * math.pi * freq * t) + 0.22 * math.sin(4.0 * math.pi * freq * t)) * env * amp
        out.append(val)
    return out


def concat_chime(notes: list[tuple[float, float]], amp: float = 0.32) -> list[float]:
    out: list[float] = []
    for freq, dur in notes:
        out.extend(sine_note(freq, dur, amp=amp, attack=0.008, decay=1.4))
    return out


def soft_noise_burst(dur: float, amp: float = 0.16, tone_freq: float = 0.0) -> list[float]:
    rng = random.Random(42)
    n = int(SAMPLE_RATE * dur)
    out = []
    prev = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * (i / max(1, n - 1)))
        raw = rng.uniform(-1.0, 1.0)
        prev = prev * 0.72 + raw * 0.28 # Warm low-pass filter
        tone = math.sin(2.0 * math.pi * tone_freq * t) * 0.12 if tone_freq > 0.0 else 0.0
        out.append((prev * amp + tone) * env)
    return out


def generate_music_loop(path: str) -> None:
    # 8-second gentle cozy C-major pentatonic music box loop (C5, D5, E5, G5, A5)
    bpm = 90
    beat = 60.0 / bpm
    melody = [523.25, 659.25, 783.99, 659.25, 587.33, 659.25, 880.00, 783.99,
              523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25, 0.0]
    bass = [261.63, 261.63, 196.00, 196.00, 220.00, 220.00, 174.61, 196.00]
    total_dur = len(melody) * beat * 0.5
    n_total = int(SAMPLE_RATE * total_dur)
    buf = [0.0] * n_total

    for idx, freq in enumerate(melody):
        if freq <= 0.0:
            continue
        start = int(idx * beat * 0.5 * SAMPLE_RATE)
        note = sine_note(freq, beat * 0.85, amp=0.11, attack=0.02, decay=1.8)
        for j, s in enumerate(note):
            if start + j < n_total:
                buf[start + j] += s

    for idx, freq in enumerate(bass):
        start = int(idx * beat * SAMPLE_RATE)
        note = sine_note(freq, beat * 0.95, amp=0.07, attack=0.04, decay=1.2)
        for j, s in enumerate(note):
            if start + j < n_total:
                buf[start + j] += s

    write_wav(path, buf)


def main() -> None:
    sfx_map = {
        "ui_tap.wav": sine_note(680.0, 0.07, amp=0.28, attack=0.004, decay=2.4),
        "ui_panel.wav": concat_chime([(520.0, 0.06), (660.0, 0.08)], amp=0.22),
        "order_new.wav": concat_chime([(587.33, 0.09), (783.99, 0.14)], amp=0.28),
        "laundry_basket.wav": soft_noise_burst(0.16, amp=0.20, tone_freq=220.0),
        "washer_start.wav": concat_chime([(330.0, 0.09), (440.0, 0.11), (554.37, 0.14)], amp=0.25),
        "wash_complete.wav": concat_chime([(523.25, 0.10), (659.25, 0.10), (783.99, 0.18)], amp=0.30),
        "dryer_start.wav": soft_noise_burst(0.24, amp=0.18, tone_freq=290.0),
        "dry_complete.wav": concat_chime([(587.33, 0.10), (739.99, 0.10), (880.00, 0.18)], amp=0.28),
        "fold_complete.wav": concat_chime([(659.25, 0.08), (783.99, 0.12)], amp=0.25),
        "coffee_brew.wav": soft_noise_burst(0.28, amp=0.17, tone_freq=340.0),
        "coffee_ready.wav": concat_chime([(659.25, 0.09), (880.00, 0.16)], amp=0.28),
        "coin_reward.wav": concat_chime([(987.77, 0.07), (1318.51, 0.16)], amp=0.30),
        "combo_bonus.wav": concat_chime([(523.25, 0.08), (659.25, 0.08), (783.99, 0.08), (1046.50, 0.22)], amp=0.32),
        "warning_soft.wav": concat_chime([(440.0, 0.10), (392.0, 0.14)], amp=0.22),
        "day_results.wav": concat_chime([(523.25, 0.11), (659.25, 0.11), (783.99, 0.11), (1046.50, 0.26)], amp=0.30),
    }
    for fname, samples in sfx_map.items():
        write_wav(os.path.join(OUT_SFX, fname), samples)

    generate_music_loop(os.path.join(OUT_MUSIC, "shop_daytime_loop.wav"))
    print(f"Generated {len(sfx_map)} SFX + 1 daytime music loop.")


if __name__ == "__main__":
    main()
