#!/usr/bin/env python3
"""Génère tous les sons du jeu (ambiance, musique, bruitages) par synthèse.

Aucun enregistrement extérieur : tout est calculé ici, donc les sons sont des
créations originales du projet (même licence que le reste : voir assets/sons/LICENCE.txt).

Utilisation (il faut Python 3 avec numpy, et ffmpeg pour créer les .ogg) :
    python3 outils/generer_sons.py

Les sons d'ambiance et la musique « bouclent » sans coupure : le bruit est créé
directement en fréquences (il est donc périodique), et les notes qui dépassent
de la fin reviennent au début.
"""

import os
import subprocess
import tempfile
import wave

import numpy as np

TAUX = 22050  # échantillons par seconde (suffisant pour un petit jeu, fichiers légers)
DOSSIER = os.path.join(os.path.dirname(__file__), "..", "assets", "sons")
alea = np.random.default_rng(243)


# --- Outils ------------------------------------------------------------------

def secondes(duree):
    return int(duree * TAUX)


def bruit_colore(duree, filtre):
    """Bruit périodique (bouclable) dont le spectre est façonné par filtre(fréquences)."""
    n = secondes(duree)
    spectre = alea.normal(size=n // 2 + 1) + 1j * alea.normal(size=n // 2 + 1)
    freqs = np.fft.rfftfreq(n, 1 / TAUX)
    spectre *= filtre(np.maximum(freqs, 1.0))
    son = np.fft.irfft(spectre, n)
    return son / (np.max(np.abs(son)) + 1e-9)


def passe_bas(signal, coupure):
    """Filtre passe-bas simple (en fréquences)."""
    spectre = np.fft.rfft(signal)
    freqs = np.fft.rfftfreq(len(signal), 1 / TAUX)
    spectre /= 1 + (freqs / coupure) ** 4
    return np.fft.irfft(spectre, len(signal))


def bruit_bref(duree):
    return alea.uniform(-1, 1, secondes(duree))


def enveloppe(n, attaque, declin):
    """Montée rapide puis décroissance exponentielle."""
    t = np.arange(n) / TAUX
    env = np.exp(-t / declin)
    montee = secondes(attaque)
    if montee > 0:
        env[:montee] *= np.linspace(0, 1, montee)
    return env


def normaliser(signal, volume=0.9):
    return signal / (np.max(np.abs(signal)) + 1e-9) * volume


def enregistrer(nom, signal, volume=0.9):
    """Écrit le son en .ogg dans assets/sons/ (passe par un .wav temporaire)."""
    signal = normaliser(signal, volume)
    donnees = (signal * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as temporaire:
        chemin_wav = temporaire.name
    with wave.open(chemin_wav, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(TAUX)
        f.writeframes(donnees.tobytes())
    sortie = os.path.join(DOSSIER, nom + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", chemin_wav,
                    "-c:a", "libvorbis", "-q:a", "4", sortie], check=True)
    os.remove(chemin_wav)
    print("  ", sortie)


# --- Ambiance ----------------------------------------------------------------

def vagues():
    duree = 24.0
    grondement = bruit_colore(duree, lambda f: 1 / f ** 0.9 / (1 + (f / 500) ** 3))
    ecume = bruit_colore(duree, lambda f: (f > 1500) * 1 / (1 + (f / 6000) ** 2))
    t = np.arange(len(grondement)) / TAUX
    # 4 vagues par boucle, chacune monte lentement puis retombe.
    phase = (t / duree * 4) % 1.0
    houle = np.where(phase < 0.6, phase / 0.6, 1 - (phase - 0.6) / 0.4) ** 2
    houle2 = 0.5 + 0.5 * np.sin(2 * np.pi * t / duree * 3)  # variation d'intensité
    son = grondement * (0.35 + 0.65 * houle) * (0.8 + 0.2 * houle2)
    son += ecume * 0.25 * houle ** 3
    return son


def vent():
    duree = 20.0
    souffle = bruit_colore(duree, lambda f: np.exp(-((np.log(f) - np.log(500)) ** 2) / 0.5))
    t = np.arange(len(souffle)) / TAUX
    rafales = 0.55 + 0.3 * np.sin(2 * np.pi * t / duree * 2) + 0.15 * np.sin(2 * np.pi * t / duree * 5 + 1)
    return souffle * rafales


def mouette():
    """Deux ou trois cris de mouette : une note qui glisse vers le grave, avec des harmoniques."""
    morceaux = []
    for i, (debut, fin, duree) in enumerate([(1500, 950, 0.38), (1450, 900, 0.32), (1550, 1000, 0.45)]):
        n = secondes(duree)
        t = np.arange(n) / TAUX
        freq = debut + (fin - debut) * (t / duree) ** 0.7
        freq *= 1 + 0.03 * np.sin(2 * np.pi * 28 * t)  # petit trémolo rauque
        phase = 2 * np.pi * np.cumsum(freq) / TAUX
        cri = np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.25 * np.sin(3 * phase)
        cri += 0.15 * bruit_bref(duree)
        env = np.sin(np.pi * np.minimum(t / duree, 1)) ** 0.6
        morceaux.append(cri * env)
        morceaux.append(np.zeros(secondes(0.12 + 0.05 * i)))
    return np.concatenate(morceaux)


# --- Musique -----------------------------------------------------------------

def note(nom):
    """« D4 » -> fréquence en Hz."""
    noms = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    demi_tons = noms[nom[0]]
    reste = nom[1:]
    if reste.startswith("#"):
        demi_tons += 1
        reste = reste[1:]
    octave = int(reste)
    return 440.0 * 2 ** ((demi_tons + (octave - 4) * 12) / 12)


def corde_pincee(freq, duree, brillance=0.5):
    """Algorithme de Karplus-Strong : un son de corde pincée (guitare, mandoline)."""
    n = secondes(duree)
    periode = max(2, int(TAUX / freq))
    tampon = alea.uniform(-1, 1, periode)
    sortie = np.zeros(n)
    amorti = 0.996
    for i in range(n):
        j = i % periode
        sortie[i] = tampon[j]
        tampon[j] = amorti * (brillance * tampon[j] + (1 - brillance) * tampon[(j + 1) % periode])
    return sortie


def flute(freq, duree):
    n = secondes(duree)
    t = np.arange(n) / TAUX
    vibrato = 1 + 0.006 * np.sin(2 * np.pi * 5 * t) * np.minimum(t / 0.3, 1)
    phase = 2 * np.pi * freq * np.cumsum(vibrato) / TAUX
    son = np.sin(phase) + 0.2 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    son += 0.03 * bruit_bref(duree)  # le souffle
    env = np.minimum(t / 0.08, 1) * np.minimum((duree - t) / 0.15, 1)
    return son * np.clip(env, 0, 1)


def basse(freq, duree):
    n = secondes(duree)
    t = np.arange(n) / TAUX
    son = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(4 * np.pi * freq * t)
    return son * enveloppe(n, 0.01, duree * 0.5)


def musique():
    """Une petite valse marine en ré majeur, 16 mesures à 6/8, qui boucle."""
    croche = 0.4                      # durée d'une croche (s)
    mesure = 6 * croche
    total = secondes(16 * mesure)
    piste = np.zeros(total)

    def poser(son, debut, volume):
        i = secondes(debut)
        for k in range(len(son)):      # ce qui dépasse revient au début (boucle parfaite)
            piste[(i + k) % total] += son[k] * volume

    # Accords : ré, si mineur, sol, la (et variations), une mesure chacun.
    accords = [
        ["D3", "A3", "D4", "F#4"], ["B2", "F#3", "B3", "D4"], ["G2", "D3", "G3", "B3"], ["A2", "E3", "A3", "C#4"],
        ["D3", "A3", "D4", "F#4"], ["B2", "F#3", "B3", "D4"], ["E3", "B3", "E4", "G4"], ["A2", "E3", "A3", "C#4"],
        ["G2", "D3", "G3", "B3"], ["D3", "A3", "D4", "F#4"], ["E3", "B3", "E4", "G4"], ["A2", "E3", "A3", "C#4"],
        ["G2", "D3", "G3", "B3"], ["D3", "A3", "D4", "F#4"], ["A2", "E3", "A3", "C#4"], ["D3", "A3", "D4", "F#4"],
    ]
    for m, accord in enumerate(accords):
        debut = m * mesure
        poser(basse(note(accord[0]) / 2, mesure * 0.9), debut, 0.5)
        # arpège à la mandoline : 1 3 4 2 3 4 (en croches)
        for k, indice in enumerate([0, 1, 2, 3, 2, 1]):
            poser(corde_pincee(note(accord[indice]), 1.2, 0.45), debut + k * croche, 0.28)

    # Mélodie à la flûte : (note, durée en croches). « - » = silence.
    melodie = [
        ("A4", 3), ("F#4", 2), ("A4", 1), ("B4", 3), ("D5", 3), ("B4", 2), ("A4", 1), ("G4", 2), ("F#4", 1),
        ("E4", 6),
        ("A4", 3), ("F#4", 2), ("A4", 1), ("B4", 3), ("D5", 2), ("E5", 1), ("C#5", 3), ("B4", 3), ("A4", 6),
        ("B4", 3), ("G4", 2), ("B4", 1), ("A4", 3), ("F#4", 3), ("G4", 2), ("F#4", 1), ("E4", 3),
        ("F#4", 3), ("A4", 3),
        ("B4", 3), ("D5", 2), ("B4", 1), ("A4", 3), ("F#4", 2), ("E4", 1), ("E4", 3), ("F#4", 2), ("E4", 1),
        ("D4", 6),
    ]
    temps = 0.0
    for nom, croches in melodie:
        duree = croches * croche
        if nom != "-":
            poser(flute(note(nom), duree * 0.95), temps, 0.32)
        temps += duree
    return piste


# --- Bruitages ---------------------------------------------------------------

def balayage(duree, debut, fin):
    """Bruit filtré dont la « couleur » glisse de debut à fin Hz (souffle, sifflement)."""
    n = secondes(duree)
    son = bruit_bref(duree)
    sortie = np.zeros(n)
    etat = 0.0
    coupures = np.geomspace(debut, fin, n)
    for i in range(n):
        a = min(1.0, 2 * np.pi * coupures[i] / TAUX)
        etat += a * (son[i] - etat)
        sortie[i] = etat
    return sortie


def tir():
    n = secondes(0.4)
    t = np.arange(n) / TAUX
    son = balayage(0.4, 400, 3000)
    return son * np.sin(np.pi * t / 0.4) ** 2


def explosion():
    duree = 1.4
    n = secondes(duree)
    t = np.arange(n) / TAUX
    grondement = passe_bas(bruit_bref(duree), 300) * enveloppe(n, 0.005, 0.35)
    craquement = passe_bas(bruit_bref(duree), 2500) * enveloppe(n, 0.0, 0.08)
    coup = np.sin(2 * np.pi * np.cumsum(90 * np.exp(-t * 4) + 30) / TAUX) * enveloppe(n, 0.0, 0.25)
    return grondement * 1.0 + craquement * 0.6 + coup * 0.8


def canon():
    duree = 1.8
    n = secondes(duree)
    t = np.arange(n) / TAUX
    boum = np.sin(2 * np.pi * np.cumsum(70 * np.exp(-t * 3) + 25) / TAUX) * enveloppe(n, 0.0, 0.4)
    souffle = passe_bas(bruit_bref(duree), 600) * enveloppe(n, 0.002, 0.5)
    claque = passe_bas(bruit_bref(duree), 4000) * enveloppe(n, 0.0, 0.03)
    return boum + souffle * 0.9 + claque * 0.5


def impact():
    duree = 0.25
    n = secondes(duree)
    t = np.arange(n) / TAUX
    coup = np.sin(2 * np.pi * np.cumsum(180 * np.exp(-t * 20) + 60) / TAUX)
    return (coup + 0.4 * passe_bas(bruit_bref(duree), 1500)) * enveloppe(n, 0.0, 0.05)


def bois_brise():
    duree = 0.7
    son = np.zeros(secondes(duree))
    for k in range(7):  # plusieurs craquements de planches
        debut = secondes(alea.uniform(0, 0.25))
        longueur = secondes(alea.uniform(0.05, 0.2))
        morceau = passe_bas(alea.uniform(-1, 1, longueur), alea.uniform(800, 2500))
        morceau *= enveloppe(longueur, 0.0, 0.04)
        fin = min(len(son), debut + longueur)
        son[debut:fin] += morceau[: fin - debut] * alea.uniform(0.5, 1)
    n = len(son)
    t = np.arange(n) / TAUX
    son += 0.6 * np.sin(2 * np.pi * 140 * t) * enveloppe(n, 0.0, 0.06)  # le choc sourd
    return son


def pierre_brisee():
    duree = 0.8
    n = secondes(duree)
    son = passe_bas(bruit_bref(duree), 900) * enveloppe(n, 0.0, 0.2)
    for k in range(10):  # cailloux qui roulent
        debut = secondes(alea.uniform(0.05, 0.6))
        longueur = secondes(0.03)
        fin = min(n, debut + longueur)
        son[debut:fin] += bruit_bref(0.03)[: fin - debut] * enveloppe(fin - debut, 0, 0.01) * 0.6
    return son


def coup_recu():
    duree = 0.3
    n = secondes(duree)
    t = np.arange(n) / TAUX
    sourd = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t * 15) + 50) / TAUX)
    return (sourd + 0.3 * passe_bas(bruit_bref(duree), 800)) * enveloppe(n, 0.0, 0.08)


