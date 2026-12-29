"""Étape 3 : cheveux, barbes, sourcils et cils, mèche par mèche (rubans transparents), sur le corps en pose A.
Résultat : $TRAVAIL/coiffures_<sexe>.npz (une entrée par coupe) et assets/corps/textures/meches*.webp
blender -b -P 3_coiffures.py -- hommes femmes textures"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *
from mathutils.bvhtree import BVHTree
SORTIE = PROJET + "/assets/corps/textures/"
# Colonnes de l'image des mèches : (u gauche, u droite). La racine est en v = 0, la pointe en v = 1.
DENSE, MOYENNE, FINE, CALOTTE, BARBE = (.0, .25), (.25, .5), (.5, .75), (.75, 1.), (.75, 1.)

def textures():
    n = 1024; rng = np.random.default_rng(11); alpha = np.zeros((n, n)); ton = np.full((n, n), .55); haut = np.zeros((n, n))
    def cheveu(u0, u1, v0, v1, w, t, h, onde, pointe):
        k = np.arange(int(v0 * n), int(v1 * n)); s = (k / n - v0) / (v1 - v0)
        x = (u0 + (u1 - u0) * s ** 1.4 + onde[0] * np.sin(s * onde[1] + onde[2])) * n; l = w * (1 - pointe * s ** 2.5)
        for d in range(-4, 5):
            xi = np.round(x).astype(int) + d; c = np.clip(l / 2 + .5 - abs(xi - x), 0, 1); ok = (xi >= 0) & (xi < n) & (c > 0); a = k[ok]; b = xi[ok]; c = c[ok]
            prof = 1 - ((b - x[ok]) / max(w, 1)) ** 2 * 1.6; m = h * prof > haut[a, b] * .999
            alpha[a, b] = np.maximum(alpha[a, b], c); ton[a[m], b[m]] = t * (.75 + .25 * prof[m]); haut[a[m], b[m]] = h * prof[m]
    for (g, d), nb, w, marge in ((DENSE, 420, 4.2, .018), (MOYENNE, 190, 3.6, .022), (FINE, 46, 2.6, .03)):
        for i in range(nb):
            c = rng.normal(.5, .2 if nb > 100 else .25) if nb < 400 else rng.uniform(0, 1)
            c = np.clip(c, 0, 1); a = g + marge + (d - g - 2 * marge) * c; m = (g + d) / 2; b = a + (m - a) * rng.uniform(-.1, .75) + rng.normal(0, .008)
            b = np.clip(b, g + .006, d - .006); cheveu(a, b, 0, rng.uniform(.72 if nb > 100 else .45, .995), w * rng.uniform(.6, 1.2), rng.uniform(.42, 1.0), rng.uniform(.2, 1), (rng.uniform(0, .006), rng.uniform(3, 9), rng.uniform(0, 6)), .75)
    # Calotte : dense en haut (v > .5), bord en cheveux isolés vers v = 0 ; barbe naissante dans le bas de la colonne (v < .3).
    for i in range(900):
        a = rng.uniform(.752, .998); v0 = .36 + abs(rng.normal(0, .07)); cheveu(a, a + rng.normal(0, .012), v0, min(1, v0 + rng.uniform(.2, .6)), 3.2, rng.uniform(.4, .9), rng.uniform(.2, 1), (0, 1, 0), .2)
    alpha[int(.62 * n):, int(.75 * n):] = 1
    for i in range(2300):
        a = rng.uniform(.752, .998); v = rng.uniform(.005, .29); cheveu(a, a + rng.normal(0, .002), v, v + .009, 1.7, rng.uniform(.4, .7), .6, (0, 1, 0), .3)
    # La couleur déborde sous le vide pour éviter les liserés clairs.
    gx = np.roll(haut, -1, 1) - np.roll(haut, 1, 1); N = np.stack([-gx * 1.1, np.zeros_like(gx), np.ones_like(gx)], 2); N /= np.linalg.norm(N, axis=2, keepdims=True)
    for nom, a in (("meches", np.concatenate([np.repeat(ton[..., None], 3, 2), alpha[..., None]], 2)), ("meches_relief", np.concatenate([N * .5 + .5, np.ones((n, n, 1))], 2))):
        im = bpy.data.images.new(nom, n, n, alpha=True); im.colorspace_settings.name = "sRGB"; im.alpha_mode = "CHANNEL_PACKED"; im.pixels.foreach_set(a.astype(np.float32).ravel())
        im.filepath_raw = SORTIE + nom + ".png"; im.file_format = "PNG"; im.save()

class Tete:
    def __init__(self, sexe):
        self.sexe = sexe; self.k = SEXES[sexe][1]; me = bpy.data.meshes["corps_%s_1" % sexe]; self.me = me; self.co = lire(me); self.rep = json.load(open(TRAVAIL + "/reperes_%s.json" % sexe))
        t, v, p = triangles(me); self.tri = v[t]; self.fs = zones(me)[p]
        z = self.co[self.tri][:, :, 2].min(1); self.garde = (z > 1.0) & ~np.isin(self.fs, [2, 3, 7, 8])
        self.bvh = BVHTree.FromPolygons([tuple(c) for c in self.co], [tuple(x) for x in self.tri[self.garde].tolist()])
        n = np.empty(len(self.co) * 3); me.vertices.foreach_get("normal", n); self.n = n.reshape(-1, 3)
        self.o = np.array(self.rep["oeil"]); self.b = np.array(self.rep["bouche"]); self.nez = np.array(self.rep["nez"]); self.c = np.array([0, self.o[1] + .078, self.o[2] + .012]); self.haut = self.co[:, 2].max()
    def proche(self, p):
        q, n, i, d = self.bvh.find_nearest(Vector(p)); q = np.array(q); n = np.array(n); return q, n, float(np.dot(p - q, n))
    def implantation(self, p, recul=0.0, nuque=0.0):
        """Distance signée (m) à la ligne des cheveux : positive = cheveux."""
        f = np.degrees(np.arctan2(abs(p[:, 0]), -(p[:, 1] - self.c[1]))); z = p[:, 2] - self.o[2]
        pts = np.array([(0, .078), (18, .080), (36, .078), (48, .060), (60, .034), (70, .004), (77, -.006), (84, .012), (98, .016), (112, .008), (122, -.018), (138, -.052), (160, -.066), (180, -.070)])
        l = np.interp(f, pts[:, 0], pts[:, 1]) + recul * np.interp(f, [0, 25, 45, 70, 80], [.7, 1, 1, .3, 0]) + nuque * np.interp(f, [105, 130], [0, 1])
        return z - l
    def barbe(self, p, joue=0.0):
        """Zone de barbe : menton, mâchoire, moustache (positive = poils)."""
        x = abs(p[:, 0]); z = p[:, 2] - self.b[2]; y = p[:, 1] - self.b[1]
        haut = np.interp(x, [0, .018, .03, .045, .06, .072, .085], [.020, .019, .010, -.004 + joue, .018 + joue, .045, .062]); d = haut - z
        d = np.minimum(d, z + np.interp(y, [0, .03, .07, .1], [.062, .066, .05, .02])); d = np.minimum(d, .098 - y)
        lev = np.minimum((z + .0135) , (.0105 - z)); lev = np.minimum(lev, self.b[0] - x - .000); d = np.where(lev > 0, -lev, d)
        return d
    def semer(self, masque, nb, graine, poids=None):
        rng = np.random.default_rng(graine); t = self.tri[self.garde]; m = masque(self.co[t].mean(1)) > 0; t = t[m & (self.co[t].mean(1)[:, 2] > self.b[2] - .12)]
        P = self.co[t]; aire = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1)
        if poids is not None: aire = aire * poids(P.mean(1))
        # Tirage régulier : on tire trop de points et on garde les mieux espacés.
        i = rng.choice(len(t), nb * 6, p=aire / aire.sum()); a = rng.random((nb * 6, 2)); a = np.where(a.sum(1, keepdims=True) > 1, 1 - a, a)
        p = P[i, 0] + (P[i, 1] - P[i, 0]) * a[:, :1] + (P[i, 2] - P[i, 0]) * a[:, 1:]; N = self.n[t[i]].mean(1); N /= np.linalg.norm(N, axis=1, keepdims=True)
        choix = [0]; d = np.linalg.norm(p - p[0], axis=1)
        for _ in range(nb - 1): j = d.argmax(); choix.append(j); d = np.minimum(d, np.linalg.norm(p - p[j], axis=1))
        return p[choix], N[choix], rng

class Amas:
    """Accumule des rubans : points, normales, UV, teinte, faces."""
    def __init__(self): self.p = []; self.n = []; self.u = []; self.t = []; self.f = []; self.nb = 0
    def ajouter(self, p, n, u, t, f):
        p = np.asarray(p, float); self.p.append(p); self.n.append(np.asarray(n, float)); self.u.append(np.asarray(u, float)); self.t.append(np.broadcast_to(np.asarray(t, float), (len(p),)).copy())
        self.f += [tuple(int(i) + self.nb for i in q) for q in f]; self.nb += len(p)
    def ruban(self, pts, nor, larg, col, ton=1.0, effile=.35, v=(0, 1)):
        """Ruban qui suit pts, éclairé comme s'il était bombé ; nor = côté visible."""
        pts = np.asarray(pts); m = len(pts); tg = np.gradient(pts, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True) + 1e-9
        nor = np.asarray(nor); c = np.cross(nor, tg); c /= np.linalg.norm(c, axis=1, keepdims=True) + 1e-9; nor = np.cross(tg, c)
        s = np.linspace(0, 1, m); l = larg * np.interp(s, [0, .15, .6, 1], [.75, 1, 1, effile]) / 2
        P = np.stack([pts - c * l[:, None], pts + c * l[:, None]], 1).reshape(-1, 3)
        N = np.stack([nor - c * .5, nor + c * .5], 1).reshape(-1, 3); N /= np.linalg.norm(N, axis=1, keepdims=True)
        V = v[0] + (v[1] - v[0]) * s; U = np.stack([np.stack([np.full(m, q), V], 1) for q in col], 1).reshape(-1, 2)
        T = np.repeat(ton * np.interp(s, [0, .35, 1], [.62, .95, 1.08]), 2); F = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(m - 1)]
        self.ajouter(P, N, U, T, F)
    def fini(self):
        return dict(p=np.concatenate(self.p), n=np.concatenate(self.n), u=np.concatenate(self.u), t=np.concatenate(self.t), f=np.array([q if len(q) == 4 else q + (q[2],) for q in self.f]))

