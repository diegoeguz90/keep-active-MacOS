import math
import os
import struct
import wave

SAMPLE_RATE = 44100


def write_wav(path: str, samples: list[float]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def chime_note(freq: float, duration: float, volume: float = 0.18) -> list[float]:
    total = int(SAMPLE_RATE * duration)
    attack = max(1, int(SAMPLE_RATE * 0.008))
    out: list[float] = []
    for i in range(total):
        t = i / SAMPLE_RATE
        env = (i / attack) if i < attack else math.exp(-7.5 * (t - 0.008))
        tone = (
            0.78 * math.sin(2.0 * math.pi * freq * t)
            + 0.22 * math.sin(2.0 * math.pi * (freq * 2.0) * t)
        )
        out.append(volume * env * tone)
    return out


def mix_notes(notes: list[tuple[float, float, float]], total_duration: float) -> list[float]:
    buf = [0.0] * int(SAMPLE_RATE * total_duration)
    for start, freq, dur in notes:
        offset = int(SAMPLE_RATE * start)
        samples = chime_note(freq, dur)
        for i, s in enumerate(samples):
            if offset + i < len(buf):
                buf[offset + i] += s
    return buf


def main() -> None:
    out_dir = os.path.join(os.getcwd(), "Sources", "KeepActive", "Resources", "Sounds")

    # Subtle ascending chime (C5 -> G5)
    activate = mix_notes([(0.0, 523.25, 0.16), (0.065, 783.99, 0.22)], 0.30)
    write_wav(os.path.join(out_dir, "activate.wav"), activate)

    # Subtle descending chime (G5 -> C5)
    deactivate = mix_notes([(0.0, 783.99, 0.14), (0.06, 523.25, 0.20)], 0.28)
    write_wav(os.path.join(out_dir, "deactivate.wav"), deactivate)

    # Gentle warning/error tone (E4 -> C4)
    error = mix_notes([(0.0, 329.63, 0.12), (0.08, 261.63, 0.18)], 0.28)
    write_wav(os.path.join(out_dir, "error.wav"), error)
    print("Generated sound effects in", out_dir)


if __name__ == "__main__":
    main()
