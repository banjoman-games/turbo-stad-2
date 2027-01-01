#!/usr/bin/env python3
"""Maakt alle geluiden en radiozenders van Turbo Stad 2 met rekenwerk (numpy) en sox.

Gebruik, vanuit de map van het project:  python3 gereedschap/maak_geluiden.py
Alles komt in assets/geluid/. Pas gerust getallen aan en luister wat er gebeurt!
Bach (Prelude in C, BWV 846) is rechtenvrij; de rest is zelf bedacht.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

UIT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "geluid")
SR = 32000
rng = np.random.default_rng(2)


def tijd(sec):
    return np.arange(int(sec * SR)) / SR


def bewaar(naam, x, hard=0.8, kwaliteit=3):
    x = x / max(1e-9, np.abs(x).max()) * hard
    with tempfile.TemporaryDirectory() as map_:
        pad = os.path.join(map_, "x.wav")
        with wave.open(pad, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["sox", pad, "-C", str(kwaliteit), os.path.join(UIT, naam + ".ogg")], check=True)
    print(f"{naam:14s} {len(x) / SR:5.1f} s")


def ruis(sec, laag, hoog, rondlopend=True):
    """Ruis tussen twee toonhoogtes. Via een FFT gemaakt, dus begin en eind sluiten op elkaar aan."""
    n = int(sec * SR)
    f = np.fft.rfftfreq(n, 1 / SR)
    sterk = np.exp(-((np.log(np.maximum(f, 1)) - np.log(np.sqrt(laag * hoog))) / (np.log(hoog / laag) * 0.5)) ** 2)
    x = np.fft.irfft(sterk * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / np.abs(x).max()


def uitsterven(sec, snel):
    return np.exp(-tijd(sec) * snel)


# ---------------------------------------------------------------- effecten

def effecten():
    # Motor: hele aantallen trillingen in 1 seconde, dus een naadloze lus. Godot verandert de toonhoogte.
    t = tijd(1.0)
    motor = sum(np.sin(2 * np.pi * 50 * k * t + k * k) * a for k, a in
                [(1, .5), (2, 1.0), (3, .45), (4, .7), (5, .2), (6, .4), (8, .25), (10, .15), (12, .1)])
    motor *= 1 + 0.25 * np.sin(2 * np.pi * 25 * t)
    bewaar("motor", np.tanh(motor * 0.8) + 0.05 * ruis(1.0, 200, 2500), 0.7)

    t = tijd(1.2)
    gier = ruis(1.2, 750, 1500) + 0.5 * np.sin(2 * np.pi * 900 * t + 3 * np.sin(2 * np.pi * 5 * t))
    bewaar("gier", gier, 0.6)

    klap = ruis(0.6, 150, 4000) * uitsterven(0.6, 14) + 1.2 * np.sin(2 * np.pi * 70 * tijd(0.6) * uitsterven(0.6, 2)) * uitsterven(0.6, 10)
    klap += 0.4 * sum(np.sin(2 * np.pi * f * tijd(0.6)) for f in (523, 811, 1270)) * uitsterven(0.6, 18)
    bewaar("klap", np.tanh(klap * 1.5), 0.9)
    bewaar("landing", ruis(0.4, 60, 500) * uitsterven(0.4, 12) + np.sin(2 * np.pi * 55 * tijd(0.4)) * uitsterven(0.4, 11), 0.8)

    t = tijd(1.4)                                  # tatu-tata
    toon = np.where(t < 0.7, 435.0, 580.0)
    fase = 2 * np.pi * np.cumsum(toon) / SR
    fase *= np.round(fase[-1] / (2 * np.pi)) * 2 * np.pi / fase[-1]
    bewaar("sirene", np.tanh(1.5 * np.sin(fase) + 0.5 * np.sin(2 * fase) + 0.3 * np.sin(3 * fase)), 0.6)

    t = tijd(0.55)
    toet = sum(np.sign(np.sin(2 * np.pi * f * t)) * 0.3 + np.sin(2 * np.pi * f * t) for f in (392, 494))
    bewaar("toeter", toet * np.minimum(1, np.minimum(t, 0.55 - t) * 60), 0.6)

    deur = np.concatenate([ruis(0.09, 900, 5000) * uitsterven(0.09, 50) * 0.5, np.zeros(int(0.05 * SR)),
                           ruis(0.25, 70, 900) * uitsterven(0.25, 25)])
    bewaar("deur", deur, 0.8)
    bewaar("stap", ruis(0.12, 150, 1500) * uitsterven(0.12, 45), 0.5)
    plons = ruis(1.0, 300, 3000) * uitsterven(1.0, 5) + 0.6 * np.sin(2 * np.pi * (180 * tijd(1.0) + 250 * tijd(1.0) ** 2)) * uitsterven(1.0, 8)
    bewaar("plons", plons, 0.8)
    t = tijd(0.22)
    bewaar("oef", np.tanh(3 * np.sin(2 * np.pi * (260 * t - 260 * t * t))) * np.sin(np.pi * t / 0.22) + 0.2 * ruis(0.22, 400, 1500), 0.6)
    x = np.zeros(int(0.5 * SR))                      # ka-tsjing
    for start, f in ((0.0, 1568), (0.09, 2093)):
        n = sum(np.sin(2 * np.pi * f * k * tijd(0.4)) / k for k in (1, 2.76)) * uitsterven(0.4, 9)
        a = int(start * SR)
        x[a:a + len(n)] += n[:len(x) - a]
    bewaar("geld", x, 0.5)
    t = tijd(0.4)                            # springschoenen: BOING
    bewaar("boing", np.sin(2 * np.pi * (180 * t + 420 * t * t) + 2.5 * np.sin(2 * np.pi * 22 * t)) * uitsterven(0.4, 7), 0.6)
    bewaar("klik", np.sin(2 * np.pi * 880 * tijd(0.06)) * uitsterven(0.06, 60), 0.4)

    x = np.zeros(int(1.8 * SR))
    for i, f in enumerate((392, 370, 349, 330)):     # wah wah wah waaah
        d = 0.35 if i < 3 else 0.75
        t = tijd(d)
        n = np.tanh(2 * np.sin(2 * np.pi * f / 2 * t + (0.15 if i < 3 else 0.5) * np.sin(2 * np.pi * 6 * t))) * np.minimum(1, (d - t) * 8)
        a = int(i * 0.35 * SR)
        x[a:a + len(n)] += n[:len(x) - a]
    bewaar("gepakt", x, 0.7)

    # Sfeer: lussen die zachtjes meelopen
    regen = ruis(4.0, 900, 7000) + 0.3 * ruis(4.0, 100, 700)
    bewaar("regen", regen, 0.6)
    t = tijd(3.0)
    krekel = np.sin(2 * np.pi * 4200 * t) * np.clip(np.sin(2 * np.pi * 30 * t), 0, 1) * (np.sin(2 * np.pi * 1.0 * t) > 0.1)
    bewaar("krekels", krekel, 0.35)
    vogels = np.zeros(int(9 * SR))
    for _ in range(16):
        d = rng.uniform(0.06, 0.16); t = tijd(d); f = rng.uniform(2300, 4200); buig = rng.uniform(-9000, 9000)
        fluit = np.sin(2 * np.pi * (f * t + buig * t * t)) * np.sin(np.pi * t / d) * rng.uniform(0.3, 1)
        a = rng.integers(0, len(vogels) - 5 * int(0.2 * SR))
        for k in range(rng.integers(1, 5)):
            b = a + int(k * (d + 0.04) * SR)
            vogels[b:b + len(fluit)] += fluit
    bewaar("vogels", vogels, 0.4)


def trein():
    # Rommelen met kedeng-kedeng: twee tikken vlak na elkaar, elke halve lus.
    n = int(1.6 * SR)
    x = 0.35 * ruis(1.6, 40, 350) + 0.12 * ruis(1.6, 500, 2500)
    for start in (0.0, 0.16, 0.8, 0.96):
        tik = (ruis(0.14, 90, 1400) + 0.8 * np.sin(2 * np.pi * 95 * tijd(0.14))) * uitsterven(0.14, 28)
        a = int(start * SR)
        x[a:a + len(tik)] += tik
    bewaar("trein", np.tanh(x[:n]), 0.6)
    x = np.zeros(int(1.5 * SR))
    for start, f in ((0.0, 659), (0.45, 523)):       # ding-dong
        g = sum(np.sin(2 * np.pi * f * k * tijd(1.0)) * h for k, h in ((1, 1.0), (2, 0.3), (3, 0.12))) * uitsterven(1.0, 3.5)
        a = int(start * SR)
        x[a:a + len(g)] += g
    bewaar("dingdong", x, 0.5)


def heli():
    """Vier wieken: tak-tak-tak-tak, precies rond in een halve seconde (6 klappen)."""
    n = int(0.5 * SR)
    x = 0.12 * ruis(0.5, 300, 2500)
    klap = (ruis(0.075, 60, 700) + 1.2 * np.sin(2 * np.pi * 75 * tijd(0.075))) * uitsterven(0.075, 38)
    for i in range(6):
        a = i * n // 6
        x[a:a + len(klap)] += klap[:n - a]
    bewaar("heli", np.tanh(x * 1.2), 0.6)


def straal():
    """Straalmotoren: geraas met een hoge fluittoon, precies rond in twee seconden."""
    x = 0.5 * ruis(2.0, 60, 900) + 0.18 * ruis(2.0, 900, 4000)
    x = x + 0.05 * np.sin(2 * np.pi * 1450 * tijd(2.0)) + 0.03 * np.sin(2 * np.pi * 2180 * tijd(2.0))
    n = int(0.25 * SR)                             # het eind loopt over in het begin: dan hoor je de naad niet
    f = np.linspace(0, 1, n)
    x[:n] = x[:n] * np.sqrt(f) + x[-n:] * np.sqrt(1 - f)
    bewaar("straal", np.tanh(x[:-n] * 1.1), 0.55)


def roep(toon, helder, sec, ruw=0.0):
    """Een dierenstem: `toon` = toonhoogte (Hz) die verloopt, `helder` = welke tonen de bek het hardst doorlaat (Hz)."""
    t = tijd(sec)
    f = np.interp(t / sec, np.linspace(0, 1, len(toon)), toon)
    bek = np.interp(t / sec, np.linspace(0, 1, len(helder)), helder)
    fase = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(k * fase) * np.exp(-((k * f - bek) / (0.45 * bek)) ** 2) + 0.12 * np.sin(k * fase) / k for k in range(1, 24))
    x = x + ruw * ruis(sec, helder[0] * 0.6, helder[0] * 2.2) * np.abs(x).max()
    return x * np.minimum(1, np.minimum(t / 0.02, (sec - t) / (0.25 * sec)))


def achter_elkaar(*delen):
    return np.concatenate([np.concatenate([d, np.zeros(int(0.07 * SR))]) for d in delen])


def dieren():
    blaf = roep([280, 430, 240], [700, 1100, 600], 0.15, 0.5)
    bewaar("woef", np.tanh(achter_elkaar(blaf, blaf) * 1.5), 0.6)
    bewaar("miauw", roep([520, 720, 760, 600, 460], [1100, 1900, 1700, 1200, 800], 0.7), 0.45)
    bewaar("boe", roep([105, 135, 140, 135, 105], [230, 330, 480, 460, 300], 1.4, 0.08), 0.6)
    t = tijd(0.8)
    bewaar("beh", roep([330, 350, 340, 310], [900, 1300, 1300, 1000], 0.8, 0.1) * (1 + 0.6 * np.sin(2 * np.pi * 11 * t)), 0.5)
    kwak = roep([300, 270, 220], [1300, 1500, 1100], 0.16, 0.25)
    bewaar("kwak", np.tanh(achter_elkaar(kwak, kwak * 0.8, kwak * 0.6) * 2), 0.5)
    kreet = roep([900, 1350, 1250, 950], [2300, 3000, 2700, 2100], 0.38, 0.15)
    bewaar("meeuw", achter_elkaar(kreet, kreet * 0.8, kreet[:int(0.25 * SR)] * 0.6), 0.35)
    t = tijd(0.75)
    bewaar("koer", roep([330, 420, 380, 390, 320], [400, 450, 420, 430, 380], 0.75) * (1 + 0.5 * np.sin(2 * np.pi * 18 * t)), 0.35)
    bewaar("toet", np.tanh(roep([240, 330, 300], [800, 1200, 900], 0.4, 0.15) * 1.5), 0.5)
    t = tijd(1.1)
    bewaar("kameel", roep([95, 130, 120, 80], [350, 600, 500, 300], 1.1, 0.25) * (1 + 0.5 * np.sin(2 * np.pi * 16 * t)), 0.55)
    dierentuin()


def circuit():
    for naam, f, sec in (("piep", 620, 0.28), ("startpiep", 1240, 0.75)):
        t = tijd(sec)
        x = np.sign(np.sin(2 * np.pi * f * t)) * 0.4 + np.sin(2 * np.pi * f * t)
        bewaar(naam, x * np.minimum(1, t * 200) * np.minimum(1, (sec - t) * 40), 0.4)
    sec = 3.2                                      # het publiek: ruis met de klank van "aaah", en wat fluitjes
    t = tijd(sec)
    x = ruis(sec, 500, 1500, False)[:len(t)] + 0.6 * ruis(sec, 900, 2600, False)[:len(t)]
    x *= np.minimum(1, t * 4) * np.minimum(1, (sec - t) / 1.6) * (1 + 0.25 * np.sin(2 * np.pi * 6 * t))
    for s in (0.5, 1.3, 1.9):
        k = (t - s) / 0.3
        x += np.where((k > 0) & (k < 1), np.sin(2 * np.pi * (1900 + 500 * np.sin(np.pi * np.clip(k, 0, 1))) * t), 0) * 0.35 * np.max(np.abs(x))
    bewaar("juich", x, 0.5)


def zwembad():
    delen = []
    for sec in (0.12, 0.55):                       # fuut-FUUUT: een toon met een erwtje erin
        t = tijd(sec)
        x = np.sin(2 * np.pi * 2350 * t + 5 * np.sin(2 * np.pi * 34 * t)) * (0.75 + 0.25 * np.sin(2 * np.pi * 34 * t))
        x = x + 0.12 * ruis(sec, 2000, 5000, False)[:len(t)]
        delen += [x * np.minimum(1, t * 120) * np.minimum(1, (sec - t) * 40), np.zeros(int(0.05 * SR))]
    bewaar("fluit", np.concatenate(delen), 0.5)
    t = tijd(6.0)                                  # stromend water
    x = ruis(6.0, 300, 2500)[:len(t)] * (1 + 0.3 * np.sin(2 * np.pi * t / 2)) + 0.5 * ruis(6.0, 1500, 6000)[:len(t)] * (1 + 0.4 * np.sin(2 * np.pi * t / 1.5))
    bewaar("water", x, 0.5)


def spookhuis():
    t = tijd(1.9)                                  # oeoeoeOEOEoe, met een beetje galm
    x = roep([210, 330, 390, 340, 230], [320, 460, 620, 480, 330], 1.9, 0.12) * (1 + 0.35 * np.sin(2 * np.pi * 5 * t))
    for na, hard in ((0.13, 0.5), (0.27, 0.3)):
        k = int(na * SR)
        x[k:] += x[:-k].copy() * hard
    bewaar("spook", x, 0.65)
    b = roep([170, 235, 225, 170], [350, 520, 480, 360], 0.5, 0.08)       # een mens roept BOE
    b[:int(0.03 * SR)] += ruis(0.03, 80, 400) * np.abs(b).max()
    bewaar("boeh", np.tanh(np.concatenate([b, np.zeros(int(0.3 * SR))]) * 2.5), 0.8)
    l = Lied(92, 32)                               # een griezelorgel in d klein
    for m, (bas, noten) in enumerate([(38, (62, 65, 69)), (37, (61, 64, 69)), (36, (60, 65, 69)), (35, (59, 62, 68)), (34, (58, 62, 65)), (33, (57, 61, 64)), (38, (57, 62, 65)), (33, (57, 61, 67))]):
        l.noot(m * 4, bas, 3.8, "accordeon", 0.3)
        for n in noten:
            l.noot(m * 4, n, 3.7, "vlak", 0.2)
        for k, n in enumerate((noten[0], noten[1], noten[2], noten[1] + 12)):
            l.noot(m * 4 + k, n + 12, 0.8, "accordeon", 0.09)
    bewaar("orgel", np.tanh(l.x * 0.8), 0.6, 1)


def achtbaan():
    n = int(1.0 * SR)                              # de ketting: acht tikken per seconde, rondlopend
    x = 0.1 * ruis(1.0, 80, 500)[:n]
    for k in range(8):
        tik = (ruis(0.07, 900, 5000) + 0.8 * np.sin(2 * np.pi * (320 if k % 2 else 380) * tijd(0.07))) * uitsterven(0.07, 60)
        x[k * n // 8:k * n // 8 + len(tik)] += tik
    bewaar("ratel", x, 0.6)
    t = tijd(3.0)                                  # wielen op de rails en wind
    x = ruis(3.0, 70, 500) * (1 + 0.4 * np.sin(2 * np.pi * 9 * t)) + 0.5 * ruis(3.0, 700, 4000) * (1 + 0.3 * np.sin(2 * np.pi * t * 2 / 3))
    bewaar("baan", x, 0.7)
    sec = 2.2                                      # een treintje vol mensen dat gilt
    t = tijd(sec)
    x = np.zeros(len(t))
    for k, (f, begin) in enumerate([(620, 0.0), (760, 0.08), (930, 0.04), (1120, 0.2), (510, 0.15), (850, 0.3)]):
        hoog = f * (1 + 0.18 * np.sin(np.pi * np.clip((t - begin) / (sec - begin), 0, 1))) * (1 + 0.018 * np.sin(2 * np.pi * (5.5 + k * 0.4) * t + k))
        fase = 2 * np.pi * np.cumsum(hoog) / SR
        stem = sum(np.sin(fase * h) * a for h, a in ((1, 1.0), (2, 0.65), (3, 0.4), (4, 0.18)))
        x += stem * np.clip((t - begin) * 9, 0, 1) * np.clip((sec - 0.1 * k - t) * 2.5, 0, 1)
    bewaar("gil", x + 0.5 * ruis(sec, 900, 4000)[:len(t)] * np.clip(t * 6, 0, 1) * np.clip((sec - t) * 2, 0, 1), 0.7)


def dierentuin():
    bewaar("tetter", np.tanh(roep([420, 640, 720, 690, 520], [900, 1700, 2000, 1800, 1200], 0.9, 0.2) * 2.2), 0.5)
    t = tijd(1.3)
    bewaar("brul", np.tanh(roep([85, 120, 110, 75], [280, 620, 480, 260], 1.3, 0.45) * (1 + 0.6 * np.sin(2 * np.pi * 27 * t)) * 2), 0.6)
    oe = roep([310, 420, 380], [500, 700, 600], 0.17, 0.1)
    aa = roep([620, 820, 700], [1100, 1500, 1300], 0.15, 0.15)
    bewaar("oehoe", achter_elkaar(oe, oe * 1.1, aa, aa * 0.9), 0.45)


# ---------------------------------------------------------------- muziek

class Lied:
    """Een stuk muziek dat naadloos rondloopt: noten die over het eind lopen, beginnen vooraan weer."""
    def __init__(self, bpm, tellen):
        self.tel = 60 / bpm
        self.x = np.zeros(int(tellen * self.tel * SR))

    def plaats(self, tel, geluid, hard=1.0):
        a = int(tel * self.tel * SR)
        i = (np.arange(len(geluid)) + a) % len(self.x)
        np.add.at(self.x, i, geluid * hard)

    def noot(self, tel, midi, duur, soort, hard=1.0):
        self.plaats(tel, stem(440 * 2 ** ((midi - 69) / 12), duur * self.tel, soort), hard)


def stem(f, d, soort):
    t = tijd(d + 0.15)
    los = np.clip((d + 0.15 - t) / 0.15, 0, 1)
    s = lambda k: np.sin(2 * np.pi * f * k * t)
    if soort == "bas":
        return np.tanh(1.6 * s(1) + 0.5 * s(2)) * np.minimum(1, t * 200) * los * np.exp(-t * 1.5)
    if soort == "piano":
        return sum(s(k) * np.exp(-t * (1.6 + k)) / k ** 1.3 for k in range(1, 7)) * np.minimum(1, t * 300) * los
    if soort == "zaag":
        return sum(s(k) / k * np.exp(-t * k * 0.9) for k in range(1, 11)) * np.minimum(1, t * 200) * los * np.exp(-t * 4)
    if soort == "vlak":                       # zacht akkoord op de achtergrond
        return (s(1) + 0.6 * np.sin(2 * np.pi * f * 1.004 * t) + 0.3 * s(2)) * np.minimum(1, t * 5) * los
    if soort == "fluit":
        tr = np.sin(2 * np.pi * f * t + 0.25 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t * 3))
        return (tr + 0.25 * s(2) + 0.1 * s(3)) * np.minimum(1, t * 40) * los
    if soort == "accordeon":
        return sum((s(k) + np.sin(2 * np.pi * f * k * 1.006 * t)) / k ** 0.9 for k in (1, 2, 3, 4, 6)) * np.minimum(1, t * 50) * los
    if soort == "koper":                      # trompet: begint scherp, wordt daarna wat ronder
        tr = 0.012 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t * 2)
        toon = sum(np.sin(2 * np.pi * f * k * t + k * tr * 8) * np.exp(-k * 0.28 - t * k * 0.12) for k in range(1, 10))
        return np.tanh(toon) * np.minimum(1, t * 60) * los
    raise ValueError(soort)


KICK = np.sin(2 * np.pi * (48 * tijd(0.28) + 9 * (1 - np.exp(-tijd(0.28) * 30)))) * uitsterven(0.28, 11)
SNARE = ruis(0.2, 700, 6000) * uitsterven(0.2, 20) + 0.6 * np.sin(2 * np.pi * 190 * tijd(0.2)) * uitsterven(0.2, 25)
HAT = ruis(0.06, 6000, 14000) * uitsterven(0.06, 70)


def roldeur():
    """De roldeuren van de kazerne: een zoemende motor en ratelende lamellen."""
    t = tijd(1.4)
    ratel = ruis(1.4, 500, 4500) * np.exp(-((t * 17) % 1) * 7)
    motor = np.tanh(2 * np.sin(2 * np.pi * 74 * t + 0.6 * np.sin(2 * np.pi * 9 * t)))
    x = (0.75 * ratel + 0.22 * motor + 0.4 * ruis(1.4, 60, 260)) * np.minimum(1, t * 14) * np.minimum(1, (1.4 - t) * 12)
    a = int(1.25 * SR)
    x[a:] += (np.sin(2 * np.pi * 85 * tijd(0.15)) * uitsterven(0.15, 25))[:len(x) - a] * 0.8
    bewaar("roldeur", np.tanh(x * 1.4), 0.6)

    # De brandbel: een klepel die twaalf keer per seconde tegen een metalen schaal slaat.
    t = tijd(2.2)
    klank = sum(h * np.sin(2 * np.pi * f * t) for f, h in ((1180, 1.0), (1930, 0.6), (2870, 0.45), (4110, 0.25)))
    slag = np.exp(-((t * 12) % 1) * 2.2)
    bewaar("brandbel", np.tanh(klank * slag * 0.8) * np.minimum(1, (2.2 - t) * 3), 0.55)


def knal():
    """Een ontploffing: een harde klap, een diepe dreun en lang nagerommel."""
    t = tijd(2.4)
    dreun = np.sin(2 * np.pi * (38 * t + 9 * (1 - np.exp(-t * 6)))) * uitsterven(2.4, 3.0)
    x = 1.1 * ruis(2.4, 80, 3500) * uitsterven(2.4, 9) + 1.5 * dreun + 0.9 * ruis(2.4, 35, 260) * uitsterven(2.4, 2.2)
    bewaar("ontploffing", np.tanh(x * 1.8) * np.minimum(1, (2.4 - t) * 4), 0.95)


def peper():
    """Een vlam uit je mond: fwoesj."""
    t = tijd(1.1)
    flakker = 0.75 + 0.25 * np.sin(2 * np.pi * 13 * t + 2 * np.sin(2 * np.pi * 5 * t))
    x = (ruis(1.1, 90, 900) + 0.45 * ruis(1.1, 900, 5000)) * flakker * np.minimum(1, t * 18) * np.minimum(1, (1.1 - t) * 5)
    bewaar("vlam", np.tanh(x * 1.6), 0.7)


def radio_platzak():
    """Vrolijke pop: C - G - Am - F."""
    maten = 24
    l = Lied(112, maten * 4)
    akk = [(48, [60, 64, 67]), (43, [59, 62, 67]), (45, [60, 64, 69]), (41, [60, 65, 69])]
    zinnen = [[(0, 76, 1), (1, 74, .5), (1.5, 72, 1), (2.5, 74, .5), (3, 76, 1)], [(0, 74, 1.5), (1.5, 71, .5), (2, 67, 2)],
              [(0, 72, 1), (1, 71, .5), (1.5, 72, 1), (2.5, 76, .5), (3, 79, 1)], [(0, 77, 1.5), (1.5, 76, .5), (2, 72, 1), (3, 74, 1)]]
    for m in range(maten):
        bas, noten = akk[m % 4]
        for k in range(8):
            l.noot(m * 4 + k * 0.5, bas - 12 + (12 if k % 4 == 3 else 0), 0.45, "bas", 0.5)
        for k in (0, 1.5, 3):
            for n in noten:
                l.noot(m * 4 + k, n, 0.9, "piano", 0.22)
        if m >= 4 and m % 8 != 7:
            for (a, n, d) in zinnen[m % 4]:
                l.noot(m * 4 + a, n + (12 if 16 <= m < 20 else 0), d * 0.9, "fluit", 0.24)
        for k in range(4):
            l.plaats(m * 4 + k, KICK if k % 2 == 0 else SNARE, 0.8 if k % 2 == 0 else 0.35)
            l.plaats(m * 4 + k + 0.5, HAT, 0.25)
    bewaar("zender_1", np.tanh(l.x * 0.7), 0.75, 2)


def turbo_fm():
    """Techno om hard bij te rijden: Am - F - C - G."""
    maten = 32
    l = Lied(138, maten * 4)
    akk = [(45, [69, 72, 76]), (41, [69, 72, 77]), (48, [67, 72, 76]), (43, [67, 71, 74])]
    for m in range(maten):
        bas, n = akk[(m // 2) % 4]
        for k in range(4):
            if not 24 <= m < 28:
                l.plaats(m * 4 + k, KICK, 1.0)
            l.plaats(m * 4 + k + 0.5, HAT, 0.4)
            for z in (0.25, 0.5, 0.75):
                l.noot(m * 4 + k + z, bas - 12, 0.2, "bas", 0.55)
            if m >= 8 and k % 2 == 1:
                l.plaats(m * 4 + k, SNARE, 0.3)
        patroon = [0, 1, 2, 1, 0, 2, 1, 2, 0, 1, 2, 1, 2, 1, 0, 2]
        if m >= 4:
            for k, p in enumerate(patroon):
                l.noot(m * 4 + k * 0.25, n[p] + (12 if m >= 16 and k % 4 == 2 else 0), 0.22, "zaag", 0.3)
        for x in n:
            l.noot(m * 4, x - 12, 3.9, "vlak", 0.09)
    bewaar("zender_2", np.tanh(l.x * 0.7), 0.75, 2)


def kneus_klassiek():
    """J.S. Bach, Prelude in C (het begin)."""
    maten = [(60, 64, 67, 72, 76), (60, 62, 69, 74, 77), (59, 62, 67, 74, 77), (60, 64, 67, 72, 76), (60, 64, 69, 76, 81),
             (60, 62, 66, 69, 74), (59, 62, 67, 74, 79), (59, 60, 64, 67, 72), (57, 60, 64, 67, 72), (50, 57, 62, 66, 72),
             (55, 59, 62, 67, 71), (55, 58, 64, 67, 73), (53, 57, 62, 69, 74), (53, 56, 62, 65, 71), (52, 55, 60, 67, 72),
             (52, 53, 57, 60, 65), (50, 53, 57, 60, 65), (43, 50, 55, 59, 65), (48, 52, 55, 60, 64)]
    l = Lied(72, len(maten) * 4)
    for m, n in enumerate(maten):
        for helft in (0, 2):
            for k, p in enumerate((0, 1, 2, 3, 4, 2, 3, 4)):
                l.noot(m * 4 + helft + k * 0.25, n[p], (2 - k * 0.25) if k < 2 else 0.4, "piano", 0.5)
    bewaar("zender_3", l.x, 0.7, 2)


def boer_bas():
    """Hoempapa met een accordeon, in G."""
    maten = 32
    l = Lied(126, maten * 2)
    akk = {"G": (43, 50, [59, 62, 67]), "C": (48, 43, [60, 64, 67]), "D": (50, 45, [60, 62, 66])}
    schema = "GGDDDDGGGGCCDDGG" * 2
    a = [[(0, 71, .5), (.5, 74, .5), (1, 79, 1)], [(0, 78, .5), (.5, 79, .5), (1, 74, 1)],
         [(0, 72, .5), (.5, 74, .5), (1, 78, 1)], [(0, 81, .5), (.5, 78, .5), (1, 74, 1)]]
    b = [[(0, 83, .25), (.25, 81, .25), (.5, 79, .5), (1, 74, 1)], [(0, 76, .5), (.5, 79, .5), (1, 76, 1)],
         [(0, 78, .5), (.5, 81, .5), (1, 78, .5), (1.5, 74, .5)], [(0, 79, 1), (1, 79, .5)]]
    for m in range(maten):
        c = schema[m]
        bas1, bas2, n = akk[c]
        l.noot(m * 2, bas1 - 12 if m % 2 == 0 else bas2 - 12, 0.5, "bas", 0.8)
        l.noot(m * 2 + 1, bas2 - 12 if m % 2 == 0 else bas1 - 12, 0.5, "bas", 0.6)
        for k in (0.5, 1.5):
            for x in n:
                l.noot(m * 2 + k, x, 0.22, "accordeon", 0.08)
            l.plaats(m * 2 + k, SNARE, 0.15)
        l.plaats(m * 2, KICK, 0.5)
        if c == "C":
            zin = b[1]
        elif c == "D":
            zin = (a[2], a[3])[m % 2] if m < 16 else b[2]
        else:
            zin = (a[0], a[1])[m % 2] if m % 16 < 10 else b[(0, 3)[m % 2]]
        for (t, x, d) in zin:
            l.noot(m * 2 + t, x, d * 0.85, "accordeon", 0.13)
    bewaar("zender_4", np.tanh(l.x), 0.7, 2)


# ---------------------------------------------------------------- de eindmissie

def vulkaan():
    """De Vulkaankraak: gerommel, een brekende steen, de kluis, een fanfare en het lied bij de aftiteling."""
    # Rommel: elke golfbeweging past een heel aantal keer in 6 seconden, dus een naadloze lus.
    t = tijd(6.0)
    golf = 1 + 0.35 * np.sin(2 * np.pi * t * 2 / 6) + 0.25 * np.sin(2 * np.pi * t * 5 / 6 + 1) + 0.15 * np.sin(2 * np.pi * t * 11 / 6 + 2)
    rommel = ruis(6.0, 28, 130) * golf + 0.35 * ruis(6.0, 110, 500) * golf ** 2
    bewaar("rommel", np.tanh(rommel * 1.6), 0.7)

    # Krak: twee barsten, een dreun en wat steentjes die nog naar beneden rollen.
    x = np.zeros(int(1.1 * SR))
    def erbij(start, geluid, hard):
        a = int(start * SR)
        n = min(len(geluid), len(x) - a)
        x[a:a + n] += geluid[:n] * hard
    erbij(0.0, ruis(0.12, 700, 6000) * uitsterven(0.12, 45), 0.8)
    erbij(0.07, ruis(0.5, 180, 3500) * uitsterven(0.5, 13), 1.2)
    erbij(0.07, np.sin(2 * np.pi * (52 * tijd(0.6) + 5 * (1 - np.exp(-tijd(0.6) * 25)))) * uitsterven(0.6, 8), 1.0)
    for start in (0.3, 0.38, 0.47, 0.53, 0.64, 0.72, 0.85):
        erbij(start, ruis(0.09, 350 + 900 * start, 3500) * uitsterven(0.09, 50), 0.5 * (1.1 - start))
    bewaar("krak", np.tanh(x * 1.5) * np.minimum(1, (1.1 - tijd(1.1)) * 20), 0.85)

    # Kluis: vier klikjes van het slot, de grendel, en een zware deur die piept.
    x = np.zeros(int(1.6 * SR))
    for start in (0.0, 0.13, 0.24, 0.42):
        erbij(start, (ruis(0.05, 1800, 7000) + 0.6 * np.sin(2 * np.pi * 2100 * tijd(0.05))) * uitsterven(0.05, 90), 0.45)
    erbij(0.6, (ruis(0.3, 90, 1500) + sum(np.sin(2 * np.pi * f * tijd(0.3)) for f in (82, 317, 546)) * 0.5) * uitsterven(0.3, 16), 0.9)
    t = tijd(0.75)
    piep = np.sin(2 * np.pi * (150 * t + 45 * t * t) + 2.5 * np.sin(2 * np.pi * 23 * t))
    erbij(0.8, (0.3 * np.tanh(2 * piep) + 0.6 * ruis(0.75, 70, 400)) * np.sin(np.pi * t / 0.75), 0.6)
    bewaar("kluis", np.tanh(x * 1.3), 0.75)

    # Fanfare: ta-ta-ta-taa, omhoog in Bes. De laatste tellen zijn stil: daar klinkt het slot uit.
    l = Lied(138, 10)
    for tel, akkoord, duur in ((0, (58, 65, 70), .3), (.5, (58, 65, 70), .3), (1, (62, 65, 74), .7), (2, (63, 67, 75), .4),
                               (2.5, (65, 69, 72), .4), (3, (67, 70, 79), .8), (4, (65, 69, 77), .4), (4.5, (69, 72, 81), .4), (5, (65, 70, 74, 82), 2.8)):
        for n in akkoord:
            l.noot(tel, n, duur, "koper", 0.3)
        l.noot(tel, akkoord[0] - 24 if tel != 5 else 34, duur, "bas", 0.5)
    for tel in (0, 1, 3, 5):
        l.plaats(tel, KICK, 0.9)
    for tel in (2, 2.5, 4, 4.25, 4.5, 4.75, 5):
        l.plaats(tel, SNARE, 0.45)
    bekken = ruis(1.6, 4000, 12000) * uitsterven(1.6, 3)
    l.plaats(5, bekken, 0.35)
    bewaar("fanfare", np.tanh(l.x * 0.9), 0.8)

    aftiteling()


def aftiteling():
    """Het lied bij de aftiteling, in D: 20 maten, met een zin die telkens terugkomt."""
    maten = 20
    l = Lied(120, maten * 4)
    akk = {"D": (38, [62, 66, 69]), "G": (43, [62, 67, 71]), "A": (45, [61, 64, 69]), "b": (47, [62, 66, 71]), "e": (40, [64, 67, 71])}
    schema = "DGDA" "DGAD" "bGeA" "DGDA" "beAD"
    a = [[(0, 69, .5), (.5, 74, .5), (1, 78, .5), (2, 76, .5), (2.5, 74, 1)], [(0, 71, .5), (.5, 74, .5), (1, 79, 1), (2.5, 78, .5), (3, 76, .5)],
         [(0, 78, 1), (1.5, 74, .5), (2, 69, 1), (3.5, 71, .5)], [(0, 73, .5), (.5, 76, .5), (1, 81, 1.5), (3, 79, .5), (3.5, 76, .5)]]
    eind = [[(0, 73, .5), (.5, 76, .5), (1, 79, .5), (1.5, 78, .5), (2, 76, 1), (3, 73, .5)], [(0, 74, 1), (1.5, 81, .5), (2, 74, 1.5)]]
    b = [[(0, 78, 1.5), (1.5, 76, .5), (2, 74, 1.5)], [(0, 79, 1.5), (1.5, 78, .5), (2, 74, 1.5)],
         [(0, 76, .75), (1, 79, .75), (2, 83, 1.5)], [(0, 81, 1), (1, 79, .5), (1.5, 76, .5), (2, 73, 1.5)]]
    zinnen = a + a[:2] + eind + b + a + [b[0], b[2]] + eind
    for m in range(maten):
        bas, noten = akk[schema[m]]
        for k in range(4):                     # hoempa-bas, met een loopje op het eind van de maat
            l.noot(m * 4 + k, bas + (0, 7, 12, 7)[k], 0.7, "bas", 0.5)
            for n in noten:
                l.noot(m * 4 + k + 0.5, n, 0.35, "piano", 0.22)
            l.plaats(m * 4 + k, KICK if k % 2 == 0 else SNARE, 0.7 if k % 2 == 0 else 0.3)
            l.plaats(m * 4 + k + 0.5, HAT, 0.25)
        zacht = 8 <= m < 12
        for tel, n, d in zinnen[m]:
            l.noot(m * 4 + tel, n, d * 0.9, "fluit" if zacht else "koper", 0.28 if zacht else 0.3)
            if m >= 12:                        # de fluit doet mee, een octaaf hoger
                l.noot(m * 4 + tel, n + 12, d * 0.8, "fluit", 0.09)
        if zacht:
            for n in noten:
                l.noot(m * 4, n, 3.9, "vlak", 0.08)
        if m % 4 == 3:
            for k in (3.5, 3.75):
                l.plaats(m * 4 + k, SNARE, 0.3)
    bewaar("einde", np.tanh(l.x * 0.7), 0.75, 1)


def kermis():
    """Draaiorgel: een walsje in C, 16 maten, rondlopend. Kleine toontjes ernaast maken het lekker vals."""
    maten = 16
    l = Lied(168, maten * 3)
    akk = {"C": (48, [60, 64, 67]), "F": (41, [60, 65, 69]), "G": (43, [59, 62, 67]), "a": (45, [60, 64, 69])}
    schema = "CCGGGGCC" "CCFFGGCC"
    zin = [[(0, 79, 1), (1, 76, 1), (2, 76, 1)], [(0, 79, 1), (1, 76, 2)], [(0, 77, 1), (1, 74, 1), (2, 74, 1)], [(0, 77, 1), (1, 74, 2)],
           [(0, 71, 1), (1, 74, 1), (2, 77, 1)], [(0, 83, 1), (1, 81, 1), (2, 79, 1)], [(0, 76, 1), (1, 79, 1), (2, 84, 1)], [(0, 84, 2)],
           [(0, 84, 1), (1, 79, 1), (2, 76, 1)], [(0, 84, 1), (1, 88, 2)], [(0, 81, 1), (1, 84, 1), (2, 81, 1)], [(0, 77, 3)],
           [(0, 79, 1), (1, 83, 1), (2, 86, 1)], [(0, 83, 1), (1, 79, 1), (2, 74, 1)], [(0, 76, .5), (.5, 77, .5), (1, 79, 1), (2, 83, 1)], [(0, 84, 2)]]
    for m in range(maten):
        bas, noten = akk[schema[m]]
        l.noot(m * 3, bas, 0.9, "bas", 0.5)
        for k in (1, 2):
            for n in noten:
                l.noot(m * 3 + k, n, 0.5, "fluit", 0.13)
            l.plaats(m * 3 + k, HAT, 0.3)
        l.plaats(m * 3, KICK, 0.4)
        for tel, n, d in zin[m]:
            l.noot(m * 3 + tel, n, d * 0.92, "fluit", 0.3)
            l.noot(m * 3 + tel, n + 0.12, d * 0.92, "fluit", 0.16)
            l.noot(m * 3 + tel, n + 12, d * 0.8, "fluit", 0.1)
    bewaar("kermis", np.tanh(l.x * 0.7), 0.7, 1)


def hondenshow():
    """Tromgeroffel: steeds sneller en harder, met een klap op het eind."""
    sec = 2.3
    x = np.zeros(int(sec * SR))
    rng = np.random.default_rng(92)
    p = 0.0
    while p < sec - 0.25:
        n = int(0.09 * SR)
        a = int(p * SR)
        slag = (rng.standard_normal(n) * 0.5 + np.sin(2 * np.pi * 185 * np.arange(n) / SR)) * np.exp(-np.arange(n) / SR * 45)
        x[a:a + n] += slag[:len(x) - a] * (0.35 + 0.65 * (p / sec) ** 1.5) * rng.uniform(0.8, 1.1)
        p += 0.055 - 0.018 * p / sec
    a = int((sec - 0.24) * SR)
    t = np.arange(len(x) - a) / SR
    x[a:] += (rng.standard_normal(len(t)) * 0.9 + 1.4 * np.sin(2 * np.pi * 90 * t)) * np.exp(-t * 16)
    bewaar("roffel", np.tanh(x), 0.5)


def camping():
    """Gitaar bij het kampvuur: rustig getokkel in G, acht maten, rondlopend."""
    def snaar(midi, d):
        n = int(SR / (440 * 2 ** ((midi - 69) / 12)))
        buf = np.random.default_rng(midi).uniform(-1, 1, n)
        uit = np.zeros(int(d * SR))
        for i in range(0, len(uit), n):            # Karplus-Strong: de snaar klinkt steeds doffer
            stuk = uit[i:i + n]
            stuk[:] = buf[:len(stuk)]
            buf = 0.498 * (buf + np.roll(buf, 1))
        return uit * np.minimum(1, (d - np.arange(len(uit)) / SR) * 8)
    l = Lied(92, 32)
    akk = {"G": [43, 55, 59, 62, 67], "D": [50, 57, 62, 66, 69], "e": [40, 55, 59, 64, 67], "C": [48, 55, 60, 64, 67]}
    for m, a in enumerate("GDeCGDCG"):
        for k, s in enumerate([0, 2, 3, 4, 1, 3, 4, 2]):
            l.plaats(m * 4 + k * 0.5, snaar(akk[a][s], 1.6), 0.5 if k else 0.8)
    for tel, n in [(0, 74), (1.5, 71), (3, 67), (4, 69), (6, 66), (8, 67), (9.5, 71), (11, 76), (12, 72), (14, 76), (16, 74), (17.5, 79), (19, 74), (20, 78), (22, 74), (24, 76), (25.5, 72), (27, 69), (28, 71)]:
        l.plaats(tel, snaar(n, 1.4), 0.55)
    bewaar("gitaar", np.tanh(l.x * 0.8), 0.6, 1)


def wintersport():
    t = tijd(2.0)                                  # ski's over de sneeuw, rondlopend
    bewaar("ski", ruis(2.0, 900, 5500) * (1 + 0.25 * np.sin(2 * np.pi * 3 * t)) + 0.5 * ruis(2.0, 150, 700), 0.6)
    t = tijd(0.28)                                 # door de lucht
    bewaar("zoef", ruis(0.28, 700, 3500)[:len(t)] * np.sin(np.pi * t / t[-1]) ** 2, 0.5)
    t = tijd(0.3)                                  # een sneeuwbal spat uit elkaar
    bewaar("plof", ruis(0.3, 200, 2600)[:len(t)] * uitsterven(0.3, 16)[:len(t)] + 0.7 * np.sin(2 * np.pi * 90 * t) * uitsterven(0.3, 24)[:len(t)], 0.7)
    t = tijd(0.9)                                  # sluuuurp
    bewaar("slurp", ruis(0.9, 500, 2500)[:len(t)] * (0.5 + 0.5 * np.sin(2 * np.pi * (14 + 12 * t) * t)) * np.sin(np.pi * t / t[-1]), 0.5)


def oudjaar():
    t = tijd(0.9)                                  # fieeeuw
    f = 700 + 1500 * t / t[-1]
    bewaar("pijl", (np.sin(2 * np.pi * np.cumsum(f) / SR + 3 * np.sin(2 * np.pi * 17 * t)) * 0.5 + 0.8 * ruis(0.9, 1500, 6000)[:len(t)]) * np.sin(np.pi * np.minimum(1, t / t[-1])) ** 0.7, 0.4)
    t = tijd(1.6)                                  # BOEM, met een echo tussen de flats
    x = ruis(1.6, 60, 900)[:len(t)] * uitsterven(1.6, 9)[:len(t)] + 1.3 * np.sin(2 * np.pi * 58 * t) * uitsterven(1.6, 8)[:len(t)]
    k = int(0.28 * SR); x[k:] += 0.35 * x[:-k]
    bewaar("vuurwerk", np.tanh(x * 1.8), 0.85)
    t = tijd(2.4)                                  # geknetter
    x = ruis(2.4, 60, 900)[:len(t)] * uitsterven(2.4, 9)[:len(t)] * 1.2
    for _ in range(90):
        i = int((0.25 + 1.9 * rng.random() ** 1.2) * SR); n = int(0.012 * SR)
        x[i:i + n] += rng.normal(0, 0.45, n) * np.exp(-np.arange(n) / (0.003 * SR)) * (1.2 - i / SR / 2.4)
    bewaar("knetter", np.tanh(x * 1.5), 0.8)
    t = tijd(3.0)                                  # de klok slaat twaalf uur
    bewaar("bong", sum(np.sin(2 * np.pi * 196 * r * t) * a * np.exp(-t * d) for r, a, d in [(0.5, .5, .9), (1, 1, 1.3), (1.2, .5, 1.8), (1.5, .35, 2.2), (2, .5, 2.6), (2.76, .3, 4), (4.1, .2, 6)]), 0.7)
    t = tijd(0.3)                                  # hap!
    bewaar("hap", ruis(0.3, 500, 4500)[:len(t)] * (np.exp(-((t - 0.05) / 0.018) ** 2) + 0.7 * np.exp(-((t - 0.17) / 0.03) ** 2)) + 0.4 * np.sin(2 * np.pi * 130 * t) * uitsterven(0.3, 20)[:len(t)], 0.7)


def optocht():
    """Fanfare De Valse Noot: een zelfbedachte mars van 16 maten. De tuba is te laat en de trompet net iets te laag."""
    maten = 16
    l = Lied(112, maten * 2)
    akk = {"F": (41, [57, 60, 65]), "B": (46, [58, 62, 65]), "C": (36, [58, 60, 64]), "d": (38, [57, 62, 65])}
    schema = "FFCCCCFF" "BBFFCCFF"
    zin = [[(0, 72, .5), (.5, 72, .25), (.75, 72, .25), (1, 77, 1)], [(0, 76, .5), (.5, 77, .5), (1, 81, 1)], [(0, 79, .75), (.75, 77, .25), (1, 76, 1)], [(0, 74, .5), (.5, 76, .5), (1, 72, 1)],
           [(0, 76, .5), (.5, 76, .25), (.75, 76, .25), (1, 79, 1)], [(0, 77, .5), (.5, 79, .5), (1, 82, 1)], [(0, 81, .5), (.5, 79, .5), (1, 77, .5), (1.5, 76, .5)], [(0, 77, 1.5)],
           [(0, 82, .75), (.75, 81, .25), (1, 82, .5), (1.5, 86, .5)], [(0, 84, .5), (.5, 82, .5), (1, 79, 1)], [(0, 81, .75), (.75, 79, .25), (1, 81, .5), (1.5, 84, .5)], [(0, 81, 1), (1, 77, 1)],
           [(0, 79, .5), (.5, 76, .5), (1, 72, .5), (1.5, 76, .5)], [(0, 79, .5), (.5, 82, .5), (1, 81, .5), (1.5, 79, .5)], [(0, 77, .5), (.5, 72, .25), (.75, 72, .25), (1, 77, .5), (1.5, 81, .5)], [(0, 77, 1)]]
    for m in range(maten):
        bas, noten = akk[schema[m]]
        for k in (0, 1):
            l.noot(m * 2 + k + 0.03, bas + (0 if k == 0 else 7), 0.45, "koper", 0.5)
            l.plaats(m * 2 + k, KICK, 0.6)
            for n in noten:
                l.noot(m * 2 + k + 0.5, n, 0.2, "koper", 0.13)
            for q in (0, .5, .75):
                l.plaats(m * 2 + k + q, SNARE, 0.2 if q else 0.32)
        l.plaats(m * 2, HAT, 0.6)
        for tel, n, d in zin[m]:
            l.noot(m * 2 + tel, n, d * 0.85, "koper", 0.34)
            l.noot(m * 2 + tel + 0.02, n - 0.16, d * 0.8, "koper", 0.2)
            l.noot(m * 2 + tel, n + 12, d * 0.6, "fluit", 0.1)
    l.noot(maten * 2 - 1, 53.4, 0.3, "koper", 0.5)          # PRRT, net na het slot
    bewaar("optocht", np.tanh(l.x * 0.7), 0.7, 1)


def treintje():
    """De Hobbelslak: een lus van vier keer tsjoek, en een stoomfluit met drie tonen."""
    n = int(0.8 * SR)
    x = np.zeros(n)
    for i, hard in enumerate((1.0, 0.55, 0.75, 0.55)):
        puf = ruis(0.16, 250, 2600) * np.sin(np.pi * np.clip(tijd(0.16) / 0.16, 0, 1)) ** 0.6 * uitsterven(0.16, 9)
        a = i * n // 4
        x[a:a + len(puf)] += puf[:n - a] * hard
    bewaar("tjoek", x, 0.5)
    d = 1.3
    t = tijd(d)
    vorm = np.clip(t / 0.06, 0, 1) * np.clip((d - t) / 0.25, 0, 1)
    wiebel = 1 + 0.006 * np.sin(2 * np.pi * 6 * t) - 0.05 * np.exp(-t / 0.05)
    x = sum(np.sin(2 * np.pi * f * np.cumsum(wiebel) / SR) for f in (466, 554, 698)) + 0.5 * ruis(d, 900, 5000)[:len(t)]
    bewaar("stoomfluit", x * vorm, 0.6)


def treinroof():
    """Achtervolging op het dak: een snelle zelfbedachte polka van 8 maten."""
    maten = 8
    l = Lied(168, maten * 2)
    akk = {"a": (45, [57, 60, 64]), "E": (40, [56, 59, 64]), "d": (38, [57, 62, 65])}
    zin = [[69, 72, 76, 72], [71, 68, 64, 68], [69, 72, 76, 81], [80, 76, 71, 68], [74, 77, 81, 77], [76, 72, 69, 72], [71, 74, 68, 71], [69, 64, 69, None]]
    for m in range(maten):
        bas, noten = akk["aEaEdaEa"[m]]
        for k in (0, 1):
            l.noot(m * 2 + k, bas + (0 if k == 0 else 7), 0.3, "koper", 0.45)
            l.plaats(m * 2 + k, KICK, 0.55)
            l.plaats(m * 2 + k + 0.5, SNARE, 0.25)
            l.plaats(m * 2 + k + 0.5, HAT, 0.5)
            for n in noten:
                l.noot(m * 2 + k + 0.5, n, 0.16, "koper", 0.11)
        for i, n in enumerate(zin[m]):
            if n:
                l.noot(m * 2 + i * 0.5, n, 0.32, "koper", 0.3)
                l.noot(m * 2 + i * 0.5, n + 12, 0.25, "fluit", 0.13)
    bewaar("roof", np.tanh(l.x * 0.7), 0.6, 1)


def ontsnapping():
    """Sluipmuziek voor een zoektocht in het donker: een zachte bas op kousenvoeten, met af en toe een tetter."""
    maten = 8
    l = Lied(112, maten * 4)
    bas = [[40, None, 43, None, 45, 46, 45, 43], [40, None, 43, None, 45, 43, 40, None]]
    zin = {2: [(0, 76), (0.5, 79), (1, 81), (1.5, 82)], 3: [(0, 81), (1, 79), (1.5, 76)], 6: [(0, 83), (0.5, 82), (1, 81), (1.5, 79), (2, 76)], 7: [(1, 64), (1.5, 70), (2, 69)]}
    for m in range(maten):
        for i, n in enumerate(bas[m % 2]):
            if n:
                l.noot(m * 4 + i * 0.5, n, 0.3, "koper", 0.42)
        for k in range(4):
            l.plaats(m * 4 + k + 0.5, HAT, 0.45)
        l.plaats(m * 4, KICK, 0.5)
        l.plaats(m * 4 + 2, KICK, 0.35)
        l.plaats(m * 4 + 3, SNARE, 0.15)
        for t, n in zin.get(m, []):
            l.noot(m * 4 + t, n, 0.28, "fluit", 0.3)
            l.noot(m * 4 + t, n - 12, 0.22, "koper", 0.1)
    bewaar("ontsnapt", np.tanh(l.x * 0.7), 0.6, 1)


def hondenschool():
    """Snuf snuf snuf: korte haaltjes lucht door een natte neus."""
    x = np.zeros(int(1.1 * SR))
    for i, (begin, duur, sterk) in enumerate([(0.0, 0.09, .7), (0.16, 0.09, .8), (0.32, 0.09, .9), (0.55, 0.3, 1.0), (0.92, 0.1, .5)]):
        t = tijd(duur)
        stuk = ruis(duur, 900 + 150 * i, 3800) * np.sin(np.pi * t / duur) ** 0.7 * sterk
        k = int(begin * SR)
        x[k:k + len(stuk)] += stuk[:len(x) - k]
    bewaar("snuffel", x, 0.55)


if __name__ == "__main__":
    os.makedirs(UIT, exist_ok=True)
    delen = [effecten, trein, heli, straal, dieren, roldeur, radio_platzak, turbo_fm, kneus_klassiek, boer_bas, vulkaan, knal, peper, kermis, dierentuin, circuit, zwembad, achtbaan, spookhuis, hondenshow, camping, wintersport, oudjaar, optocht, treintje, treinroof, ontsnapping, hondenschool]
    if len(sys.argv) > 1:
        delen = [d for d in delen if d.__name__ in sys.argv[1:]]
    for d in delen:
        d()
