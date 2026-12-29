"""Couture : patrons taillés dans la forme du corps, puis tissu simulé par Blender (plis, tombé), ourlets et mercerie.
Les patrons se dessinent avec des « champs » (distance au bord, en mètres) calculés sur le corps au repos ; le tissu
est simulé en pose A (bras baissés à 35°), plus proche d'une vraie posture."""
from commun import *
from mathutils.bvhtree import BVHTree
from mathutils import Vector

GRAND = 9.0

def normales(p, f):
    n = np.zeros_like(p)
    f = np.asarray(f)
    a = np.cross(p[f[:, 2]] - p[f[:, 0]], p[f[:, 3]] - p[f[:, 1]]) if f.shape[1] == 4 else np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for k in range(f.shape[1]): np.add.at(n, f[:, k], a)
    return n / np.linalg.norm(n, axis=1, keepdims=True).clip(1e-12)

def aretes(f):
    f = np.asarray(f); e = np.concatenate([np.stack([f[:, k], f[:, (k + 1) % f.shape[1]]], 1) for k in range(f.shape[1])])
    e = e[e[:, 0] != e[:, 1]]
    return np.unique(np.sort(e, 1), axis=0)

def bords(f):
    """Lisières : liste de (indices ordonnés, fermé)."""
    f = np.asarray(f); suivant = {}
    e = set()
    for q in f:
        c = [q[i] for i in range(len(q)) if q[i] != q[i - 1]]
        for i in range(len(c)): e.add((c[i - 1], c[i]))
    for a, b in e:
        if (b, a) not in e: suivant[a] = b
    r = []
    while suivant:
        d = next(iter(suivant)); l = [d]; x = suivant.pop(d)
        while x != d and x in suivant: l.append(x); x = suivant.pop(x)
        if x != d: l.append(x)
        r.append((np.array(l), x == d))
    return [b for b in r if len(b[0]) > 3]

class Corps:
    def __init__(self, sexe):
        self.sexe = sexe; self.femme = sexe == "femmes"; self.P = Pose(sexe)
        me = bpy.data.meshes["corps_%s_1" % sexe]; self.me = me
        self.co = lire(me); f = np.empty(len(me.polygons) * 4, int); me.polygons.foreach_get("vertices", f); self.f = f.reshape(-1, 4)
        self.W = self.P.W; self.r = self.P.appliquer(self.co, self.W); self.e = aretes(self.f)
        self.n = normales(self.co, self.f); self.bvh = BVHTree.FromPolygons(self.co.tolist(), self.f.tolist())
        # Corps sans muscles saillants : base de tous les patrons.
        self.lisse = flou(self.co, self.e, 14); self.nl = normales(flou(self.co, self.e, 25), self.f)
        i = [k for k, n in enumerate(self.P.os) if n.split(".")[0] in ("UpperArm", "LowerArm", "Wrist") or n[:4] in ("Thum", "Inde", "Midd", "Ring", "Pink")]
        self.bras = self.W[:, i].sum(1)
        # Place libre devant la peau (aisselle, entrejambe) : le tissu ne peut pas y être plus épais.
        self.libre = np.full(len(self.co), .2)
        for i in range(len(self.co)):
            h = self.bvh.ray_cast(self.co[i] + self.nl[i] * .004, self.nl[i], .1)
            if h[3] is not None: self.libre[i] = h[3]
        self.libre = -flou(-self.libre, self.e, 4)
        self.tour = np.array([0, self.P.repos["Torso"][1], 0])
    def poids(self, p, tours=0, e=None, voisin=None):
        """Poids des os d'un vêtement : ceux du point de peau le plus proche, adoucis le long du tissu."""
        W = np.empty((len(p), self.W.shape[1])); 
        for i, q in enumerate(p):
            loc, _, k, _ = self.bvh.find_nearest(q); c = self.f[k]; d = 1 / (np.linalg.norm(self.co[c] - np.array(loc), axis=1) + 1e-4)
            W[i] = (self.W[c] * d[:, None]).sum(0) / d.sum()
        if tours: W = flou(W, e, tours)
        return W / W.sum(1, keepdims=True)