def calotte(T, A, masque, haut=.0015, bord=.016, ton=.72, bas=None, vm=(.36, .97)):
    """Peau du crâne couverte de cheveux ras, avec un bord en cheveux isolés."""
    t = T.tri[T.garde]; d = masque(T.co); m = (d[t] > -.004).any(1) & (T.co[t][:, :, 2].min(1) > T.b[2] - .13); t = t[m]; ids, inv = np.unique(t, return_inverse=True); p = T.co[ids]; n = T.n[ids]; dd = d[ids]
    f = np.arctan2(p[:, 0], -(p[:, 1] - T.c[1])); r = np.clip(np.hypot(p[:, 0], p[:, 1] - T.c[1]), .03, 1)
    if bas is None:
        u = np.stack([.875 + .12 * np.sin(f * 7 + p[:, 2] * 9), np.interp(dd, [-.004, bord, bord * 3], [vm[0], .66, vm[1]])], 1)
    else:  # barbe naissante : points répétés
        q = np.stack([np.abs(((f * .09 * 31 + .63) % 2) - 1), np.abs(((p[:, 2] * 31 + f * .37) % 2) - 1)], 1); u = np.stack([.76 + .23 * q[:, 0], .01 + .27 * q[:, 1]], 1)
    A.ajouter(p + n * (haut * np.interp(dd, [-.004, .01], [.25, 1]))[:, None], n, u, ton, inv.reshape(-1, 3))