def hache():
    son = balayage(0.3, 600, 2500)
    n = len(son)
    t = np.arange(n) / TAUX
    return son * np.sin(np.pi * t / 0.3) ** 3


def pieces():
    """Quelques pièces qui tintent."""
    duree = 0.9
    n = secondes(duree)
    son = np.zeros(n)
    for k, (debut, freq) in enumerate([(0.0, 2637), (0.07, 3136), (0.15, 2794), (0.26, 3520), (0.33, 2960)]):
        i = secondes(debut)
        reste = n - i
        t = np.arange(reste) / TAUX
        tinte = np.sin(2 * np.pi * freq * t) + 0.4 * np.sin(2 * np.pi * freq * 2.76 * t)
        son[i:] += tinte * np.exp(-t / 0.12) * (1 - 0.12 * k)
    return son


def plouf():
    duree = 0.9
    n = secondes(duree)
    t = np.arange(n) / TAUX
    gerbe = balayage(duree, 3000, 300) * enveloppe(n, 0.005, 0.25)
    bulle = np.sin(2 * np.pi * np.cumsum(300 + 500 * t) / TAUX) * enveloppe(n, 0.0, 0.12) * 0.3
    return gerbe + bulle


def ouverture_coffre():
    duree = 1.0
    n = secondes(duree)
    t = np.arange(n) / TAUX
    grincement = np.sin(2 * np.pi * np.cumsum(220 + 120 * np.sin(2 * np.pi * 3 * t)) / TAUX)
    grincement *= (1 + 0.5 * np.sin(2 * np.pi * 37 * t)) * np.minimum(t / 0.05, 1) * np.exp(-t / 0.4)
    accord = sum(np.sin(2 * np.pi * note(nom) * 2 * t) for nom in ["D4", "F#4", "A4", "D5"])
    accord *= np.clip((t - 0.35) / 0.05, 0, 1) * np.exp(-np.maximum(t - 0.35, 0) / 0.35)
    return grincement * 0.4 + accord * 0.3


