"""Compone la música del juego (estilo medieval) y la guarda en assets/musica.
Uso: python tools/musica.py   — siempre produce los mismos archivos."""
import array
import math
import os
import random
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "musica")


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


class Track:
    def __init__(self, bpm, beats, loop=True):
        self.beat = 60.0 / bpm
        self.n = int(beats * self.beat * RATE)
        self.loop = loop
        self.buf = [0.0] * self.n
        self.rng = random.Random(bpm * 1000 + beats)

    def mix(self, start_beat, samples, gain):
        i0 = int(start_beat * self.beat * RATE)
        for i, v in enumerate(samples):
            j = i0 + i
            if j >= self.n:
                if not self.loop:
                    return
                j %= self.n  # la cola de la nota suena al empezar la vuelta
            self.buf[j] += v * gain

    def lute(self, at, midi, gain=0.32, seconds=1.4):
        """Cuerda pulsada (Karplus-Strong)."""
        period = int(RATE / freq(midi))
        string = [self.rng.uniform(-1, 1) for _ in range(period)]
        for i in range(1, period):
            string[i] = (string[i] + string[i - 1]) * 0.5
        out = []
        for i in range(int(seconds * RATE)):
            k = i % period
            v = string[k]
            string[k] = (v + string[(k + 1) % period]) * 0.498
            out.append(v)
        fade = 800
        for i in range(fade):
            out[-1 - i] *= i / fade
        self.mix(at, out, gain)

    def flute(self, at, midi, beats, gain=0.17):
        seconds = beats * self.beat
        count = int(seconds * RATE)
        out = []
        phase = 0.0
        for i in range(count):
            t = i / RATE
            vibrato = 1 + 0.006 * math.sin(math.tau * 5.0 * t) * min(1, t * 2)
            phase += math.tau * freq(midi) * vibrato / RATE
            env = min(1, t / 0.07) * min(1, (seconds - t) / 0.12)
            v = math.sin(phase) + 0.22 * math.sin(2 * phase) + 0.08 * math.sin(3 * phase)
            out.append((v + self.rng.uniform(-0.05, 0.05)) * env)
        self.mix(at, out, gain)

    def drone(self, at, midi, beats, gain=0.07):
        """Bordón de zanfona."""
        seconds = beats * self.beat
        out = []
        f = freq(midi)
        for i in range(int(seconds * RATE)):
            t = i / RATE
            env = min(1, t / 0.4) * min(1, (seconds - t) / 0.4)
            v = 0.0
            for h in (1, 2, 3, 4):
                v += math.sin(math.tau * f * h * t) / h
                v += math.sin(math.tau * f * 1.004 * h * t) / h
            out.append(v * 0.5 * env)
        self.mix(at, out, gain)

    def drum(self, at, gain=0.5, high=False):
        out = []
        phase = 0.0
        length = 0.16 if high else 0.35
        for i in range(int(length * RATE)):
            k = i / (length * RATE)
            phase += math.tau * ((220 if high else 95) * (1 - 0.5 * k)) / RATE
            noise = self.rng.uniform(-1, 1) * (0.5 if high else 0.18)
            out.append((math.sin(phase) + noise) * (1 - k) ** 3)
        self.mix(at, out, gain)

    def save(self, name):
        peak = max(abs(v) for v in self.buf) or 1.0
        data = array.array("h", (int(v / peak * 0.85 * 32767) for v in self.buf))
        os.makedirs(OUT, exist_ok=True)
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data.tobytes())
        print(name, round(self.n / RATE, 1), "s")


# Modo dórico de re: el color "de castillo".
def melody(track, start, notes, instrument):
    at = start
    for midi, beats in notes:
        if midi:
            if instrument == "flauta":
                track.flute(at, midi, beats)
            else:
                track.lute(at, midi, 0.3)
        at += beats


def arpeggio(track, bar, chord, step=0.5, gain=0.2, length=3):
    order = [0, 1, 2, 1, 2, 1]
    for i in range(int(length / step)):
        track.lute(bar + i * step, chord[order[i % len(order)]], gain)