def pousser(T, p, n, dirs, long, pas=9, pesanteur=.5, lift=.35, ecart=.006, boucle=0.0, tours=2.5, rng=None, epaule=.02, vers=None):
    """Une mèche : part de la racine, suit dirs, tombe, glisse sur la tête et les épaules."""
    if lift < 1: lift *= .5; pesanteur *= 1.9  # les cheveux se couchent sur la tête, sauf la crête
    d = dirs / (np.linalg.norm(dirs) + 1e-9); d = d + n * lift; d /= np.linalg.norm(d); ds = long / (pas - 1); P = [p + n * .0005]; N = [n]; ph = rng.uniform(0, 6.28)
    q = P[0]; colle = lift < 1 and vers is None; gonfle = rng.uniform(.5, 1.7)
    for i in range(1, pas):
        s = i / (pas - 1); d = d + np.array([0, 0, -1]) * pesanteur * (ds / .03) * .5; d /= np.linalg.norm(d); q = q + d * ds
        if vers is not None: q = q + (vers - q) * min(1, s * s * 1.1)
        c, m, h = T.proche(q); mini = (ecart if q[2] > T.b[2] - .05 else epaule) * min(1, i / 2)
        if h < mini and np.linalg.norm(q - c) < .08: q2 = c + m * mini; d = d + (q2 - q) / ds * .7; d /= np.linalg.norm(d); q = q2
        elif colle and q[2] > T.b[2] + .01:  # la mèche épouse le crâne au lieu de partir tout droit
            au = mini * gonfle + .004
            if h > au: q2 = c + m * (au + (h - au) * .25); d = d + (q2 - q) / ds * .8; d /= np.linalg.norm(d); q = q2
        P.append(q.copy()); N.append(m if np.linalg.norm(q - c) < .06 else (q - T.c) * [1, 1, .1] / np.linalg.norm((q - T.c) * [1, 1, .1]))
    P = np.array(P); N = np.array(N); N /= np.linalg.norm(N, axis=1, keepdims=True)
    if boucle:
        s = np.linspace(0, 1, pas); cote = np.cross(N, np.gradient(P, axis=0)); cote /= np.linalg.norm(cote, axis=1, keepdims=True) + 1e-9; a = ph + s * tours * 6.28
        P = P + (cote * np.sin(a)[:, None] + N * (np.cos(a) * .6 + .6)[:, None]) * boucle * np.minimum(s * 3, 1)[:, None]
    return P, N