def pas(coupure, claquement, grain, duree=0.16):
    """Un pas : choc sourd, plus un bruit filtré (sable qui crisse, herbe, bois creux, pierre)."""
    n = secondes(duree)
    t = np.arange(n) / TAUX
    sourd = np.sin(2 * np.pi * (70 + claquement) * t) * enveloppe(n, 0.002, 0.03)
    frotte = passe_bas(bruit_bref(duree), coupure)[:n] * enveloppe(n, 0.012 if grain > 0.5 else 0.002, 0.05)
    frotte /= np.abs(frotte).max() + 1e-9
    if grain > 0.5:
        frotte *= 0.6 + 0.4 * (np.random.rand(n) > 0.75)
    return sourd * (1 - grain) + frotte * grain


def goutte():
    """Une goutte dans une mare, au fond d'une grotte : « ploc » qui monte, puis deux échos."""
    n = secondes(1.1)
    t = np.arange(n) / TAUX
    ploc = np.sin(2 * np.pi * (900 * t + 2600 * t ** 2)) * enveloppe(n, 0.002, 0.035)
    son = ploc.copy()
    for retard, force in ((0.13, 0.35), (0.31, 0.2), (0.52, 0.1)):
        k = secondes(retard)
        son[k:] += passe_bas(ploc, 1800)[:n - k] * force
    return son