def tailler(C, champ, masque=None):
    """Découpe le corps là où champ >= 0. Rend (faces quads/tri, (i, j, t)) : chaque sommet = mélange de deux sommets du corps."""
    d = np.asarray(champ, float).copy(); a, b = C.e.T
    croise = (d[a] > 0) != (d[b] > 0); cible = {}
    for i, j in C.e[croise]:
        for u, v in ((i, j), (j, i)):
            t = d[u] / (d[u] - d[v])
            if abs(t) < .42 and (u not in cible or t < cible[u][1]): cible[u] = (v, t)
    I = np.arange(len(d)); J = I.copy(); T = np.zeros(len(d))
    for u, (v, t) in cible.items(): J[u] = v; T[u] = t; d[u] = 0
    I, J, T = list(I), list(J), list(T); ajout = {}; faces = []
    garde = np.nonzero((d[C.f] > 0).any(1))[0]
    for q in C.f[garde]:
        s = d[q]
        if (s >= 0).all(): faces.append(list(q)); continue
        p = []
        for k in range(4):
            u, v = q[k], q[(k + 1) % 4]
            if d[u] >= 0: p.append(u)
            if d[u] * d[v] < 0:
                c = (min(u, v), max(u, v))
                if c not in ajout: ajout[c] = len(I); I.append(c[0]); J.append(c[1]); T.append(d[c[0]] / (d[c[0]] - d[c[1]]))
                p.append(ajout[c])
        if len(p) == 5: faces += [p[:4], [p[0], p[3], p[4], p[4]]]
        elif len(p) == 4: faces.append(p)
        elif len(p) == 3: faces.append(p + [p[2]])
    f = np.array(faces); u, inv = np.unique(f, return_inverse=True)
    I, J, T = (np.array(x)[u] for x in (I, J, T))
    return inv.reshape(-1, 4), (I, J, T)

H = .75  # pose de simulation : entre la pose A (0) et les bras à l'horizontale (1), pour dégager les aisselles

def demi(C, p, W, retour=False):
    """Passage de la pose A à la pose de simulation (ou l'inverse)."""
    M = (1 - H) * np.eye(3) + H * np.einsum("vb,bij->vij", W, C.P.M); T = H * (W @ C.P.T)
    return np.linalg.solve(M, (p - T)[:, :, None])[:, :, 0] if retour else np.einsum("vij,vj->vi", M, p) + T

def mele(m, a):
    I, J, T = m; T = T[:, None] if a.ndim > 1 else T
    return a[I] * (1 - T) + a[J] * T

def simuler(C, p, f, W, pince, ample=.05, images=26, raide=10, plis=.05, sous=(), masse=.3, sol=.003, pression=0):
    """Tissu simulé posé sur le corps. pince : 0..1 par sommet (1 = tenu). ample : tissu en trop. sous : vêtements déjà posés [(p, f)]."""
    sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = images; sc.frame_set(1)
    obs = []; depart = demi(C, p, W); e = aretes(f)
    # Petites ondulations de départ : le tissu choisit où plier.
    rng = np.random.default_rng(3); b = flou(rng.normal(size=len(p)), e, 6); b /= b.std(); depart = depart + normales(depart, f) * (b * .003 * (1 - pince))[:, None]
    for k, (q, g) in enumerate([(demi(C, C.co, C.W), C.f)] + [(demi(C, q, w), g) for q, g, w in sous]):
        o = objet("obstacle%d" % k, q, nets(g)); obs.append(o)
        if len(q) > 15000: m = o.modifiers.new("d", "DECIMATE"); m.ratio = .3
        o.modifiers.new("c", "COLLISION"); o.collision.thickness_outer = sol; o.collision.cloth_friction = 12
    o = objet("tissu", depart, nets(f)); g = o.vertex_groups.new(name="pince")
    for v in np.unique(np.round(pince[pince > 0], 2)): g.add(np.nonzero(np.round(pince, 2) == v)[0].tolist(), float(v), "REPLACE")
    m = o.modifiers.new("t", "CLOTH"); s = m.settings; c = m.collision_settings
    s.quality = 7; s.mass = masse; s.tension_stiffness = s.compression_stiffness = raide; s.shear_stiffness = raide * .6; s.bending_stiffness = plis
    s.tension_damping = s.compression_damping = s.shear_damping = 8; s.bending_damping = .2; s.air_damping = 1.5
    s.vertex_group_mass = "pince"; s.pin_stiffness = 4; s.shrink_min = s.shrink_max = -ample
    if pression: s.use_pressure = True; s.uniform_pressure_force = pression
    c.distance_min = sol; c.collision_quality = 3; c.use_self_collision = False
    m.point_cache.frame_start = 1; m.point_cache.frame_end = images
    for i in range(1, images + 1): sc.frame_set(i)
    dg = bpy.context.evaluated_depsgraph_get(); r = lire(o.evaluated_get(dg).data)
    for x in obs + [o]: bpy.data.objects.remove(x)
    sc.frame_set(1)
    return demi(C, r, W, True)