def coupe(T, A, nb, long, larg, sens, graine, col=(DENSE, MOYENNE, FINE), recul=0.0, nuque=0.0, var=.25, zone=None, bord_court=0.0, **k):
    """Couvre la zone des cheveux. sens(p, n) -> direction ; long nombre ou fonction(p)."""
    m = zone or (lambda q: T.implantation(q, recul, nuque) - .002)
    p, n, rng = T.semer(m, nb, graine); ordre = np.argsort(p[:, 2]); dd = m(p)
    for i in ordre:
        l = (long(p[i]) if callable(long) else long) * rng.uniform(1 - var, 1 + var)
        if bord_court: l *= np.interp(dd[i], [0, bord_court], [.45, 1])
        ds = sens(p[i], n[i]); ds = ds + rng.normal(0, .16, 3); P, N = pousser(T, p[i], n[i], ds, l, rng=rng, **k)
        c = col[0 if rng.random() < .5 else 1 if rng.random() < .65 else 2]; A.ruban(P, N, larg * rng.uniform(.75, 1.25), c, rng.uniform(.78, 1.12))

def tresse(A, pts, r0, r1, T, ton=1.0, tours=None):
    """Vraie tresse à trois brins : trois tubes qui se croisent en huit."""
    pts = np.asarray(pts, float); L = np.linalg.norm(np.diff(pts, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(L)]); tot = s[-1]; tours = tours or tot / (r0 * 5.2); m = int(tours * 12); q = np.linspace(0, tot, m)
    C = np.stack([np.interp(q, s, pts[:, i]) for i in range(3)], 1); C = flou(C, np.stack([np.arange(m - 1), np.arange(1, m)], 1), 8) if m > 20 else C; C[0] = pts[0]
    tg = np.gradient(C, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True); dehors = C - np.array([0, T.c[1], 0]) ; dehors[:, 2] = 0; X = np.cross(tg, dehors); X /= np.linalg.norm(X, axis=1, keepdims=True); Y = np.cross(X, tg)
    R = np.interp(q, [0, tot * .15, tot], [r0 * .9, r0, r1])
    for b in range(3):
        a = q / tot * tours * 6.283 + b * 2.0944; c = C + X * (np.sin(a) * R * .95)[:, None] + Y * (np.sin(2 * a) * R * .48)[:, None]; tc = np.gradient(c, axis=0); tc /= np.linalg.norm(tc, axis=1, keepdims=True); x = np.cross(tc, Y); x /= np.linalg.norm(x, axis=1, keepdims=True); y = np.cross(x, tc); g = 8
        P = []; N = []; U = []
        for j in range(g + 1): w = j / g * 6.283; e = x * np.cos(w) + y * np.sin(w); P.append(c + e * (R * .78)[:, None]); N.append(e); U.append(np.stack([np.full(m, .77 + .2 * abs(1 - 2 * j / g)), .64 + .33 * abs(((q / .06 + b * .3) % 2) - 1)], 1))
        P = np.stack(P, 1).reshape(-1, 3); N = np.stack(N, 1).reshape(-1, 3); U = np.stack(U, 1).reshape(-1, 2); F = [(i * (g + 1) + j, i * (g + 1) + j + 1, (i + 1) * (g + 1) + j + 1, (i + 1) * (g + 1) + j) for i in range(m - 1) for j in range(g)]
        A.ajouter(P, N, U, ton * np.repeat(np.interp(np.sin(2 * a), [-1, 1], [.6, 1.05]), g + 1), F)
    return C[-1], tg[-1], R[-1]