def grotte():
    """Le souffle grave et lent d'une grotte (bouclable)."""
    duree = 24.0
    grave = bruit_colore(duree, lambda f: np.exp(-((np.log(f) - np.log(95)) ** 2) / 0.35))
    air = bruit_colore(duree, lambda f: np.exp(-((np.log(f) - np.log(420)) ** 2) / 0.12))
    t = np.arange(len(grave)) / TAUX
    return grave * (0.7 + 0.3 * np.sin(2 * np.pi * t / duree * 2)) + air * 0.18 * (0.5 + 0.5 * np.sin(2 * np.pi * t / duree * 3 + 1))


def cloche(freq, duree=5.0):
    """Cloche de bronze : partiels légèrement faux qui battent, les aigus s'éteignent d'abord."""
    n = secondes(duree)
    t = np.arange(n) / TAUX
    son = np.zeros(n)
    for rapport, force, declin in [(0.5, 0.55, 2.4), (1.0, 1.0, 1.7), (1.19, 0.6, 1.3), (1.5, 0.35, 1.0), (2.0, 0.6, 0.8),
                                   (2.51, 0.3, 0.45), (3.01, 0.25, 0.3), (4.17, 0.18, 0.16), (5.43, 0.12, 0.09)]:
        for ecart in (-0.6, 0.6):
            son += force * np.sin(2 * np.pi * (freq * rapport + ecart) * t) * np.exp(-t / declin)
    choc = passe_bas(bruit_bref(0.05), 3500) * enveloppe(secondes(0.05), 0, 0.01)
    son[:len(choc)] += choc * 1.2
    return son * np.linspace(1, 0, n) ** 0.5