D = (50, 57, 62)
C = (48, 55, 60)
F = (53, 57, 60)
G = (55, 59, 62)
A = (45, 52, 57)


def menu():
    """Tranquila, en 3/4: laúd y flauta."""
    t = Track(84, 48)
    chords = [D, D, C, D, F, C, G, D] * 2
    for i, chord in enumerate(chords):
        arpeggio(t, i * 3, chord, 0.5, 0.2)
        t.drone(i * 3, chord[0] - 12, 3.05, 0.05)
    a = [(74, 2), (72, 1), (69, 2), (67, 1), (67, 1), (69, 1), (72, 1), (74, 3),
         (77, 2), (76, 1), (72, 2), (69, 1), (71, 1), (72, 1), (67, 1), (69, 3)]
    b = [(69, 1), (72, 1), (74, 1), (76, 2), (74, 1), (72, 1), (71, 1), (69, 1), (74, 3),
         (72, 1), (69, 1), (65, 1), (67, 2), (69, 1), (71, 1), (69, 1), (67, 1), (62, 3)]
    melody(t, 0, a, "flauta")
    melody(t, 24, b, "flauta")
    t.save("menu")


def assault():
    """Asalto: bordón, tambor lento y laúd inquieto."""
    t = Track(96, 64)
    chords = [D, D, C, D, D, F, C, D] * 2
    for i, chord in enumerate(chords):
        bar = i * 4
        t.drone(bar, 38, 4.05, 0.07)
        for at, gain in ((0, 0.45), (2.5, 0.25), (3, 0.3)):
            t.drum(bar + at, gain)
        for at, n in ((0, 0), (1, 1), (1.5, 2), (3, 1)):
            t.lute(bar + at, chord[n], 0.22)
    phrase = [(62, 1.5), (65, 0.5), (64, 1), (62, 1), (69, 3), (0, 1),
              (67, 1.5), (65, 0.5), (64, 1), (60, 1), (62, 3), (0, 1)]
    melody(t, 16, phrase, "flauta")
    melody(t, 48, phrase, "laud")
    t.save("asalto")


def boss():
    """Jefe: rápida, tambores de guerra."""
    t = Track(138, 64)
    roots = [38, 38, 36, 38, 41, 36, 33, 38] * 2
    for i, root in enumerate(roots):
        bar = i * 4
        t.drone(bar, root, 4.05, 0.1)
        for at in (0, 1, 1.5, 2, 3):
            t.drum(bar + at, 0.6 if at in (0, 2) else 0.35)
        for at in (0.5, 2.5, 3.5, 3.75):
            t.drum(bar + at, 0.2, True)
        for k in range(8):
            t.lute(bar + k * 0.5, root + 12 + (7 if k % 4 == 2 else 12 if k % 8 == 7 else 0), 0.26, 0.5)
    phrase = [(74, 1), (74, 0.5), (76, 0.5), (77, 1), (76, 1), (74, 2), (69, 2),
              (72, 1), (72, 0.5), (74, 0.5), (76, 1), (72, 1), (74, 4)]
    melody(t, 16, phrase, "flauta")
    melody(t, 48, phrase, "flauta")
    t.save("jefe")


def victory():
    t = Track(108, 10, loop=False)
    for at, chord in ((0, D), (1, F), (2, G), (3, D)):
        for n in chord:
            t.lute(at, n, 0.25, 2.5)
        t.drum(at, 0.4)
    melody(t, 0, [(69, 1), (72, 1), (74, 1), (78, 4)], "flauta")
    t.save("victoria")


def defeat():
    t = Track(66, 9, loop=False)
    t.drone(0, 38, 8, 0.1)
    for at in (0, 2, 4):
        t.drum(at, 0.5)
    melody(t, 0, [(69, 1.5), (67, 0.5), (65, 2), (64, 2), (62, 3)], "flauta")
    t.save("derrota")


if __name__ == "__main__":
    menu()
    assault()
    boss()
    victory()
    defeat()