def anneau(L, c, axe, r, h):
    """Lien de cuir ou perle, rangé à part (matière « Lien »)."""
    axe = np.asarray(axe) / np.linalg.norm(axe); u = np.cross(axe, [0, 0, 1] if abs(axe[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(axe, u); g = 14; P = []; N = []; prof = [(-.5, .8), (-.3, 1.0), (.3, 1.0), (.5, .8)]
    for z, k in prof:
        for j in range(g): a = j / g * 6.283; e = u * np.cos(a) + w * np.sin(a); P.append(c + axe * z * h + e * r * k); N.append(e + axe * z * .8)
    L.ajouter(P, N, np.zeros((len(P), 2)), 1, [(i * g + j, i * g + (j + 1) % g, (i + 1) * g + (j + 1) % g, (i + 1) * g + j) for i in range(3) for j in range(g)])

def houppe(A, T, c, d, r, long, rng, nb=14):
    for i in range(nb):
        e = rng.normal(0, 1, 3); e -= d * np.dot(e, d); e /= np.linalg.norm(e); s = np.linspace(0, 1, 5)[:, None]; P = c + e * r * .4 + d * long * s * rng.uniform(.7, 1.1) + e * r * np.sin(s * 2.4) * .8 + np.array([0, 0, -1]) * long * .25 * s ** 2
        A.ruban(P, np.repeat(e[None], 5, 0), r * 1.5, MOYENNE, rng.uniform(.8, 1.1), effile=.2)

def queue(A, T, base, chemin, r, rng, nb=60):
    """Faisceau de longues mèches qui suivent un chemin, resserré à la base."""
    chemin = np.asarray(chemin, float); m = 11; s = np.linspace(0, 1, m); t = np.linspace(0, 1, len(chemin)); C = np.stack([np.interp(s, t, chemin[:, i]) for i in range(3)], 1); C = flou(C, np.stack([np.arange(m - 1), np.arange(1, m)], 1), 3); C[0] = chemin[0]; tg = np.gradient(C, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True)
    for i in range(nb):
        a = rng.uniform(0, 6.283); rr = rng.uniform(.35, 1) ** .7; u = np.cross(tg, [1, 0, .01]); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(tg, u); e = u * np.cos(a) + w * np.sin(a)
        prof = np.interp(s, [0, .06, .3, .7, 1], [.35, .55, 1, .85, .25]) * r * rr; f = rng.uniform(.75, 1.05); P = C[0] + (C - C[0]) * 1.0; P = np.stack([np.interp(s * f, s, C[:, j]) for j in range(3)], 1) + e * prof[:, None] + e * (np.sin(s * 7 + a * 3) * r * .08)[:, None]
        A.ruban(P, e, r * rng.uniform(.6, 1.0), (DENSE, MOYENNE, FINE)[int(rng.choice(3, p=[.5, .35, .15]))], rng.uniform(.78, 1.12) * (.8 + .2 * rr), effile=.3)

def sourcils(T, A):
    ep = 1.0 if T.sexe == "hommes" else .66; o = T.o
    for s in (-1, 1):
        rng = np.random.default_rng(5)
        for i in range(90):
            t = (i + rng.random()) / 90; x = np.interp(t, [0, 1], [.0125, .0565]); z = o[2] + np.interp(t, [0, .2, .65, 1], [.0165, .0195, .0245, .0165]) + rng.uniform(-1, 1) * .0036 * ep * np.interp(t, [0, .3, 1], [1.1, 1, .3])
            c, n, h = T.proche(np.array([s * x, o[1] - .03, z]));  d = np.array([s * np.interp(t, [0, .25, 1], [.35, .9, 1]), .25 * t, np.interp(t, [0, .2, .6, 1], [1, .45, .05, -.45])]); d -= n * np.dot(d, n); d /= np.linalg.norm(d); l = .0095 * rng.uniform(.8, 1.2) * np.interp(t, [0, .8, 1], [.8, 1, .75]); P = []
            for q in np.linspace(-.3, .7, 4): cc, nn, _ = T.proche(c + d * l * q); P.append(cc + nn * (.0006 + .0009 * max(q, 0)))
            A.ruban(P, np.repeat(n[None], 4, 0), .0032 * (ep * .5 + .5), FINE, rng.uniform(.9, 1.4), effile=.5)

def cils(T, A):
    """Cils plantés sur le bord des paupières (limite entre la peau et l'orbite)."""
    me = T.me; fs = zones(me)
    for s, z in ((1, 2), (-1, 3)):
        a = set(); b = set()
        for q in np.where(fs == z)[0]: a.update(me.polygons[q].vertices)
        for q in np.where((fs == 17) & (np.abs(np.array([p.center[2] for p in me.polygons]) - T.o[2]) < .03))[0]: b.update(me.polygons[q].vertices)
        L = T.co[list(a & b)]; o = T.o * [s, 1, 1]; L = L[L[:, 1] < o[1] + .004]; g, d = L[abs(L[:, 0]).argmin()], L[abs(L[:, 0]).argmax()]
        zl = np.interp(L[:, 0] * s, sorted([g[0] * s, d[0] * s]), [g[2], d[2]]); rng = np.random.default_rng(2)
        for hautb in (True, False):
            B = L[(L[:, 2] > zl) == hautb]; B = B[np.argsort(abs(B[:, 0]))]
            if len(B) < 4: print("CILS ?", len(L)); continue
            t = np.linspace(0, 1, len(B)); nb = 60 if hautb else 26; fem = T.sexe == "femmes"
            for i in range(nb):
                u = (i + rng.random()) / nb; p = np.array([np.interp(u, t, B[:, j]) for j in range(3)]); lat = (p[0] - o[0]) / .015; l = (.0085 if fem else .0065) * np.interp(u, [0, .3, .8, 1], [.45, .9, 1.1, .8]) * rng.uniform(.8, 1.1) * (1 if hautb else .5)
                d0 = np.array([lat * .5, -1, -.12 if hautb else -.35]); d1 = np.array([lat * .8, -.55, .95 if hautb else -.8]); P = [p]; 
                for q in (.33, .66, 1.0): d_ = d0 * (1 - q) + d1 * q; P.append(P[-1] + d_ / np.linalg.norm(d_) * l / 3)
                P = np.array(P); c = np.array([1, .0, 0]) * .00028 * (1.5 if fem else 1.1); w = np.array([1, .8, .5, .05])[:, None]; Q = np.concatenate([P - c * w, P + c * w]); A.ajouter(Q, np.repeat([[0, -.5, .8]], 8, 0), np.tile([[.8, .8]], (8, 1)), 1, [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3)])

def fabriquer(sexe):
    T = Tete(sexe); H = {}; F = sexe == "femmes"; o = T.o; c0 = T.c; sommet = np.array([0, c0[1] + .025, T.haut])
    V = lambda *a: np.array(a, float)
    arriere = lambda p, n: V(p[0] * 2, 1, .1); chute = lambda p, n: (V(p[0], p[1] - sommet[1], 0) / (np.hypot(p[0], p[1] - sommet[1]) + .02) + V(0, 0, -.6 if p[2] < T.haut - .05 else 0))
    raie = lambda cote: (lambda p, n: V(np.sign(p[0] - cote) * 1.0, np.interp(p[1], [c0[1] - .07, c0[1] + .03], [.12, .55]), -.2))
    tir = lambda b: (lambda p, n: b - p)
    lien = {}
    def commencer(nom, recul=0.0, nuque=0.0, ton=.7, **k):
        A = Amas(); L = Amas(); H[nom] = A; lien[nom] = L; calotte(T, A, lambda q: T.implantation(q, recul, nuque), ton=ton, **k); return A, L
    def poils(A, nb, long, larg, graine, zone=None, joue=0.0, **k):
        z = zone or (lambda q: T.barbe(q, joue) - .001)
        def sens(p, n): x = p[0]; r = p - T.b; return V(np.sign(x) * (.9 if r[2] > .004 and abs(x) < .034 else .15), -.15 if r[2] < -.02 else .1, -1 if r[2] < .004 or abs(x) > .034 else -.35)
        coupe(T, A, nb, long, larg, sens, graine, zone=z, pas=6, ecart=.0025, **{**dict(pesanteur=.25, lift=.45, epaule=.03), **k})
    def naissante(A, joue=0.0): calotte(T, A, lambda q: T.barbe(q, joue), haut=.0004, ton=.6, bas=True)
    def moustache(A, long=.022, nb=70): poils(A, nb, long, .006, 21, zone=lambda q: np.minimum.reduce([T.barbe(q), .031 - abs(q[:, 0]), q[:, 2] - T.b[2] - .002]), pesanteur=.18, lift=.5)
    if not F:
        A, L = commencer("Beach"); coupe(T, A, 560, .058, .017, lambda p, n: chute(p, n) + V(np.sin(p[1] * 90) * .5, np.cos(p[0] * 80) * .5, 0), 1, lift=.3, pesanteur=.6, ecart=.007, boucle=.004, tours=.8, bord_court=.02, pas=7); naissante(A)
        A, L = commencer("Casual_2"); coupe(T, A, 560, lambda p: np.interp(p[2] - o[2], [0, .05, .1], [.016, .026, .042]), .014, lambda p, n: V(p[0] * 1.5, -1.0 if p[2] > o[2] + .085 else .5, -.25 if p[2] < o[2] + .07 else 0), 2, lift=.5, pesanteur=.2, ecart=.004, pas=6, bord_court=.012); naissante(A)
        A, L = commencer("Casual_Hoodie"); coupe(T, A, 620, .075, .015, chute, 3, lift=.9, pesanteur=.35, ecart=.008, boucle=.0095, tours=2.2, pas=14, bord_court=.015)
        A, L = commencer("Suit"); coupe(T, A, 520, lambda p: np.interp(p[2] - o[2], [0, .06, .1], [.022, .05, .105]), .017, lambda p, n: V((1.0 if p[0] > -.03 else -.9) * (1 if p[2] > o[2] + .07 else .15), .55, -.3), 4, lift=.25, pesanteur=.3, ecart=.006, pas=9, bord_court=.01)
        A, L = commencer("Adventurer"); coupe(T, A, 520, lambda p: np.interp(p[2] - o[2], [0, .05, .1], [.022, .042, .075]), .017, arriere, 5, lift=.2, pesanteur=.35, ecart=.006, pas=8, bord_court=.01); naissante(A); poils(A, 520, lambda p: np.interp(p[2] - T.b[2], [-.06, -.02, .03], [.034, .034, .014]), .010, 6); moustache(A)
        A, L = commencer("Punk", ton=.55); coupe(T, A, 330, lambda p: np.interp(abs(p[0]), [0, .02], [.105, .075]), .016, lambda p, n: V(-p[0] * 6, .35, 1.0), 7, zone=lambda q: np.minimum(T.implantation(q), .021 - abs(q[:, 0])), lift=1.6, pesanteur=.05, pas=6); naissante(A)
        A, L = commencer("King", recul=.018); coupe(T, A, 520, lambda p: np.interp(p[2] - o[2], [-.05, .05, .1], [.09, .13, .17]), .019, lambda p, n: chute(p, n) + V(0, .8, 0), 8, recul=.018, lift=.4, pesanteur=.6, ecart=.008, boucle=.004, tours=1.6, pas=11, bord_court=.01); naissante(A)
        poils(A, 620, lambda p: np.interp(p[2] - T.b[2], [-.06, -.02, .03], [.115, .09, .022]), .013, 9); moustache(A, .034, 90)
        A, L = commencer("Worker"); coupe(T, A, 520, .024, .013, lambda p, n: V(p[0] * 3, .8, -.3), 10, lift=.4, pesanteur=.2, ecart=.004, pas=5, bord_court=.01); naissante(A); moustache(A, .038, 130)
        b = V(0, c0[1] + .105, o[2] + .0); A, L = commencer("Suit+catogan"); coupe(T, A, 520, lambda p: np.linalg.norm(b - p) * 1.02, .018, tir(b), 11, lift=.25, pesanteur=.05, ecart=.004, vers=b, pas=9, var=.02)
        anneau(L, b + V(0, .006, -.003), V(0, 1, -.5), .012, .012); queue(A, T, b, [b, b + V(0, .022, -.02), b + V(0, .022, -.08), b + V(0, .008, -.15)], .017, np.random.default_rng(1), 40)
        A, L = commencer("Casual_2+nattes", ton=.5)  # nattes plaquées qui se prolongent dans le dos
        for i in range(11):
            a = np.radians(-90 + 18 * i); x = np.sin(a) * .07; P = []
            for q in np.linspace(0, 1, 9): dirr = V(x * (1.15 - .25 * q), -np.cos(q * 2.45 + .52) * .105, np.sin(q * 2.45 + .52) * .11); cc, nn, _ = T.proche(c0 + dirr * 1.3); P.append(cc + nn * .004)
            P = [p for p in P if T.implantation(p[None])[0] > .0] or P[3:6]; fin = P[-1]; P += [fin + V(x * .15, .014, -.03), fin + V(x * .2, .018, -.10 - .015 * (i % 3))]; e, dd, r = tresse(A, P, .0068, .0045, T); anneau(L, e, dd, .0062, .010); houppe(A, T, e, dd, .004, .018, np.random.default_rng(i), 6)
        A, L = commencer("Adventurer+barbe_tressee"); coupe(T, A, 520, lambda p: np.interp(p[2] - o[2], [0, .05, .1], [.03, .06, .09]), .017, arriere, 12, lift=.4, pesanteur=.3, ecart=.006, pas=8, bord_court=.01); naissante(A); poils(A, 520, lambda p: np.interp(p[2] - T.b[2], [-.06, -.02, .03], [.040, .036, .014]), .010, 13); moustache(A, .03, 90)
        for s in (-1, 1): m_ = T.b + V(s * .016, .012, -.055); e, dd, r = tresse(A, [m_ + V(0, .004, .012), m_ + V(s * .004, -.012, -.02), m_ + V(s * .010, -.012, -.11)], .0085, .0055, T); anneau(L, e, dd, .0075, .012); houppe(A, T, e, dd, .005, .022, np.random.default_rng(3), 8)
    else:
        lg = lambda a, b, c: (lambda p: np.interp(p[2] - o[2], [-.05, .04, .1], [a, b, c]))
        A, L = commencer("Casual"); coupe(T, A, 640, lg(.05, .13, .185), .021, raie(.0), 1, lift=.28, pesanteur=.75, ecart=.008, pas=11, var=.07)
        b = V(0, c0[1] + .085, o[2] + .075); A, L = commencer("Formal"); coupe(T, A, 560, lambda p: np.linalg.norm(b - p) * 1.02, .018, tir(b), 2, lift=.25, pesanteur=.02, ecart=.005, vers=b, pas=9, var=.02)
        ct = b + V(0, .022, .008); rng = np.random.default_rng(4)
        for i in range(90):  # chignon : mèches enroulées
            a0 = rng.uniform(0, 6.283); inc = rng.normal(0, .5); s = np.linspace(0, rng.uniform(1.6, 3.4), 9); ax = V(0, .85, .5); ax /= np.linalg.norm(ax); u = V(1, 0, 0); w = np.cross(ax, u); rr = .031 * np.cos(inc); P = ct + (u * np.cos(a0 + s)[:, None] + w * np.sin(a0 + s)[:, None]) * rr + ax * .023 * np.sin(inc) + ax * np.sin(s * 2 + a0)[:, None] * .003; N = P - ct + ax * .003; N /= np.linalg.norm(N, axis=1, keepdims=True); A.ruban(P, N, .015, DENSE if rng.random() < .7 else MOYENNE, rng.uniform(.75, 1.1), v=(.05, .8), effile=.5)
        A, L = commencer("Soldier"); coupe(T, A, 640, lg(.09, .19, .26), .022, raie(.028), 3, lift=.28, pesanteur=.7, ecart=.008, boucle=.005, tours=1.3, pas=13, var=.1)
        A, L = commencer("Adventurer"); coupe(T, A, 560, lambda p: np.interp(p[2] - o[2], [0, .06, .1], [.018, .03, .055]), .014, lambda p, n: V((1.0 if p[0] > -.025 else -.8) * (1 if p[2] > o[2] + .07 else .15), -.1, -.4), 4, lift=.22, pesanteur=.25, ecart=.005, pas=7, bord_court=.01)
        A, L = commencer("SciFi"); coupe(T, A, 600, lambda p: np.interp(p[2] - o[2], [-.03, .05, .1], [.03, .08, .16]) * (1 if p[0] > -.03 else .45), .021, lambda p, n: V(1.0 if p[0] > -.03 else -.7, -.05, -.1), 5, lift=.32, pesanteur=.6, ecart=.007, pas=10, var=.1)
        A, L = commencer("Punk", ton=.55); coupe(T, A, 330, lambda p: np.interp(abs(p[0]), [0, .02], [.10, .07]), .016, lambda p, n: V(-p[0] * 6, .5, 1.0), 7, zone=lambda q: np.minimum(T.implantation(q), .021 - abs(q[:, 0])), lift=1.5, pesanteur=.07, pas=6)
        A, L = commencer("Witch"); coupe(T, A, 700, lg(.24, .34, .42), .025, raie(0), 6, lift=.25, pesanteur=.75, ecart=.008, boucle=.006, tours=1.8, pas=17, var=.1, epaule=.028)
        A, L = commencer("Medieval"); coupe(T, A, 420, lg(.03, .12, .17), .02, raie(0), 7, lift=.2, pesanteur=.8, ecart=.005, pas=9, var=.1)
        b = V(0, c0[1] + .098, o[2] + .055); A, L = commencer("Adventurer+queue"); coupe(T, A, 560, lambda p: np.linalg.norm(b - p) * 1.02, .018, tir(b), 8, lift=.25, pesanteur=.02, ecart=.004, vers=b, pas=9, var=.02)
        anneau(L, b + V(0, .008, .002), V(0, 1, .2), .015, .014); queue(A, T, b, [b, b + V(0, .035, .008), b + V(0, .065, -.03), b + V(0, .07, -.12), b + V(0, .055, -.22), b + V(0, .04, -.30)], .030, np.random.default_rng(1), 80)
        b = V(0, c0[1] + .098, o[2] - .01); A, L = commencer("Soldier+tresse"); coupe(T, A, 580, lambda p: np.linalg.norm(b - p) * 1.02, .019, tir(b), 9, lift=.3, pesanteur=.05, ecart=.006, vers=b, pas=9, var=.02); e, dd, r = tresse(A, [b + V(0, -.006, .01), b + V(0, .022, -.03), b + V(0, .03, -.12), b + V(0, .055, -.22), b + V(0, .06, -.34)], .0165, .009, T); anneau(L, e, dd, .012, .014); houppe(A, T, e, dd, .009, .05, np.random.default_rng(2), 18)
        A, L = commencer("Adventurer+couettes")
        B = {s: V(s * .072, c0[1] + .045, o[2] - .012) for s in (-1, 1)}; coupe(T, A, 580, lambda p: np.linalg.norm(B[1 if p[0] > 0 else -1] - p) * 1.02, .018, lambda p, n: B[1 if p[0] > 0 else -1] - p, 10, lift=.28, pesanteur=.05, ecart=.005, pas=9, var=.02)
        for s in (-1, 1): q = B[s]; e, dd, r = tresse(A, [q + V(-s * .006, 0, .01), q + V(s * .020, -.005, -.03), q + V(s * .026, -.05, -.115), q + V(s * .018, -.115, -.19), q + V(s * .012, -.135, -.30)], .0135, .008, T); anneau(L, e, dd, .0105, .012); houppe(A, T, e, dd, .008, .04, np.random.default_rng(2), 14)
        A, L = commencer("Casual+cascade"); coupe(T, A, 760, lg(.36, .48, .56), .028, raie(.0), 11, lift=.25, pesanteur=.8, ecart=.009, boucle=.007, tours=2.6, pas=21, var=.08, epaule=.03)
    S = Amas(); sourcils(T, S); C = Amas(); cils(T, C); sorties = {"sourcils": S.fini(), "cils": C.fini()}
    for n, A in H.items():
        sorties[n] = A.fini()
        if lien[n].nb: sorties[n + "#lien"] = lien[n].fini()
    print("COUPES", sexe, {n: len(v["f"]) for n, v in sorties.items()})
    np.savez_compressed(TRAVAIL + "/coiffures_%s.npz" % sexe, **{n + "|" + c: a for n, v in sorties.items() for c, a in v.items()})

ouvrir()
for s in SEXES:
    if s in sys.argv: fabriquer(s)
if "textures" in sys.argv: textures()