def cloches():
    """Les sept cloches du récit (scripts/recit.gd), chacune sa note, et la Mère-Cloche."""
    for i, freq in enumerate([523.3, 293.7, 440.0, 349.2, 220.0, 587.3, 261.6]):
        enregistrer("cloche_%d" % (i + 1), cloche(freq), 0.75)
    enregistrer("cloche_mere", cloche(98.0, 9.0), 0.9)


def ronflement():
    """Le souffle de la Vieille Dormeuse : une longue expiration rauque et très grave."""
    duree = 5.0
    n = secondes(duree)
    t = np.arange(n) / TAUX
    gorge = bruit_colore(duree, lambda f: np.exp(-((np.log(f) - np.log(75)) ** 2) / 0.22))
    air = bruit_colore(duree, lambda f: np.exp(-((np.log(f) - np.log(620)) ** 2) / 0.4))
    roule = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(13 - 1.4 * t) / TAUX)
    forme = np.sin(np.pi * np.clip(t / duree, 0, 1) ** 0.6) ** 1.5
    return (gorge * roule + air * 0.28) * forme


def conque():
    """Une grande conque marine : note grave qui monte, vibre et retombe."""
    duree = 3.6
    n = secondes(duree)
    t = np.arange(n) / TAUX
    freq = 110 * (0.94 + 0.06 * np.clip(t / 0.35, 0, 1)) * (1 + 0.006 * np.sin(2 * np.pi * 4.6 * t) * np.clip(t - 0.8, 0, 1))
    phase = 2 * np.pi * np.cumsum(freq) / TAUX
    son = sum(np.sin(phase * k) / k ** 1.25 for k in range(1, 9)) + 0.12 * passe_bas(bruit_bref(duree), 1500)
    return son * np.clip(t / 0.22, 0, 1) * np.clip((duree - t) / 0.9, 0, 1) ** 1.4