def nets(f):
    return [q[:3] if q[2] == q[3] else q for q in np.asarray(f).tolist()]

def repousser(p, f, bvh, ecart, tours=3, lisse=.5, ferme=False):
    """Garde le tissu à « ecart » (m, ou un par sommet) devant une surface, puis l'adoucit."""
    e = aretes(f); ecart = np.broadcast_to(ecart, len(p)).copy()
    for k in range(tours):
        for i, q in enumerate(p):
            loc, n, _, d = bvh.find_nearest(q)
            v = Vector(q) - loc; h = v.dot(n)
            # Au bord d'un vêtement ouvert, le point le plus proche n'est pas en face : on ne pousse pas.
            if h < ecart[i] and (ferme or (d < .05 and (v - n * h).length < .0025)): p[i] = np.array(loc) + np.array(n) * ecart[i]
        if k < tours - 1: p = flou(p, e, 1, lisse)
    return p

class Piece:
    """Une surface de vêtement : points (pose A), normales, UV en mètres par coin, creux, poids, matière."""
    def __init__(self, C): self.C = C; self.s = []
    def ajouter(self, matiere, p, f, uv, W, ombre=None, n=None):
        f = np.asarray(f)
        if len(f) == 0: return
        n = normales(p, f) if n is None else n
        self.s.append(dict(m=matiere, p=np.asarray(p, float), f=f, uv=np.asarray(uv, float), W=W, n=n, tissu=False, o=np.ones(len(p)) if ombre is None else ombre))
    def tissus(self):
        return [s for s in self.s if s["tissu"]]
    def surface(self, dernieres=None):
        P, F, k = [], [], 0
        for s in self.s[-dernieres:] if dernieres else self.s:
            P.append(s["p"]); F += [[i + k for i in q] for q in nets(s["f"])]; k += len(s["p"])
        return np.concatenate(P), F, BVHTree.FromPolygons(np.concatenate(P).tolist(), F)

def uv_corps(C, r, f, robe=False):
    """UV en mètres, tissu droit fil : autour du torse, des bras et des jambes (repos)."""
    c = r[f].mean(1); g = np.sign(c[:, 0:1]) ; x = r[f][:, :, 0]; y = r[f][:, :, 1]; z = r[f][:, :, 2]
    ep = C.P.repos["UpperArm.L"]; ge = C.P.repos["UpperLeg.L"]
    def tour(a, ray, uv0):
        a = np.unwrap(a, axis=1); return a * ray
    t = np.stack([tour(np.arctan2(x, -(y - C.tour[1])), .155, 0), z], -1)
    b = np.stack([tour(np.arctan2(y - ep[1], z - ep[2]), .055, 0), np.abs(x)], -1)
    j = np.stack([tour(np.arctan2((x * g - ge[0]), -(y - ge[1])), .078, 0), z], -1)
    bras = (np.abs(c[:, 0]) > ep[0] + .012) & (c[:, 2] > 1.2); jambe = (c[:, 2] < C.P.repos["Hips"][2] - .03) & (not robe)
    return np.where(bras[:, None, None], b, np.where(jambe[:, None, None], j, t))