def tambour(freq, duree=0.9, claque=0.5):
    """Coup de tambour : peau qui descend en hauteur, choc de la mailloche."""
    n = secondes(duree)
    t = np.arange(n) / TAUX
    phase = 2 * np.pi * np.cumsum(freq * (1 + 0.7 * np.exp(-t / 0.03))) / TAUX
    son = np.sin(phase) * np.exp(-t / 0.22) + 0.45 * np.sin(phase * 1.59) * np.exp(-t / 0.09) + 0.2 * np.sin(phase * 2.3) * np.exp(-t / 0.05)
    choc = passe_bas(bruit_bref(0.08), 2600) * enveloppe(secondes(0.08), 0.001, 0.015)
    son[:len(choc)] += claque * choc
    return son


def pinceau():
    """Coup de brosse douce sur de la terre sèche."""
    n = secondes(0.30)
    t = np.linspace(0, 1, n)
    poils = bruit_bref(0.30)[:n]
    poils = passe_bas(poils - passe_bas(poils, 1400), 6500)
    return poils * np.sin(np.pi * t) ** 1.6 * (0.8 + 0.2 * np.sin(t * 90))


def main():
    os.makedirs(DOSSIER, exist_ok=True)
    print("Génération des sons dans", os.path.abspath(DOSSIER))
    enregistrer("vagues", vagues(), 0.8)
    enregistrer("vent", vent(), 0.6)
    enregistrer("mouette", mouette(), 0.7)
    enregistrer("musique", musique(), 0.8)
    enregistrer("tir", tir(), 0.7)
    enregistrer("explosion", explosion(), 0.95)
    enregistrer("canon", canon(), 0.95)
    enregistrer("impact", impact(), 0.8)
    enregistrer("bois_brise", bois_brise(), 0.85)
    enregistrer("pierre_brisee", pierre_brisee(), 0.85)
    enregistrer("coup_recu", coup_recu(), 0.85)
    enregistrer("hache", hache(), 0.6)
    enregistrer("pieces", pieces(), 0.7)
    enregistrer("plouf", plouf(), 0.8)
    enregistrer("coffre", ouverture_coffre(), 0.8)
    enregistrer("pas_sable", pas(2600, 0, 0.85), 0.6)
    enregistrer("pas_herbe", pas(4200, -10, 0.8, 0.14), 0.45)
    enregistrer("pas_bois", pas(900, 110, 0.3), 0.7)
    enregistrer("goutte", goutte(), 0.6)
    enregistrer("grotte", grotte(), 0.6)
    enregistrer("pas_pierre", pas(3200, 60, 0.45, 0.11), 0.6)
    enregistrer("pas_eau", balayage(0.35, 2400, 500)[:secondes(0.35)] * enveloppe(secondes(0.35), 0.02, 0.09), 0.5)
    cloches()
    enregistrer("ronflement", ronflement(), 0.9)
    enregistrer("conque", conque(), 0.7)
    enregistrer("tambour", tambour(62.0), 0.95)
    enregistrer("pinceau", pinceau(), 0.5)
    enregistrer("tambour_sec", tambour(150.0, 0.4, 0.9), 0.8)


if __name__ == "__main__":
    main()