def ombres(p, n, bvhs, portee=.12, nb=28, graine=1):
    """Creux : part du ciel cachée autour de chaque point."""
    rng = np.random.default_rng(graine); d = rng.normal(size=(nb, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); r = np.empty(len(p))
    for i in range(len(p)):
        v = d * np.sign(d @ n[i])[:, None]; o = p[i] + n[i] * .002; h = 0.
        for q in v:
            t = min([x[3] for x in (b.ray_cast(o, q, portee) for b in bvhs) if x[3] is not None], default=portee)
            h += (1 - t / portee) * 1.0
        r[i] = 1 - h / nb
    return np.clip(r, .25, 1)

def lisiere(pc, k, matiere, large=.014, ep=.0022, sort=.0019, seulement=None):
    """Ourlet rapporté le long des lisières de la surface k : une bande cousue, repliée vers l'intérieur."""
    s = pc.s[k]; p, n, f = s["p"], s["n"], s["f"]
    e = aretes(f); arr = {}
    for a, b in e: arr.setdefault(a, []).append(b); arr.setdefault(b, []).append(a)
    tissu = BVHTree.FromPolygons(p.tolist(), nets(f))
    for b, ferme in bords(f):
        if seulement and not seulement(p[b]): continue
        q = p[b]; q = flouligne(q, ferme, 2); nn = flouligne(n[b], ferme, 3); nn /= np.linalg.norm(nn, axis=1, keepdims=True).clip(1e-9)
        t = np.roll(q, -1, 0) - np.roll(q, 1, 0)
        if not ferme: t[0] = q[1] - q[0]; t[-1] = q[-1] - q[-2]
        t /= np.linalg.norm(t, axis=1, keepdims=True).clip(1e-9)
        dedans = np.cross(nn, t); dedans /= np.linalg.norm(dedans, axis=1, keepdims=True).clip(1e-9)
        prof = [(large, sort * .2), (large - .002, sort + .0012), (.002, sort + .0012), (-.001, sort * .3), (-.0005, -ep), (large * .9, -ep - .001)]
        R = [q + dedans * a + nn * h for a, h in prof]
        # La bande suit la courbe du tissu : jamais dedans, même sur un long manteau évasé.
        for i in (0, 1, 2):
            for j in range(len(q)):
                c, m, _, d = tissu.find_nearest(R[i][j], .03)
                if c is not None:
                    m = m if m @ Vector(nn[j]) > 0 else -m; R[i][j] = np.array(c) + np.array(m) * prof[i][1]
            R[i] = flouligne(R[i], ferme, 1)
        anneau(pc, matiere, R, ferme, s["W"][b], .8)

def flouligne(q, ferme, tours):
    q = q.copy()
    for _ in range(tours):
        m = (np.roll(q, 1, 0) + np.roll(q, -1, 0)) / 2
        if not ferme: m[0], m[-1] = q[0], q[-1]
        q += (m - q) * .5
    return q

def anneau(pc, matiere, rangs, ferme, W, ombre=1., inverse=False):
    """Relie des rangées de points parallèles (galon, ceinture, ourlet…)."""
    R = np.array(rangs); k, m = R.shape[:2]; long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(R[k // 2], axis=0), axis=1))])
    if ferme: R = np.concatenate([R, R[:, :1]], 1); W = np.concatenate([W, W[:1]]); long = np.append(long, long[-1] + np.linalg.norm(R[k // 2, -1] - R[k // 2, -2])); m += 1
    haut = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(R, axis=0), axis=2).mean(1))])
    i, j = np.meshgrid(np.arange(k - 1), np.arange(m - 1), indexing="ij"); i, j = i.ravel(), j.ravel()
    f = np.stack([i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j], 1)
    if inverse: f = f[:, ::-1]
    uv = np.stack([np.tile(long, k), np.repeat(haut, m)], 1)
    P = R.reshape(-1, 3); n = normales(P, f)
    if ferme:
        N = n.reshape(k, m, 3); x = N[:, 0] + N[:, -1]; N[:, 0] = N[:, -1] = x / np.linalg.norm(x, axis=1, keepdims=True).clip(1e-9); n = N.reshape(-1, 3)
    o = np.full(len(P), ombre) if np.isscalar(ombre) else np.repeat(ombre, m)
    pc.ajouter(matiere, P, f, uv[f], np.tile(W, (k, 1)), o, n)

def ruban(pc, matiere, chemin, large, ep=.003, sort=.001, ferme=False, bvh=None, bombe=.0, pas=.012, ombre=1., W=None, bord=True):
    """Bande posée sur la surface (ceinture, baudrier, galon, couture). chemin : points approximatifs."""
    q = np.asarray(chemin, float); bvh = bvh or pc.surface()[2]
    if ferme: q = np.concatenate([q, q[:1]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); m = max(4, int(s[-1] / pas)); x = np.linspace(0, s[-1], m, endpoint=not ferme)
    q = np.stack([np.interp(x, s, q[:, c]) for c in range(3)], 1); n = np.empty_like(q)
    for i in range(len(q)):
        l, v, _, _ = bvh.find_nearest(q[i]); n[i] = v; q[i] = l
    q = flouligne(q, ferme, 3); n = flouligne(n, ferme, 6); n /= np.linalg.norm(n, axis=1, keepdims=True)
    t = np.roll(q, -1, 0) - np.roll(q, 1, 0)
    if not ferme: t[0] = q[1] - q[0]; t[-1] = q[-1] - q[-2]
    t /= np.linalg.norm(t, axis=1, keepdims=True); c = np.cross(n, t); h = large / 2
    # Chaque bord suit la surface, sans y entrer.
    def pose(a):
        r = q + c * a
        for i in range(len(r)):
            l, v, _, _ = bvh.find_nearest(r[i]); d = (Vector(r[i]) - l).dot(v)
            if d < .0005: r[i] += n[i] * (.0005 - d)
        return flouligne(r, ferme, 2)
    A, M, B = pose(-h), pose(0), pose(h); M = np.maximum(0, ((A + B) / 2 - M) @ np.eye(3)) * 0 + M
    e = ep + sort; b = ep * .35
    r = [A - n * .002, A + n * (e - b), A + c * b + n * e, M + n * (e + bombe), B - c * b + n * e, B + n * (e - b), B - n * .002]
    W = pc.C.poids(q, 2, np.stack([np.arange(len(q) - 1), np.arange(1, len(q))], 1)) if W is None else np.tile(W, (len(q), 1))
    anneau(pc, matiere, r, ferme, W, np.array([.55, .8, 1, 1, 1, .8, .55]) * ombre, inverse=False)
    return q, n

def bloc(pc, matiere, profil, centre, n, haut, W=None, ombre=1., echelle=(1, 1), cotes=10):
    """Petit objet tourné (bouton, rivet, boucle) : profil [(rayon, hauteur)], posé sur la normale n."""
    n = np.asarray(n) / np.linalg.norm(n); x = np.cross(haut, n); x /= np.linalg.norm(x); y = np.cross(n, x); a = np.arange(cotes) * 2 * np.pi / cotes
    r = [np.asarray(centre) + (np.cos(a)[:, None] * x * echelle[0] + np.sin(a)[:, None] * y * echelle[1]) * q + n * h for q, h in profil]
    W = pc.C.poids(np.array([centre])) if W is None else W
    anneau(pc, matiere, r, True, np.tile(W, (cotes, 1)), ombre)

def cadre(pc, matiere, centre, n, haut, l, h, e=.004, ep=.003):
    """Boucle rectangulaire de ceinture, avec son ardillon."""
    n = np.asarray(n) / np.linalg.norm(n); x = np.cross(haut, n); x /= np.linalg.norm(x); y = np.cross(n, x); W = pc.C.poids(np.array([centre])); a = np.arange(28) * 2 * np.pi / 28
    k = (np.abs(np.cos(a)) ** 5 + np.abs(np.sin(a)) ** 5) ** (-1 / 5); c = np.cos(a) * k; s = np.sin(a) * k
    def tour(d, z): return centre + np.outer(c * (l / 2 + d), x) + np.outer(s * (h / 2 + d), y) + n * z
    anneau(pc, matiere, [tour(0, 0), tour(0, ep), tour(-e * .3, ep * 1.5), tour(-e * .7, ep * 1.5), tour(-e, ep), tour(-e, 0)], True, np.tile(W, (28, 1)))
    b = [centre + x * (l / 2 - .002) * u + n * (ep * 1.6) for u in (1, .3, -.4, -1)]
    a = np.arange(6) * np.pi / 3; r = [[q + y * np.cos(t) * .0016 + n * np.sin(t) * .0016 for q in b] for t in a] ; r.append(r[0])
    anneau(pc, matiere, r, False, np.tile(W, (4, 1)))

def prolonger(C, p, r, f, depuis, bas, evase):
    """Rallonge le bas d'un vêtement coupé à la hauteur « depuis » : jupe, basque, pan de manteau."""
    lot = []
    for b, _ in bords(f):
        k = r[b][:, 2] < depuis + .006
        if k.sum() > 20: lot.append((b, k))
    b, k = max(lot, key=lambda x: x[1].sum()); ferme = k.all()
    if not ferme:
        d = np.nonzero(k & ~np.roll(k, 1))[0]; long = [next(j for j in range(1, len(k) + 1) if not k[(i + j) % len(k)]) for i in d]; i = d[int(np.argmax(long))]
        b = b[(i + np.arange(max(long))) % len(k)]
    q = p[b]; c = np.array([0, -.035]); d = q[:, :2] - c; ray = np.linalg.norm(d, axis=1); d /= ray[:, None]; bas = np.asarray(bas(d) if callable(bas) else np.full(len(d), bas)); n = max(2, int((depuis - bas.min()) / .0135))
    # Le bas s'arrondit : les creux du corps disparaissent en descendant.
    rond = flouligne(ray[:, None], ferme, 60)[:, 0]; P = [p]; F = [f]; prec = b; k0 = len(p); m = len(b)
    for i in range(1, n + 1):
        t = i / n; e = evase(t, d) if callable(evase) else evase * t
        r = ray * (1 - min(1, t * 2)) + np.maximum(ray, rond) * min(1, t * 2) + e
        z = q[:, 2] * (1 - t) + bas * t; P.append(np.concatenate([c + d * r[:, None], z[:, None]], 1)); ici = np.arange(m) + k0 + (i - 1) * m
        a = np.arange(m if ferme else m - 1); s = (a + 1) % m; F.append(np.stack([prec[s], prec[a], ici[a], ici[s]], 1)); prec = ici
    return np.concatenate(P), np.concatenate(F)

def rabat(pc, k, matiere, choix, large, ep=.004, leve=.006, ombre=1.):
    """Col ou revers : la lisière choisie se replie sur le vêtement. large : largeur par point du bord (fonction)."""
    s = pc.s[k]; bvh = BVHTree.FromPolygons(s["p"].tolist(), nets(s["f"]))
    for b, ferme in bords(s["f"]):
        q0 = s["p"][b]; c = choix(s["r"][b])
        if c.sum() < 6: continue
        if not c.all():
            d = np.nonzero(c & ~np.roll(c, 1))[0]; long = [next(j for j in range(1, len(c) + 1) if not c[(i + j) % len(c)]) for i in d]; i = d[int(np.argmax(long))]; b = b[(i + np.arange(max(long))) % len(c)]; ferme = False
        q = flouligne(s["p"][b], ferme, 3); n = flouligne(s["n"][b], ferme, 5); n /= np.linalg.norm(n, axis=1, keepdims=True)
        t = np.roll(q, -1, 0) - np.roll(q, 1, 0)
        if not ferme: t[0] = q[1] - q[0]; t[-1] = q[-1] - q[-2]
        t /= np.linalg.norm(t, axis=1, keepdims=True).clip(1e-9); g = np.cross(n, t); g = flouligne(g, ferme, 4); g /= np.linalg.norm(g, axis=1, keepdims=True)
        l = flouligne(np.asarray(large(s["r"][b], np.linspace(0, 1, len(b))), float)[:, None], ferme, 4)
        def sur(a, h):
            x = q + g * l * a; y = x.copy()
            for i in range(len(x)):
                o, v, _, _ = bvh.find_nearest(x[i]); y[i] = np.array(o) + np.array(v) * h
            return flouligne(y, ferme, 2)
        r = [q - n * .002, q + n * leve * .6 - g * .002, sur(.12, leve + .003), sur(.4, leve + ep * .5), sur(.7, leve), sur(1, leve * .75), sur(1, .001)]
        anneau(pc, matiere, r, ferme, s["W"][b], np.array([.5, .9, 1, 1, 1, 1, .5]) * ombre)
        x = pc.s[-1]; m = len(r[0]) + ferme
        if (x["n"][m * 3 + m // 2] @ n[len(n) // 2]) < 0: x["f"] = x["f"][:, ::-1]; x["uv"] = x["uv"][:, ::-1]; x["n"] = -x["n"]

def evaser(pc, k, matiere, choix, long, evase, axe=None, galon=None, h=.012):
    """Haut de botte ou manchette rabattus : un anneau qui s'écarte. axe(centre) = sens du repli."""
    s = pc.s[k]
    for b, _ in bords(s["f"]):
        if not choix(s["r"][b]).all(): continue
        q = flouligne(s["p"][b], True, 6); c = q.mean(0); Z = -(np.array([0, 0, -1.]) if axe is None else axe(c)); d = q - c; d -= np.outer(d @ Z, Z); d /= np.linalg.norm(d, axis=1, keepdims=True)
        o = 1 + .22 * np.sin(np.arange(len(q)) / len(q) * 2 * np.pi * 3)[:, None]; W = np.tile(s["W"][b].mean(0), (len(b), 1)) * .6 + s["W"][b] * .4
        f = lambda t: (.010 + evase * t * (1 + (o - 1) * t))
        r = [q - d * .003 - Z * .006, q + d * .002 + Z * .005, q + d * .008 + Z * .004] + [q + d * f(t) - Z * long * t for t in (.2, .45, .7, .92, 1)] + [q + d * (f(1) - .004) - Z * long, q + d * (f(.5) - .005) - Z * long * .5]
        anneau(pc, matiere, r, True, W, np.array([.6, 1, 1, 1, 1, 1, 1, 1, .6, .4]))
        def sens():
            x = pc.s[-1]; m = len(b) + 1
            if (x["n"][m * 2 + 5] @ d[5]) < 0: x["f"] = x["f"][:, ::-1]; x["uv"] = x["uv"][:, ::-1]; x["n"] = -x["n"]
        sens()
        if galon:
            a = [1 - h / long * .3, 1 - h / long * .3, 1 - h / long * 1.3, 1 - h / long * 1.3]; e = [0, .0018, .0018, 0]
            anneau(pc, galon, [q + d * (f(t) + z) - Z * long * t for t, z in zip(a[::-1], e)], True, W); sens()

def rentrer(s, f, bvh, ecart=.004, portee=.045):
    """Le vêtement de dessous ne traverse pas celui de dessus."""
    p = s["p"]
    for i in range(len(p)):
        l, n, _, _ = bvh.find_nearest(p[i], portee)
        if l is None: continue
        d = p[i] - np.array(l); n = np.array(n); h = d @ n
        if h > -ecart and np.linalg.norm(d - n * h) < .002: p[i] = np.array(l) - n * ecart
    s["p"] = flou(p, aretes(f), 1, .2); s["n"] = normales(s["p"], f)
