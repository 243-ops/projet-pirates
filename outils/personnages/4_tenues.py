"""Étape 4 : toutes les tenues (chemises, gilets, manteaux, pantalons, jupes, bottes…).
blender -b -P 4_tenues.py -- hommes [Tenue_Partie …]   -> $TRAVAIL/tenues/<sexe>_<Tenue>_<Partie>.npz"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from couture import *
import time
inter = lambda x, *c: np.interp(x, *zip(*c))

class Atelier:
    def __init__(self, sexe):
        ouvrir(); self.C = C = Corps(sexe); self.f = C.femme; r = C.r
        self.x = np.abs(r[:, 0]); self.z = r[:, 2]; self.y = r[:, 1]; self.b = C.bras
        self.hanche = C.P.repos["Hips"][2]; self.genou = C.P.repos["LowerLeg.L"][2]; self.epaule = C.P.repos["UpperArm.L"][2]
        self.cou = 1.505 if not self.f else 1.512
        self.main = C.P.repos["Wrist.L"][0]; self.entre = .845 if not self.f else .80
        self.taille = 1.03 if not self.f else 1.045
        self.fz = self.z[C.f].mean(1); self.fb = self.b[C.f].mean(1)
    # --- Champs --------------------------------------------------------------
    def tronc(self, bas, manche, col=.035, v=0., vl=.05, dechire=0, dos=.0, epaule=None):
        """Zone d'un haut : bas (z), manche (|x| de fin ; None = sans), col (écart au cou), v = profondeur de l'encolure en V."""
        C = self.C; x, z, y = self.x, self.z, self.y; axe = C.P.repos["Neck"]
        d = z - bas
        if manche is None: d = np.minimum(d, np.where(z > 1.2, (epaule or (.178 if not self.f else .158)) - x, GRAND))
        else: d = np.minimum(d, np.where((self.b > .3) & (z > 1.2), manche - x, GRAND))
        haut = self.cou - col * .55 + rampe(y, -.09, .02) * .03
        # Encolure : cercle autour du cou, plus le V devant.
        rayon = np.hypot(C.r[:, 0], (y - axe[1] - .0) * .85); d = np.minimum(d, np.maximum(haut - z, np.where(z < 1.56, rayon - .062 - col, -1)))
        if v: d = np.where((y < axe[1] - .02) & (z < 1.62), np.minimum(d, np.maximum(x - vl * np.clip((z - (haut - v)) / v, 0, 1.6), (haut - v) - z)), d)
        if dechire:
            q = C.r; b = sum(np.sin(q @ k + i) for i, k in enumerate(np.random.default_rng(dechire).normal(0, 95, (5, 3)))) * .0055
            d = np.where(d < .06, d + b - .01, d)
        return d
    def bassin(self, bas, haut=1.055, dechire=0):
        d = np.minimum(self.z - bas, haut - self.z); d = np.where((self.b > .2) | (self.z > 1.2), -1, d)
        if dechire:
            q = self.C.r; b = sum(np.sin(q @ k + i) for i, k in enumerate(np.random.default_rng(dechire).normal(0, 80, (5, 3)))) * .008
            d = np.where(self.z < bas + .08, d + b - .015, d)
        return d
    # --- Pièces simulées -----------------------------------------------------
    def coudre(self, pc, matiere, champ, sol, ample=.05, pince=None, images=24, ourlet=True, plis=.05, sous=(), pression=0, adouci=8, tours=5, mat_ourlet=None, large=.014, simule=True, long=None, seulement=None, ecart=.0035):
        C = self.C; f, m = tailler(C, champ); r = mele(m, C.r); base = mele(m, C.co); nl = mele(m, C.nl); W = C.poids(base, 4, aretes(f)); e = aretes(f); tenu = np.where(r[:, 2] > 1.12, rampe(mele(m, np.clip(champ, -1, 1)[:, None])[:, 0], .05, 0) * (np.abs(r[:, 0]) < .16), 0)
        s = sol(r) if callable(sol) else np.full(len(r), sol); s = np.minimum(s, .004 + mele(m, C.libre) * .3); p = mele(m, C.lisse) + nl * s[:, None]
        p = repousser(p, f, C.bvh, s * .8, 3, ferme=True)
        robe = long is not None
        if robe: p, f = prolonger(C, p, r, f, *long); e = aretes(f); W = C.poids(p, 0); W[:len(r)] = mele(m, C.W); W = flou(W, e, 6); r = C.P.appliquer(p, W)
        for q, g, b, _ in sous: p = repousser(p, f, b, .003, 2)
        if simule:
            t = np.clip(pince(r), 0, 1) if pince else np.zeros(len(r)); t[:len(tenu)] = np.maximum(t[:len(tenu)], tenu * .85)
            p = simuler(C, p, f, W, t, ample, images, plis=plis, sous=[(q, g, w) for q, g, _, w in sous], pression=pression)
            p = flou(p, e, 1, .35)
            p = repousser(p, f, C.bvh, ecart(r) if callable(ecart) else ecart, 3, .25, ferme=True)
            for q, g, b, _ in sous: p = repousser(p, f, b, .002, 2, .25)
        W = C.poids(p, tours + 8 * robe, e); uv = uv_corps(C, r, f, robe); pc.ajouter(matiere, p, f, uv, W); k = len(pc.s) - 1; pc.s[k]["r"] = r; pc.s[k]["tissu"] = True
        if ourlet: lisiere(pc, k, mat_ourlet or matiere, large, seulement=seulement)
        return k
    def tour(self, pc, z, sol=.0, nb=72, y0=None, tranche=.012, de=None, penche=0.):
        """Contour horizontal des vêtements déjà cousus, à la hauteur z (tendu comme une ceinture)."""
        P = np.concatenate([s["p"] for s in (pc.s if de is None else [pc.s[i] for i in de])]); W0 = self.C
        a = np.linspace(0, 2 * np.pi, nb, endpoint=False); c = np.array([0, -.04]); zz = z + penche * np.cos(a)
        r = np.zeros(nb)
        q = P[(abs(P[:, 2] - z) < tranche + abs(penche)) & (abs(P[:, 0]) < .24)]; t = np.arctan2(q[:, 0], -(q[:, 1] - c[1])); d = np.hypot(q[:, 0], q[:, 1] - c[1])
        for i in range(nb):
            k = np.cos(t - a[i]) > .985; k &= abs(q[:, 2] - zz[i]) < tranche
            r[i] = d[k].max() if k.any() else np.nan
        r = np.where(np.isnan(r), np.nanmean(r), r); pts = np.stack([np.sin(a) * r, c[1] - np.cos(a) * r], 1)
        # Enveloppe convexe adoucie : une ceinture ne rentre pas dans les creux.
        for i in range(nb): r[i] = max(r[i], (pts @ [np.sin(a[i]), -np.cos(a[i])] - c[1] * -np.cos(a[i])).max() * .985)
        r = flouligne(r[:, None], True, 4)[:, 0] + sol
        return np.stack([np.sin(a) * r, c[1] - np.cos(a) * r, zz], 1), a
    def ceinture(self, pc, z, h=.045, matiere="Cuir_Noir", boucle="Gold", sol=.003, ep=.004, penche=0., passant=True):
        C = self.C; q, a = self.tour(pc, z, sol, penche=penche); n = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); W = C.poids(q, 6, np.stack([np.arange(72), np.roll(np.arange(72), -1)], 1))
        Z = np.array([0, 0, 1.])
        anneau(pc, matiere, [q + Z * (h / 2) - n * .006, q + Z * (h / 2) + n * ep * .5, q + Z * (h / 2 - .003) + n * ep, q + n * (ep + .0006), q - Z * (h / 2 - .003) + n * ep, q - Z * (h / 2) + n * ep * .5, q - Z * (h / 2) - n * .006], True, W, np.array([.5, .8, 1, 1, 1, .8, .5]), inverse=True)
        if boucle: cadre(pc, boucle, q[0] + n[0] * (ep + .0005), n[0], (0, 0, 1), h * 1.15, h * 1.25)
        if passant:
            for i in (9, 63): b = q[i] + n[i] * (ep + .001); cadre(pc, matiere, b, n[i], (0, 0, 1), .012, h * 1.06, .004, .002)
        return q, n
    def boutons(self, pc, pts, matiere="Gold", r=.0075):
        b = pc.surface()[2]
        for p in pts:
            l, n, _, _ = b.find_nearest(p); bloc(pc, matiere, [(r, -.001), (r, .0025), (r * .8, .0038), (r * .4, .0032), (0.0001, .003)], np.array(l), np.array(n), (0, 0, 1), cotes=12)
    def devant(self, pc, z0, z1, nb, x=0.):
        """Points sur le devant du vêtement, de haut en bas."""
        b = pc.surface()[2]; r = []
        for z in np.linspace(z0, z1, nb):
            h = b.ray_cast((x, -1, z), (0, 1, 0))
            if h[0] is not None: r.append(np.array(h[0]))
        return np.array(r)
    # --- Bottes et souliers --------------------------------------------------
    def botte(self, pc, matiere, haut, sol=.012, semelle="Cuir_Semelle", talon=.0, revers=None, ouvert=None, tige=.016, voxel=.0065):
        """Tige + pied d'un seul cuir : le pied nu gonflé est refondu (les orteils se soudent), lissé puis coupé."""
        C = self.C; z = self.z
        for g in (1, -1):
            d = np.minimum(haut + .05 - z, np.where(C.r[:, 0] * g > 0, 1, -1)); f, m = tailler(C, np.where(self.z > .8, -1, d)); p = mele(m, C.lisse * .5 + C.co * .5); n = normales(p, f); r = mele(m, C.r)
            pied = rampe(r[:, 2], .13, .06); p = p + n * (sol * pied + (tige + rampe(r[:, 2], .1, .3) * .004) * (1 - pied))[:, None]
            # Cheville à peine marquée : le cuir ne la serre pas.
            o = objet("botte", p, nets(f)); bm = o.modifiers.new("b", "SOLIDIFY"); bm.thickness = -.004; bm.offset = 1
            o.modifiers.remove(bm); import bmesh; b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary], sides=0); b.to_mesh(o.data); b.free()
            x = o.modifiers.new("r", "REMESH"); x.mode = "VOXEL"; x.voxel_size = voxel; x.use_smooth_shade = True
            me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); q = lire(me); F = np.array([list(k.vertices) + ([k.vertices[2]] if len(k.vertices) == 3 else []) for k in me.polygons]); bpy.data.objects.remove(o)
            e = aretes(F); q = flou(q, e, 18, .6); z0 = z[(C.r[:, 0] * g > 0)].min()
            q = repousser(q, F, C.bvh, .004, 3, .5, ferme=True); q = flou(q, e, 2)
            # Plis de marche à la cheville et au cou-de-pied.
            nn = normales(q, F); k = np.exp(-((q[:, 2] - .115) / .055) ** 2); q += nn * (k * .0035 * np.sin(q[:, 2] * 210 + 2.2 * np.sin(q[:, 0] * 60) + q[:, 1] * 60))[:, None]
            if haut > .25: k = rampe(q[:, 2], .12, .2) * rampe(q[:, 2], haut, haut - .1); q += nn * (k * .003 * np.sin(q[:, 2] * 75 + 3 * np.sin(np.arctan2(q[:, 0] - g * .1, q[:, 1]) * 1.0 + g)))[:, None]
            # Dessous plat, puis coupe du haut.
            q[:, 2] = np.maximum(q[:, 2], z0 - .002)
            champ = haut - q[:, 2] if ouvert is None else ouvert(q, haut)
            D = type("D", (), {})(); D.f = F; D.e = e; F2, m2 = tailler(D, champ); q = mele(m2, q); e = aretes(F2); W = C.poids(q, 5, e)
            ct = np.array([C.co[(z < .3) & (z > .2) & (C.r[:, 0] * g > 0)][:, k].mean() for k in (0, 1)]); X = q[F2]
            an = np.unwrap(np.arctan2(X[:, :, 0] - ct[0], -(X[:, :, 1] - ct[1])), axis=1) * .065; bas = X[:, :, 2].mean(1) < .1
            uv = np.where(bas[:, None, None], X[:, :, :2], np.stack([an, X[:, :, 2]], -1)); pc.ajouter(matiere, q, F2, uv, W); k = len(pc.s) - 1
            lisiere(pc, k, matiere, .012, .003)
            # Semelle : le contour du pied, débordant, avec un talon.
            c = q[(q[:, 2] < z0 + .03)]; o0 = np.array([c[:, 0].mean(), c[:, 1].mean()]); a = np.linspace(0, 2 * np.pi, 56, endpoint=False); u = np.stack([np.cos(a), np.sin(a)], 1)
            L = (c[:, 1].max() - c[:, 1].min()) / 2; l = (c[:, 0].max() - c[:, 0].min()) / 2
            # Contour exact par rayons depuis l'axe du pied.
            bv = BVHTree.FromPolygons(q.tolist(), nets(F2)); ligne = []
            for y in np.linspace(c[:, 1].min() + .004, c[:, 1].max() - .004, 26):
                t = c[abs(c[:, 1] - y) < .009]; ligne.append((y, t[:, 0].min(), t[:, 0].max()))
            ligne = np.array(ligne); ct = np.concatenate([np.stack([ligne[:, 2], ligne[:, 0]], 1), np.stack([ligne[::-1, 1], ligne[::-1, 0]], 1)]); ct = flouligne(ct, True, 2)
            nx = np.roll(ct, -1, 0) - np.roll(ct, 1, 0); nx = np.stack([nx[:, 1], -nx[:, 0]], 1); nx /= np.linalg.norm(nx, axis=1, keepdims=True)
            if ((ct - ct.mean(0)) * nx).sum() < 0: nx = -nx
            def rg(d, h): return np.concatenate([ct + nx * d, np.full((len(ct), 1), h)], 1)
            y = ct[:, 1]; t = rampe(y, np.percentile(y, 72), np.percentile(y, 78)); bas = z0 - .004 - talon * t
            r = [rg(-.004, z0 + .016), rg(.0035, z0 + .016), rg(.0045, z0 + .012), np.concatenate([ct + nx * .0045, bas[:, None]], 1), np.concatenate([ct + nx * .001, bas[:, None] - .001], 1), np.concatenate([ct * 0 + ct.mean(0) + (ct - ct.mean(0)) * [.02, 1], bas[:, None] - .001], 1)]
            anneau(pc, semelle, r, True, C.poids(r[1], 2, np.stack([np.arange(len(ct)), np.roll(np.arange(len(ct)), -1)], 1)), np.array([.6, 1, 1, .9, .7, .5]))
            if ((np.cross(r[1][1] - r[1][0], r[2][0] - r[1][0])) @ np.append(nx[0], 0)) < 0: s = pc.s[-1]; s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = normales(s["p"], s["f"])
            pc.s[k]['r'] = q
            if revers: evaser(pc, k, revers[2] if len(revers) > 2 else matiere, lambda r: r[:, 2] > haut - .02, *revers[:2], galon=revers[3] if len(revers) > 3 else None)
    # --- Peau laissée visible ------------------------------------------------
    def nu(self, pc, champ, zone=None, marge=.045):
        """Peau visible : là où le vêtement (champ) ne couvre pas, dans la zone donnée (masque de sommets)."""
        C = self.C; k = (np.asarray(champ) < marge)[C.f].any(1)
        pc.peau = np.nonzero(k if zone is None else k & zone)[0]
    def buste(self): return (self.fz > 1.03) | (self.fb > .3)
    def jambes(self): return (self.fz > .085) & (self.fz < 1.0) & (self.fb < .3)
    def finir(self, pc, nom, haut=False):
        b = pc.s; P, F, k = [self.C.co], self.C.f.tolist(), len(self.C.co)
        for s in b: P.append(s["p"]); F += [[i + k for i in q] for q in nets(s["f"])]; k += len(s["p"])
        bv = [BVHTree.FromPolygons(np.concatenate(P).tolist(), F)]
        d = {}
        for i, s in enumerate(pc.s):
            s["o"] = s["o"] * ombres(s["p"], s["n"], bv)
            M = self.C.P; n = np.einsum("vb,bij,vj->vi", s["W"], M.M, s["n"]); n /= np.linalg.norm(n, axis=1, keepdims=True)
            q4 = np.argsort(-s["W"], 1)[:, :4]; w = np.take_along_axis(s["W"], q4, 1)
            for c, v in dict(a=s["p"], p=M.appliquer(s["p"], s["W"]), n=n, f=s["f"], uv=s["uv"], o=s["o"], j=q4, w=w / w.sum(1, keepdims=True)).items(): d["%d|%s|%s" % (i, s["m"], c)] = np.asarray(v, np.int32 if c in "fj" else np.float32)
        if hasattr(pc, "peau"):
            d["peau"] = pc.peau; v = np.unique(self.C.f[pc.peau]); o = np.ones(len(self.C.co), np.float32); o[v] = ombres(self.C.co[v], self.C.n[v], bv, .08); d["ombre"] = o
        os.makedirs(TRAVAIL + "/tenues", exist_ok=True); np.savez(TRAVAIL + "/tenues/%s_%s.npz" % (self.C.sexe, nom), **d)
        print("PIECE", self.C.sexe, nom, "faces", sum(len(s["f"]) for s in pc.s), flush=True)
    # --- Mercerie ------------------------------------------------------------
    def echarpe(self, pc, matiere, large, centre=(0, -.03, 1.22), penche=52, cote=1, boucle="Gold", **k):
        """Baudrier : d'une épaule à la hanche opposée, posé sur le dernier vêtement."""
        b = pc.surface()[2]; t = np.radians(penche); F = np.array([0, -1., 0]); u = np.array([np.cos(t) * cote, 0, np.sin(t)]); N = np.cross(F, u); a = np.linspace(0, 2 * np.pi, 96, endpoint=False)
        D = np.outer(np.cos(a), F) + np.outer(np.sin(a), u); L = []
        for l in (-1, 0, 1):
            o = np.array(centre) + N * l * large / 2; r = np.full(96, np.nan)
            for i in range(96):
                h = b.ray_cast(o + D[i] * .5, -D[i], .5)
                if h[0] is not None: r[i] = np.linalg.norm(np.array(h[0]) - o)
            r = np.where(np.isnan(r), np.nanmean(r), r); q = np.stack([np.cos(a), np.sin(a)], 1) * r[:, None]
            # Tendu : la sangle passe par-dessus les creux.
            for i in range(96): r[i] = max(r[i], (q @ [np.cos(a[i]), np.sin(a[i])]).max() * .985)
            l_ = ((flouligne(o + D * r[:, None], True, 5) - o) * D).sum(1); L.append(o + D * (np.maximum(l_, r) + .003)[:, None])
        A_, M_, B_ = L; W = self.C.poids(M_, 8, np.stack([np.arange(96), np.roll(np.arange(96), -1)], 1)); M_ = np.maximum(((M_ - centre) * D).sum(1), (((A_ + B_) / 2 - centre) * D).sum(1))[:, None] * D + centre
        x = lambda s: M_ * (1 - abs(s)) + (A_ if s < 0 else B_) * abs(s)
        k = len(pc.s); anneau(pc, matiere, [A_ - D * .006, A_ + D * .002, x(-.9) + D * .004, M_ + D * .0046, x(.9) + D * .004, B_ + D * .002, B_ - D * .006], True, W, np.array([.5, .8, 1, 1, 1, .8, .5])); s = pc.s[k]
        if s["n"][97 * 3 + 5] @ D[5] < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
        if boucle: i = 6; n = np.cross(M_[i + 1] - M_[i - 1], B_[i] - A_[i]); n = n / np.linalg.norm(n); n = n if n @ D[i] > 0 else -n; cadre(pc, boucle, M_[i] + n * .006, n, B_[i] - A_[i], large * 1.2, large * .85)
    def lacer(self, pc, matiere, z0, z1, ecart, nb, r=.0022, oeillets=None):
        """Lacets croisés sur le devant."""
        b = pc.surface()[2]; bc = self.C.bvh; pts = []
        for z in np.linspace(z0, z1, nb):
            for g in (-1, 1):
                x = (ecart(z) if callable(ecart) else ecart) * g; h = b.ray_cast((x, -1, z), (0, 1, 0)); h = h if h[0] is not None else bc.ray_cast((x, -1, z), (0, 1, 0)); pts.append((np.array(h[0]), np.array(h[1])))
        for i in range(nb - 1):
            for u, v in ((2 * i, 2 * i + 3), (2 * i + 1, 2 * i + 2)):
                p, q = pts[u][0], pts[v][0]; m = (pts[u][1] + pts[v][1]) / 2; x = np.linspace(0, 1, 6)[:, None]; l = p * (1 - x) + q * x + m * (.003 + .003 * np.sin(x * np.pi)); d = (q - p) / np.linalg.norm(q - p); c = np.cross(d, m)
                a = np.arange(6) * np.pi / 3; R = [l + c * np.cos(k) * r + m * np.sin(k) * r for k in a]; R.append(R[0]); anneau(pc, matiere, R, False, np.tile(self.C.poids((p[None] + q[None]) / 2), (6, 1)))
        if oeillets:
            for p, n in pts: bloc(pc, oeillets, [(.0055, 0), (.005, .002), (.0028, .002), (.0025, 0)], p, n, (0, 0, 1), cotes=8)
    def cordon(self, pc, z, matiere="Corde", r=.006, sol=.002, noeud=True):
        """Corde nouée à la taille : deux brins torsadés."""
        q, a = self.tour(pc, z, sol, nb=150); n = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); W = self.C.poids(q, 6, np.stack([np.arange(150), np.roll(np.arange(150), -1)], 1)); Z = np.array([0, 0, 1.])
        for brin in (0, np.pi):
            t = a * 26 + brin; c = q + n * (r + np.cos(t) * r * .55)[:, None] + Z * (np.sin(t) * r * .55)[:, None]
            R = [c + n * np.cos(k) * r * .62 + Z * np.sin(k) * r * .62 for k in np.arange(6) * np.pi / 3]; R.append(R[0]); anneau(pc, matiere, R[::-1], True, W)
        if noeud:
            w = W[0:1]
            for dx, l in ((-.012, .13), (.016, .10)):
                x = np.linspace(0, 1, 10)[:, None]; c = q[0] + n[0] * .012 + np.array([dx, 0, 0]) * x * 1.6 - Z * l * x - np.array([0, 1, 0]) * .008 * np.sin(x * 3)
                R = [c + np.array([np.cos(k), -np.sin(k), 0]) * r * (.8 + .5 * (x > .9)) for k in np.arange(6) * np.pi / 3]; R.append(R[0]); anneau(pc, matiere, R[::-1], False, np.tile(w, (10, 1)))
            bloc(pc, matiere, [(.001, .0), (.013, .006), (.014, .014), (.008, .022), (.0005, .024)], q[0], n[0], Z, w)
    def galon(self, pc, k, matiere, choix, large=.018, retrait=.012):
        """Galon cousu en suivant la lisière d'une pièce, un peu en retrait."""
        s = pc.s[k]; b0 = BVHTree.FromPolygons(s["p"].tolist(), nets(s["f"]))
        for b, ferme in bords(s["f"]):
            c = choix(s["r"][b])
            if c.sum() < 8: continue
            if not c.all():
                d = np.nonzero(c & ~np.roll(c, 1))[0]; long = [next(j for j in range(1, len(c) + 1) if not c[(i + j) % len(c)]) for i in d]; i = d[int(np.argmax(long))]; b = b[(i + np.arange(max(long))) % len(c)]; ferme = False
            q = flouligne(s["p"][b], ferme, 4); n = s["n"][b]; t = np.roll(q, -1, 0) - np.roll(q, 1, 0)
            if not ferme: t[0] = q[1] - q[0]; t[-1] = q[-1] - q[-2]
            g = np.cross(n, t); g /= np.linalg.norm(g, axis=1, keepdims=True).clip(1e-9)
            ruban(pc, matiere, q + flouligne(g, ferme, 3) * (retrait + large / 2), large, .0016, .0022, ferme, b0)
    def poche(self, pc, matiere, x, z, l, h, rabat_=True, bouton=None):
        """Poche plaquée avec son rabat."""
        b = pc.surface()[2]; X = np.linspace(-l / 2, l / 2, 9)
        def nappe(z0, z1, ep, arr=0.):
            R = []; N = []
            for u in np.linspace(0, 1, 9):
                for i, dx in enumerate(X):
                    y = b.ray_cast((x + dx, -1, z + z0 + (z1 - z0) * u - arr * (1 - (2 * dx / l) ** 4) * 0 ), (0, 1, 0)); o = np.array(y[0]) if y[0] is not None else np.array([x + dx, -.1, z + z0]); v = np.array(y[1]) if y[1] is not None else np.array([0, -1., 0])
                    bd = u in (0, 1) or i in (0, 8); R.append(o + v * (.0004 if bd else ep)); N.append(v)
            R = np.array(R); i, j = np.meshgrid(range(8), range(8), indexing="ij"); i, j = i.ravel(), j.ravel(); f = np.stack([i * 9 + j, i * 9 + j + 1, i * 9 + j + 10, i * 9 + j + 9], 1); n = normales(R, f)
            if (n[40] @ N[40]) < 0: f = f[:, ::-1]; n = -n
            uv = np.stack([np.tile(X, 9), np.repeat(np.linspace(z0, z1, 9), 9)], 1); pc.ajouter(matiere, R, f, uv[f], self.C.poids(R), None, n)
        nappe(-h, 0, .007)
        if rabat_: b = pc.surface()[2]; nappe(-h * .38, .012, .006)
        if bouton: self.boutons(pc, [np.array([x, -.3, z - h * .22])], bouton, .008)
    # --- Patrons -------------------------------------------------------------
    def dessous(self):
        """Gabarit du pantalon le plus large : les hauts et les jupes passent par-dessus."""
        if not hasattr(self, "_g"):
            f, m = tailler(self.C, self.bassin(self.genou - .12, 1.06)); s = self.sol_pantalon(mele(m, self.C.r)); W = mele(m, self.C.W)
            p = mele(m, self.C.lisse) + mele(m, self.C.nl) * np.minimum(s + .004 + .006 * rampe(mele(m, self.C.r)[:, 2], .72, .84), .008 + mele(m, self.C.libre) * .3)[:, None]
            self._g = [(p, f, BVHTree.FromPolygons(p.tolist(), nets(f)), W)]
        return self._g
    def sol_pantalon(self, r, ample=.02):
        g = self.genou; return inter(r[:, 2], (g - .1, .007), (g + .03, .008 + ample * .7), (.78, .006 + ample * .9), (.92, .009), (1.05, .006))
    def col_v(self, z): return .05
    def chemise(self, pc, matiere="Lin", manche=None, bas=.86, v=.15, col=.03, vl=.045, ample=.10, serre=None, images=32, dechire=0, **k):
        """Chemise ample : épaules tombantes, poignets froncés, pans par-dessus le pantalon."""
        m = manche or self.main - .012; long = m > .4; c = self.tronc(.965, m, col, v, vl); c = np.minimum(c, np.where(self.z > 1.1, self.tronc(.9, m, col, v, vl, dechire), GRAND)) if dechire else c
        def sol(r): 
            a = np.abs(r[:, 0]); s = inter(r[:, 2], (.9, .02), (self.taille, .017 if serre is None else serre), (1.14, .026), (1.34, .017), (1.5, .010))
            return s + np.where(r[:, 2] > 1.2, .014 * rampe(a, .2, m - .1) - (.02 if long else .006) * rampe(a, m - .06, m - .015), 0)
        def pince(r): a = np.abs(r[:, 0]); return np.maximum(np.where(r[:, 2] > 1.2, rampe(a, m - .05, m - .02), 0), .9 * rampe(r[:, 2], 1.40, 1.46))
        i = self.coudre(pc, matiere, c, sol, ample, pince, images, sous=self.dessous(), long=(.965, bas, .012), ecart=lambda r: np.where(r[:, 2] < 1.06, .012, .004), **k)
        self.nu(pc, self.tronc(.9, m, col, v, vl, dechire), self.buste()); return i
    def veste(self, pc, matiere="Cuir", manche=None, bas=.80, ouvert=.05, col=.035, evase=.03, sol=.014, ourlet="Cuir_Noir", images=16, ample=.02, epaule=None, plis=.6, serre=0., haut=None):
        """Gilet, veste ou manteau ouvert devant, par-dessus ce qui est déjà cousu."""
        C = self.C; z = self.z; o = ouvert if callable(ouvert) else (lambda z: np.full_like(z, ouvert)); c = self.tronc(.965, manche, col, epaule=epaule)
        dv = (self.y < -.03) & (self.b < .4) & (z < 1.6); c = np.where(dv, np.minimum(c, self.x - o(z)), c)
        if haut: c = np.minimum(c, haut(self.y) - z)
        self.champ = np.where(z < 1.03, GRAND, c)
        s = lambda r: sol + inter(r[:, 2], (.9, .012), (self.taille, .008 - serre), (1.2, .010), (1.5, .006)) + (0 if manche is None else np.where(r[:, 2] > 1.2, .012 * rampe(np.abs(r[:, 0]), .2, .5), 0))
        def pince(r): a = np.abs(r[:, 0]); q = rampe(r[:, 2], 1.40, 1.46); return np.maximum(q, 0 if manche is None else np.where(r[:, 2] > 1.2, rampe(a, manche - .05, manche - .02), 0))
        sous = [(s_['p'], s_['f'], BVHTree.FromPolygons(s_['p'].tolist(), nets(s_['f'])), s_['W']) for s_ in pc.tissus()] + self.dessous()
        k = self.coudre(pc, matiere, c, s, ample, pince, images, sous=sous, long=(.965, bas, evase), mat_ourlet=ourlet, plis=plis, ecart=lambda r: np.where(r[:, 2] < 1.06, .02, .008)); n = len(pc.s); b = BVHTree.FromPolygons(pc.s[k]['p'].tolist(), nets(pc.s[k]['f']))
        for s in pc.s[:k]: rentrer(s, s['f'], b)
        return k
    def pantalon(self, pc, matiere="Laine", bas=.13, ample=.09, large=.02, dechire=0, serre=True, images=30, ceinture=True):
        g = self.genou
        def sol(r):
            s = self.sol_pantalon(r, large)
            return s if bas < g - .1 or serre else s + .012 * rampe(r[:, 2], g + .1, bas)
        def pince(r): q = rampe(r[:, 2], .97, 1.01); return np.maximum(q, rampe(r[:, 2], g - .05, g - .09)) if bas < g - .1 else np.maximum(q, rampe(r[:, 2], bas + .05, bas + .02) if serre else 0)
        k = self.coudre(pc, matiere, self.bassin(bas, dechire=dechire), sol, ample, pince, images, ourlet=not dechire)
        # Couture de côté et ceinture montée.
        b = pc.surface()[2]
        for s in (1, -1):
            l = []
            for z in np.linspace(1.03, max(bas + .02, .2), 40):
                h = b.ray_cast((s * .5, -.045, z), (-s, 0, 0), .46)
                if h[0] is not None: l.append(np.array(h[0]))
            ruban(pc, matiere, l, .009, .0008, .0006, False, b, pas=.02, ombre=.8)
        self.nu(pc, self.bassin(bas, 1.2, dechire), self.jambes()); return k
    def jupe(self, pc, matiere="Laine", bas=.12, evase=.16, fente=0., images=30, ample=.03, plis=.08, godets=9, galon=None):
        """Jupe longue à godets ; fendue devant si fente > 0. Un caleçon court dessous."""
        C = self.C; c = self.bassin(.93); 
        if fente: c = np.where(self.y < -.05, np.minimum(c, self.x - fente), c)
        ev = lambda t, d: evase * t * (1 + .32 * t * np.sin(np.arctan2(d[:, 0], -d[:, 1]) * godets))
        self.pantalon(pc, "Lin", self.genou - .02, .04, .008, images=8); peau = pc.peau
        k = self.coudre(pc, matiere, c, lambda r: inter(r[:, 2], (.92, .018), (1.05, .009)), ample, lambda r: rampe(r[:, 2], .96, 1.0), images, plis=plis, sous=self.dessous()[:1], long=(.93, bas, ev), large=.02, seulement=lambda p: p[:, 2].min() < .9)
        if galon: self.galon(pc, k, galon, lambda r: r[:, 2] < bas + .06 if not fente else r[:, 2] < .9, .022, .02)
        pc.peau = peau; return k
    def pieds_nus(self, pc): self.nu(pc, self.z * 0, self.fz <= .085)
    def soulier(self, pc, matiere="Cuir", boucle=None):
        yc = self.C.co[(self.z < .1)][:, 1]; 
        self.botte(pc, matiere, .088, .008, talon=.008, tige=.007, ouvert=lambda q, h: h - .012 * 0 - q[:, 2] - .03 * np.exp(-((q[:, 1] + .075) / .03) ** 2)); self.nu(pc, self.z * 0, (self.fz <= .085) & (self.fz > .04))
        if boucle:
            b = pc.surface()[2]
            for g in (1, -1):
                x = self.C.co[(self.z < .08) & (self.C.co[:, 0] * g > 0)]; x = x[abs(x[:, 1] + .10) < .02][:, 0].mean(); h = b.ray_cast((x, -.105, .5), (0, 0, -1))
                if h[0] is not None: cadre(pc, boucle, np.array(h[0]) + np.array(h[1]) * .0005, np.array(h[1]), (0, .3, 1), .034, .028, .005, .0035)
    def sangle(self, pc, z, matiere="Cuir_Noir", boucle="Metal", h=.02):
        """Sangle bouclée autour de chaque botte."""
        P, F, b = pc.surface()
        for g in (1, -1):
            q = P[(abs(P[:, 2] - z) < .012) & (P[:, 0] * g > 0)]; c = (q.min(0) + q.max(0)) / 2; a = np.linspace(0, 2 * np.pi, 40, endpoint=False); r = []
            for t in a:
                x = b.ray_cast(c + np.array([np.sin(t), -np.cos(t), 0]) * .2, (-np.sin(t), np.cos(t), 0), .25)
                if x[0] is not None and x[0][0] * g > .012: r.append(np.array(x[0]))
            r, n = ruban(pc, matiere, r, h, .003, .001, True, b)
            i = int(np.argmax(r[:, 0] * g)); cadre(pc, boucle, r[i] + n[i] * .0045, n[i], (0, 0, 1), h * 1.1, h * 1.3, .0035, .0025)
    def manchette(self, pc, k, matiere, long=.09, evase=.03, galon=None, h=.014):
        """Poignet rabattu vers le coude."""
        P = self.C.P
        def axe(c): i = P.os.index("LowerArm." + ("L" if c[0] > 0 else "R")); return P.M[i].T @ np.array([-np.sign(c[0]), 0, 0.])
        evaser(pc, k, matiere, lambda r: np.abs(r[:, 0]) > self.main - .16, long, evase, axe, galon, h)
    def dentelle(self, pc, k, matiere="Lin_Blanc", long=.05):
        """Volant qui dépasse de la manche."""
        P = self.C.P
        def axe(c): i = P.os.index("LowerArm." + ("L" if c[0] > 0 else "R")); return P.M[i].T @ np.array([np.sign(c[0]), 0, 0.])
        evaser(pc, k, matiere, lambda r: np.abs(r[:, 0]) > self.main - .16, long, .02, axe)
    def col(self, pc, k, matiere, large=.045, revers=0, ouvre=.0, bas=1.18):
        """Col rabattu ; revers > 0 : grands revers sur la poitrine."""
        cz = self.cou - .05
        rabat(pc, k, matiere, lambda r: (r[:, 2] > bas) & (np.abs(r[:, 0]) < .16) if revers else (np.hypot(r[:, 0], r[:, 1] + .043) < .125) & (r[:, 2] > cz - .02), lambda r, t: (large + revers * np.exp(-((r[:, 2] - 1.38) / .07) ** 2) * rampe(r[:, 1], -.02, -.07)) * rampe(np.minimum(t, 1 - t), 0, .05).clip(.05))
    def jabot(self, pc, matiere="Lin_Blanc", z=1.47):
        """Cravate de dentelle : trois volants superposés sous le menton."""
        b = pc.surface()[2]; W = self.C.poids(np.array([[0, -.12, 1.4]]))
        for e, (h, l, larg) in enumerate(((z - .065, .12, .062), (z - .034, .095, .054), (z, .07, .044))):
            t = np.linspace(-1, 1, 41); R = []
            for u in np.linspace(0, 1, 8):
                x = t * larg * (.35 + .65 * u); zz = h - l * u + .012 * u * np.cos(t * 1.6); y0 = min([y[0].y for y in (b.ray_cast((g, -1, h - l * u), (0, 1, 0)) for g in (-.05, -.025, 0, .025, .05)) if y[0]], default=-.12) - .012 - .006 * e - .010 * u
                R.append(np.stack([x, y0 + .010 * u * np.sin(t * 17 + e) + .02 * t ** 2, np.full(41, h - l * u) + .012 * u * np.cos(t * 1.6)], 1))
            anneau(pc, matiere, R, False, np.tile(W, (41, 1)))
            if (pc.s[-1]["n"][20 + 41 * 4] @ np.array([0, -1, 0])) < 0: s = pc.s[-1]; s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def foulard(self, pc, matiere, sol=.004, pans=True):
        """Foulard noué autour du cou."""
        C = self.C; a = np.linspace(0, 2 * np.pi, 64, endpoint=False); b = pc.surface()[2] if pc.s else C.bvh; R = []
        for i, (dz, s) in enumerate(((.03, .002), (.028, .012), (.012, .018), (-.008, .022), (-.026, .020), (-.044, .016), (-.058, .008))):
            q = []
            for t in a:
                z = self.cou + dz - .035 * np.cos(t); d = np.array([np.sin(t), -np.cos(t), 0]); h = (b if dz < 0 else C.bvh).ray_cast(np.array([0, -.03, z]) + d * .3, -d); r = min(np.linalg.norm(np.array(h[0])[:2] - [0, -.03]), .085 if dz > -.02 else .105) if h[0] else .07
                q.append(np.array([0, -.03, z]) + d * (r + s + sol + .003 * np.sin(t * 7 + i * 1.3)))
            R.append(q)
        R = np.array(R); W = C.poids(R[2], 6, np.stack([np.arange(64), np.roll(np.arange(64), -1)], 1)); anneau(pc, matiere, R, True, W, inverse=True)
        s = pc.s[-1]
        if (s["n"][65 * 2] @ np.array([0, -1, 0])) < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
        if not pans: return
        c = R[3][0]; bloc(pc, matiere, [(.006, -.006), (.015, .002), (.016, .010), (.009, .017), (.0005, .018)], c, np.array([0, -1, 0.]), (0, 0, 1), W[:1], echelle=(1, 1.15))
        for g in (-1, 1):
            t = np.linspace(-1, 1, 9); r = [np.stack([g * .012 + g * .022 * u + t * (.008 + .022 * u), np.full(9, c[1] - .006 + .01 * u) + .005 * np.sin(t * 5 + u * 3), c[2] - .012 - .085 * u + .01 * t * g], 1) for u in np.linspace(0, 1, 7)]
            anneau(pc, matiere, r, False, np.tile(W[:1], (9, 1)))
            if pc.s[-1]["n"][31][1] > 0: s = pc.s[-1]; s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def echarpe_taille(self, pc, z, matiere, h=.10):
        """Large ceinture d'étoffe drapée, un pan qui retombe sur la hanche."""
        q, a = self.tour(pc, z, .003, nb=96); n = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); Z = np.array([0, 0, 1.]); W = self.C.poids(q, 6, np.stack([np.arange(96), np.roll(np.arange(96), -1)], 1)); R = [q + Z * h / 2 - n * .006]
        for u in np.linspace(-1, 1, 15):
            p = .007 * (1 - u ** 6) + .0035 * np.sin(u * 13 + 1.1 * np.sin(a * 2 + u) + .6 * np.sin(a * 5)); R.append(q + Z * (h / 2 * -u + .006 * np.sin(a + 1))[:, None] + n * p[:, None])
        R.append(q - Z * h / 2 - n * .006); anneau(pc, matiere, R, True, W, inverse=True)
        i = 12; X = np.cross(Z, n[i]); w = W[i:i + 1]; bloc(pc, matiere, [(.012, -.004), (.028, .004), (.03, .014), (.016, .024), (.001, .026)], q[i] + n[i] * .004, n[i], Z, w, echelle=(1, 1.1))
        for dx, l, e in ((.0, .30, 1), (.035, .22, -1)):
            t = np.linspace(-1, 1, 13); r = [q[i] + n[i] * (.016 + .012 * u) + (X * (dx * (.3 + .7 * u)) - Z * (.01 + l * u)) + np.outer(t * (.012 + .038 * u), X) + np.outer(.006 * np.sin(t * 6 + e) * (.4 + u), n[i]) for u in np.linspace(0, 1, 16)]
            wj = self.C.poids(np.array([q[i] - Z * l * .6])); W2 = np.tile(w, (13, 1)); anneau(pc, matiere, r, False, W2)
            s = pc.s[-1]; s["W"] = np.repeat(np.linspace(0, .6, 16), 13)[:, None] * wj + (1 - np.repeat(np.linspace(0, .6, 16), 13))[:, None] * w
            if s["n"][13 * 8 + 6] @ n[i] < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def bretelles(self, pc, matiere="Cuir_Noir", large=.03, z=1.03):
        b = pc.surface()[2]
        for g in (1, -1):
            l = []
            for t in np.linspace(0, 1, 40):
                a = -np.pi / 2 * 0 + t * np.pi; d = np.array([0, -np.cos(a), np.sin(a)]); x = g * (.085 + .01 * np.sin(a)) ; o = np.array([x, -.035, 1.22])
                if t < .04 or t > .96: pass
                h = b.ray_cast(o, d, .5)
                if h[0] is not None: l.append(np.array(h[0]))
            av = [np.array(b.ray_cast((g * (.075 + (zz - z) * .05), -1, zz), (0, 1, 0))[0]) for zz in np.linspace(z, 1.2, 8)]; ar = [np.array(b.ray_cast((g * (.06 + (zz - z) * .13), 1, zz), (0, -1, 0))[0]) for zz in np.linspace(1.2, z, 8)]
            q, n = ruban(pc, matiere, av + l + ar, large, .003, .001, False, b); cadre(pc, "Gold", q[6] + n[6] * .004, n[6], (0, 0, 1), large * 1.05, large)
    def tablier(self, pc, matiere="Cuir_Fauve", bas=.55, haut=1.33, l=.15):
        """Tablier d'artisan posé sur les vêtements."""
        P0, F0, b = pc.surface(); Z = np.linspace(haut, bas, 60); t = np.linspace(-1, 1, 31); R = []; D0 = self.dessous()[0]
        gab = BVHTree.FromPolygons(np.concatenate([P0, D0[0]]).tolist(), list(F0) + [[i + len(P0) for i in q] for q in nets(D0[1])])
        for z in Z:
            w = l * (.72 if z > 1.12 else inter(z, (bas, 1.25), (1.0, 1.12), (1.12, .72))); r = []
            for u in t:
                o = np.array([0, -.03, z]); d = np.array([np.sin(u * w / .16), -np.cos(u * w / .16), 0]); h = gab.ray_cast(o + d * .6, -d, .6); r.append(np.linalg.norm(np.array(h[0]) - o) if h[0] else .1)
            R.append(np.array(r) + inter(z, (.62, .022), (.90, .008)))
        R = np.array(R); 
        for i in range(1, len(R)): R[i] = np.maximum(R[i], R[i - 1] - .004)
        R = flouligne(R, False, 5); P = [np.stack([np.sin(t * w0 / .16) * r, -.03 - np.cos(t * w0 / .16) * r, np.full(31, z)], 1) for r, z, w0 in zip(R, Z, [l * (.72 if z > 1.12 else inter(z, (bas, 1.25), (1.0, 1.12), (1.12, .72))) for z in Z])]
        P = np.array(P); q = P.reshape(-1, 3); e = aretes(np.stack([np.arange(59 * 31)[np.arange(59 * 31) % 31 < 30] + k for k in (0, 1, 32, 31)], 1)); W = self.C.poids(q, 10, e); i = np.arange(59 * 31)[np.arange(59 * 31) % 31 < 30]; f = np.stack([i, i + 31, i + 32, i + 1], 1)
        n = normales(q, f)
        if n[31 * 30 + 15][1] > 0: f = f[:, ::-1]
        pc.ajouter(matiere, q, f, np.stack([np.tile(t * l, 60), np.repeat(Z, 31)], 1)[f], W); lisiere(pc, len(pc.s) - 1, matiere, .012, .004)

# === Le vestiaire ============================================================
MARGE = lambda ouvert, pente=.12, z0=1.05: (lambda z: ouvert + np.clip(z - z0, 0, .5) * pente)

def H_Beach_Body(A, p):
    A.chemise(p, "Lin_Ecru", manche=.33, v=.36, vl=.075, bas=lambda d: .84 + .03 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 5) + .018 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 17) + .012 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 41), dechire=4, ourlet=False, images=30); A.cordon(p, A.taille - .01)
def H_Beach_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.40, dechire=7, ample=.05, large=.02, serre=False)
def H_Beach_Feet(A, p): A.pieds_nus(p)
def H_Casual_2_Body(A, p):
    A.chemise(p, "Lin_Blanc", manche=.45, v=.17, vl=.035, bas=.85); k = 0; A.manchette(p, k, "Lin_Blanc", .05, .008); A.col(p, k, "Lin_Blanc", .04); A.lacer(p, "Corde", 1.33, 1.44, lambda z: .012 + (z - 1.33) * .22, 4); A.echarpe_taille(p, A.taille, "Laine_Rouge")
def H_Casual_2_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.20, ample=.08, large=.024, serre=False)
def H_Casual_2_Feet(A, p): A.soulier(p, "Cuir_Brun", "Metal")
def H_Casual_Hoodie_Body(A, p):
    A.coudre(p, "Laine_Marine", A.tronc(.965, A.main - .01, .012), lambda r: .016 + .008 * rampe(np.abs(r[:, 0]), .2, .5) * (r[:, 2] > 1.2), .06, lambda r: np.maximum(rampe(r[:, 2], 1.45, 1.5), np.where(r[:, 2] > 1.2, rampe(np.abs(r[:, 0]), A.main - .05, A.main - .02), 0)), 26, sous=A.dessous(), long=(.965, .87, .006), large=.03, ecart=lambda r: np.where(r[:, 2] < 1.06, .012, .006)); A.nu(p, A.tronc(.9, A.main - .01, .012), A.buste())
def H_Casual_Hoodie_Legs(A, p): A.pantalon(p, "Toile_Grise", bas=.12, ample=.07, serre=False)
def H_Casual_Hoodie_Feet(A, p): A.soulier(p, "Cuir_Noir")
def H_Farmer_Body(A, p):
    A.chemise(p, "Lin_Ecru", v=.13, vl=.03, images=28); q = p.peau; A.manchette(p, 0, "Lin_Ecru", .035, .004); A.col(p, 0, "Lin_Ecru", .045)
    k = A.veste(p, "Cuir_Brun", bas=.84, ouvert=MARGE(.035, .1), ourlet="Cuir_Noir", evase=.02); A.ceinture(p, A.taille, .05, "Cuir_Noir", "Metal"); A.poche(p, "Cuir_Brun", .10, .985, .085, .085, bouton="Metal"); p.peau = q
def H_Farmer_Legs(A, p): A.pantalon(p, "Laine_Brune", bas=.12, ample=.08)
def H_Farmer_Feet(A, p): A.botte(p, "Cuir_Brun", .20, talon=.012); A.sangle(p, .155)
def H_Adventurer_Body(A, p):
    A.chemise(p, "Lin_Blanc", v=.17, vl=.04, images=28); q = p.peau; A.col(p, 0, "Lin_Blanc", .05); A.manchette(p, 0, "Lin_Blanc", .04, .005)
    k = A.veste(p, "Cuir_Fauve", manche=.52, bas=.80, ouvert=MARGE(.045, .1), ourlet="Cuir_Noir", evase=.03, images=20, ample=.03); A.manchette(p, k, "Cuir_Noir", .07, .014); A.col(p, k, "Cuir_Noir", .05, .03); A.echarpe(p, "Cuir_Noir", .055); A.ceinture(p, A.taille - .01, .055, "Cuir_Noir", "Gold")
    for g in (1, -1): A.poche(p, "Cuir_Fauve", g * .115, .955, .08, .08, bouton="Gold")
    p.peau = q
def H_Adventurer_Legs(A, p): A.pantalon(p, "Toile_Grise", bas=.36, ample=.10, large=.026)
def H_Adventurer_Feet(A, p): A.botte(p, "Cuir_Fauve", .42, talon=.016, revers=(.085, .028)); A.sangle(p, .14, boucle="Gold")
def plastron(A, p):
    A.coudre(p, "Lin_Blanc", np.minimum(A.tronc(1.18, None, .008), np.where(A.y < .0, .12 - A.x, -1)), .005, simule=False, ourlet=False)
def H_King_Body(A, p):
    plastron(A, p)
    k = A.veste(p, "Velours_Ivoire", bas=.82, ouvert=lambda z: .003 + .06 * rampe(z, 1.30, 1.48), col=.03, ourlet="Gold", evase=.01, sol=.012); A.boutons(p, A.devant(p, 1.29, .9, 9, .012), "Gold")
    m = A.main - .035; k = A.veste(p, "Velours_Rouge", manche=m, bas=lambda d: .52 - .06 * rampe(d[:, 1], -.5, 1), ouvert=MARGE(.055, .12), ourlet="Gold", evase=lambda t, d: .11 * t * (1 + .25 * np.sin(np.arctan2(d[:, 0], -d[:, 1]) * 7) * t), images=26, ample=.03); A.galon(p, k, "Gold", lambda r: np.abs(r[:, 0]) < .2, .014, .02)
    q = A.tronc(.9, m, .03); A.dentelle(p, k); A.manchette(p, k, "Velours_Rouge", .13, .035, "Gold", .02); A.col(p, k, "Velours_Noir", .05, .05); A.foulard(p, "Lin_Blanc", pans=False); A.jabot(p, z=1.45); A.echarpe(p, "Cuir_Noir", .06); A.nu(p, np.where(A.z > A.cou - .06, 0, q), A.buste())
    for g in (1, -1):
        A.poche(p, "Velours_Rouge", g * .13, .90, .10, .10, bouton="Gold")
def H_King_Legs(A, p): A.pantalon(p, "Velours_Noir", bas=.40, ample=.07, large=.018)
def H_King_Feet(A, p): A.botte(p, "Cuir_Noir", .46, talon=.028, revers=(.12, .05, "Cuir_Noir", "Gold")); A.sangle(p, .13, "Cuir_Noir", "Gold")
def H_Punk_Body(A, p):
    k = A.veste(p, "Cuir_Noir", bas=.86, ouvert=MARGE(.05, .08), ourlet="Cuir_Brun", evase=.015); c = A.champ; A.ceinture(p, A.taille - .01, .06, "Cuir_Brun", "Metal"); A.echarpe(p, "Cuir_Brun", .05, boucle="Metal"); A.nu(p, c, A.buste())
def H_Punk_Legs(A, p): A.pantalon(p, "Toile_Noire", bas=.30, ample=.09, large=.028, dechire=3, serre=False)
def H_Punk_Feet(A, p): A.botte(p, "Cuir_Noir", .27, talon=.014); [A.sangle(p, z) for z in (.14, .20)]
def H_Suit_Body(A, p):
    plastron(A, p)
    k = A.veste(p, "Laine_Grise", bas=.86, ouvert=.003, col=.03, sol=.012, evase=.01); A.boutons(p, A.devant(p, 1.36, .92, 7, .012), "Metal"); m = A.main - .02
    k = A.veste(p, "Laine_Noire", manche=m, bas=.60, ouvert=MARGE(.05, .1), evase=.07, images=24, ourlet="Laine_Noire"); q = A.tronc(.9, m, .03); A.dentelle(p, k, long=.025); A.manchette(p, k, "Laine_Noire", .08, .016); A.col(p, k, "Velours_Noir", .05, .04); A.foulard(p, "Lin_Blanc"); A.nu(p, np.where(A.z > A.cou - .06, 0, q), A.buste())
def H_Suit_Legs(A, p): A.pantalon(p, "Laine_Noire", bas=.10, ample=.05, serre=False)
def H_Suit_Feet(A, p): A.soulier(p, "Cuir_Noir", "Gold")
def H_Swat_Body(A, p):
    A.chemise(p, "Laine_Bleue", v=.0, col=.02, bas=.80, images=26); q = p.peau; k = A.veste(p, "Cuir_Brun", bas=.76, ouvert=.004, col=.025, ourlet="Cuir_Noir", evase=.03); A.boutons(p, A.devant(p, 1.44, .82, 10, .014), "Metal"); A.ceinture(p, A.taille, .06, "Cuir_Noir", "Metal"); A.echarpe(p, "Cuir_Noir", .05, boucle="Metal"); p.peau = q
def H_Swat_Legs(A, p): A.pantalon(p, "Laine_Grise", bas=.30, ample=.08)
def H_Swat_Feet(A, p): A.botte(p, "Cuir_Noir", .36, talon=.014); [A.sangle(p, z) for z in (.15, .30)]
def H_Worker_Body(A, p):
    A.chemise(p, "Lin_Bleu", manche=.45, v=.12, vl=.03, bas=.86); q = p.peau; A.manchette(p, 0, "Lin_Bleu", .055, .008); A.col(p, 0, "Lin_Bleu", .04); A.bretelles(p); A.tablier(p); A.ceinture(p, A.taille, .04, "Cuir_Noir", "Metal"); p.peau = q
def H_Worker_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.12, ample=.08)
def H_Worker_Feet(A, p): A.botte(p, "Cuir_Noir", .18, talon=.012)

def F_Adventurer_Body(A, p):
    A.chemise(p, "Lin_Blanc", v=.13, vl=.05, col=.055, images=30); q = p.peau; A.manchette(p, 0, "Lin_Blanc", .035, .008)
    k = A.veste(p, "Cuir_Fauve", bas=.93, ouvert=.014, sol=.006, evase=.012, ourlet="Cuir_Noir", haut=lambda y: 1.255 + .03 * rampe(y, 0, -.1), serre=.006); A.lacer(p, "Corde", .98, 1.24, .02, 8, oeillets="Gold"); A.echarpe(p, "Cuir_Noir", .045, penche=55); A.ceinture(p, A.taille - .05, .045, "Cuir_Noir", "Gold"); p.peau = q
def F_Adventurer_Legs(A, p): A.pantalon(p, "Cuir_Brun", bas=.36, ample=.05, large=.012)
def F_Adventurer_Feet(A, p): A.botte(p, "Cuir_Brun", .42, talon=.02, revers=(.07, .022)); A.sangle(p, .13, boucle="Gold")
def F_Casual_Body(A, p): A.chemise(p, "Lin_Ecru", manche=.40, v=.10, vl=.05, col=.05, images=30, dechire=5, ourlet=False, bas=lambda d: .86 + .02 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 5) + .014 * np.sin(np.arctan2(d[:, 0], d[:, 1]) * 19)); A.cordon(p, A.taille)
def F_Casual_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.20, ample=.07, serre=False)
def F_Casual_Feet(A, p): A.soulier(p, "Cuir_Brun")
def F_Formal_Body(A, p):
    A.chemise(p, "Lin_Blanc", manche=.40, v=.08, vl=.06, col=.065, bas=.99, images=28); q = p.peau; k = A.veste(p, "Laine_Bleue", bas=.92, ouvert=.004, sol=.006, evase=.012, ourlet="Laine_Marine", haut=lambda y: 1.30 + .02 * rampe(y, 0, -.1), serre=.005); A.lacer(p, "Corde", 1.0, 1.28, .014, 8); p.peau = q
def F_Formal_Legs(A, p): A.jupe(p, "Laine_Bleue", bas=.30, evase=.17)
def F_Formal_Feet(A, p): A.pieds_nus(p)
def F_Medieval_Body(A, p):
    k = A.veste(p, "Velours_Ivoire", bas=.93, ouvert=.004, col=.045, ourlet="Gold", sol=.006, evase=.01, serre=.004); A.lacer(p, "Gold", 1.02, 1.40, .014, 11); m = A.main - .03
    k = A.veste(p, "Velours_Rouge", manche=m, bas=lambda d: .42 - .05 * rampe(d[:, 1], -.5, 1), ouvert=MARGE(.05, .10), ourlet="Gold", evase=lambda t, d: .15 * t * (1 + .28 * np.sin(np.arctan2(d[:, 0], -d[:, 1]) * 7) * t), images=26, ample=.03, col=.05); A.galon(p, k, "Gold", lambda r: (np.abs(r[:, 0]) < .2) & (r[:, 2] < 1.17), .012, .018); q = A.tronc(.9, m, .045)
    A.dentelle(p, k); A.manchette(p, k, "Velours_Rouge", .11, .03, "Gold", .016); A.col(p, k, "Velours_Noir", .045, .035); A.ceinture(p, A.taille, .05, "Cuir_Noir", "Gold"); A.nu(p, q, A.buste())
def F_Medieval_Legs(A, p): A.pantalon(p, "Velours_Noir", bas=.36, ample=.05, large=.012)
def F_Medieval_Feet(A, p): A.botte(p, "Cuir_Noir", .48, talon=.03, revers=(.09, .032, "Cuir_Noir", "Gold")); A.sangle(p, .13, "Cuir_Noir", "Gold")
def F_Punk_Body(A, p): A.chemise(p, "Lin_Ecru", manche=.27, v=.08, vl=.05, col=.05, dechire=8, ourlet=False); q = p.peau; A.veste(p, "Cuir_Noir", bas=.93, ouvert=.03, sol=.006, evase=.012, ourlet="Cuir_Brun"); A.lacer(p, "Corde", 1.0, 1.26, .04, 6); A.ceinture(p, A.taille - .03, .05, "Cuir_Brun", "Metal"); p.peau = q
def F_Punk_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.42, dechire=6, ample=.05, serre=False)
def F_Punk_Feet(A, p): A.botte(p, "Cuir_Noir", .24, talon=.016); A.sangle(p, .16)
def F_SciFi_Body(A, p): A.chemise(p, "Lin_Bleu", v=.10, vl=.03, col=.03); A.echarpe_taille(p, A.taille, "Laine_Brune", .08)
def F_SciFi_Legs(A, p): A.pantalon(p, "Toile_Grise", bas=.12, ample=.07)
def F_SciFi_Feet(A, p): A.botte(p, "Cuir_Brun", .16, talon=.012)
def F_Soldier_Body(A, p):
    A.chemise(p, "Lin_Blanc", v=.12, vl=.03, images=28); q = p.peau; A.manchette(p, 0, "Lin_Blanc", .035, .005); A.col(p, 0, "Lin_Blanc", .045)
    k = A.veste(p, "Laine_Verte", bas=.86, ouvert=MARGE(.025, .08), evase=.03, sol=.008, serre=.003); A.ceinture(p, A.taille, .045, "Cuir_Brun", "Metal"); p.peau = q
def F_Soldier_Legs(A, p): A.pantalon(p, "Toile_Grise", bas=.34, ample=.07, large=.018)
def F_Soldier_Feet(A, p): A.botte(p, "Cuir_Brun", .38, talon=.018); [A.sangle(p, z) for z in (.14, .31)]
def F_Suit_Body(A, p): H_Suit_Body(A, p)
def F_Suit_Legs(A, p): A.pantalon(p, "Laine_Noire", bas=.10, ample=.05, serre=False)
def F_Suit_Feet(A, p): A.soulier(p, "Cuir_Noir", "Gold")
def F_Witch_Body(A, p):
    m = A.main - .02; k = A.coudre(p, "Laine_Violette", A.tronc(.965, m, .04, .08, .04), lambda r: .010 + .022 * rampe(np.abs(r[:, 0]), .25, m) * (r[:, 2] > 1.2), .08, lambda r: rampe(r[:, 2], 1.45, 1.5), 30, sous=A.dessous(), long=(.965, .24, lambda t, d: .20 * t * (1 + .3 * np.sin(np.arctan2(d[:, 0], -d[:, 1]) * 9) * t)), ecart=lambda r: np.where(r[:, 2] < 1.06, .012, .006), mat_ourlet="Gold")
    A.nu(p, A.tronc(.9, m, .04, .08, .04), A.buste()); A.ceinture(p, A.taille, .06, "Cuir_Noir", "Gold")
def F_Witch_Legs(A, p): A.pantalon(p, "Toile_Noire", bas=.30, ample=.06)
def F_Witch_Feet(A, p): A.botte(p, "Cuir_Noir", .18, talon=.018); A.sangle(p, .13, boucle="Gold")
def F_Worker_Body(A, p):
    A.chemise(p, "Lin_Bleu", manche=.42, v=.11, vl=.03, bas=.87, images=28); q = p.peau; A.manchette(p, 0, "Lin_Bleu", .05, .008); A.col(p, 0, "Lin_Bleu", .04); A.veste(p, "Cuir_Brun", bas=.92, ouvert=.02, sol=.007, evase=.012, ourlet="Cuir_Noir", serre=.003); A.ceinture(p, A.taille - .02, .045, "Cuir_Noir", "Metal"); p.peau = q
def F_Worker_Legs(A, p): A.pantalon(p, "Toile_Brune", bas=.14, ample=.08)
def F_Worker_Feet(A, p): A.botte(p, "Cuir_Brun", .20, talon=.014); A.sangle(p, .15)

# --- Accessoires que le jeu ajoute par-dessus une tenue -----------------------
def gant(A, p, n):
    """1 bandages, 2 gants de cuir, 3 mitaines, 4 gants d'escrime, 5 gantelets dorés : la peau de la main, décalée."""
    C = A.C; long, bout, m, ep = [(.13, .088, "Lin_Ecru", .0022), (.045, 1, "Cuir_Brun", .0018), (.10, .100, "Cuir_Brun", .0024), (.03, 1, "Cuir_Fauve", .0020), (.03, 1, "Cuir_Noir", .0020)][n - 1]
    x = A.x + (.006 * np.sin(C.r[:, 2] * 150) if n == 1 else 0); champ = np.where((A.b > .3) & (A.z > 1.2), np.minimum(x - (A.main - long), A.main + bout - x), -1); f, me = tailler(C, champ); r = mele(me, C.r); q = mele(me, C.co); no = mele(me, C.n); no /= np.linalg.norm(no, axis=1, keepdims=True); h = np.full(len(q), ep); u = np.abs(r[:, 0]) - A.main
    if n == 1:  # bandes enroulées, qui se croisent
        t = np.arctan2(r[:, 2] - A.epaule, r[:, 1]); s = ((u / .020 + t / (2 * np.pi) + .15 * np.sin(t * 2 + u * 40)) % 1); h = h + .0026 * s ** 2 - .0004
    else: h = h + .0007 * np.sin(u * 260 + r[:, 2] * 90) * np.exp(-((u + .005) / .02) ** 2)
    W = mele(me, C.W); W = W / W.sum(1, keepdims=True); p.ajouter(m, q + no * h[:, None], f, uv_corps(C, r, f), W); k = len(p.s) - 1; p.s[k]["r"] = r; p.s[k]["tissu"] = True
    if n in (2, 3): lisiere(p, k, m, .012)
    if n == 4: A.manchette(p, k, "Cuir_Fauve", .10, .028, "Cuir_Noir", .012)
    if n == 5:
        A.manchette(p, k, "Gold", .13, .024, "Cuir_Noir", .010)
        for g in (1, -1):  # écailles sur le dos de la main
            for u0, l in ((.022, .030), (.042, .033), (.062, .034)):
                R = []
                for a in np.linspace(-.013, .014, 6):
                    o = []
                    for y in np.linspace(-l, l, 11):
                        i = np.nonzero((r[:, 0] * g > 0) & (no[:, 0] * 0 + mele(me, C.P.M[C.P.os.index("Wrist." + "LR"[g < 0])] @ C.n.T if False else (C.n @ C.P.M[C.P.os.index("Wrist." + "LR"[g < 0])].T)[:, 2:3])[:, 0] > .15))[0]
                        j = i[np.argmin((u[i] - u0 - a + .006 * (y / l) ** 2) ** 2 + (r[i, 1] - C.P.repos["Wrist.L"][1] - y) ** 2)]; o.append(q[j] + no[j] * (.0045 + .0025 * (a + .013) / .027))
                    R.append(flouligne(np.array(o), False, 2))
                R = [flouligne(np.array(R)[:, c], False, 1) for c in range(11)]; R = np.array(R).transpose(1, 0, 2); w = np.zeros((11, C.W.shape[1])); w[:, C.P.os.index("Wrist." + "LR"[g < 0])] = 1; anneau(p, "Gold", R, False, w)
                s = p.s[-1]; c = q[np.argmin(((q - s["p"].mean(0)) ** 2).sum(1))]; b = no[np.argmin(((q - s["p"].mean(0)) ** 2).sum(1))]
                if s["n"].mean(0) @ b < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
def accessoires(A):
    for n in range(1, 6): p = Piece(A.C); gant(A, p, n); A.finir(p, "Acc_Gants_%d" % n)
    d = np.load(TRAVAIL + "/tenues/%s_%s_Body.npz" % (A.C.sexe, "Medieval" if A.f else "Adventurer")); p = Piece(A.C); p.s = [dict(p=d[k].astype(float)) for k in d.files if k.endswith("|a")]; k = len(p.s)
    A.echarpe_taille(p, A.taille + .01, "Laine_Rouge", .105); p.s = p.s[k:]; A.finir(p, "Acc_Echarpe")

if __name__ == "__main__":
    import traceback
    sexe, *noms = sys.argv[sys.argv.index("--") + 1:]; A = Atelier(sexe); g = globals()
    if noms == ["Accessoires"]: accessoires(A); noms = [""] * 0; sys.exit()
    for nom in noms or [n[2:] for n in list(g) if n.startswith("HF"[sexe == "femmes"] + "_")]:
        t = time.time(); pc = Piece(A.C)
        try: g["HF"[sexe == "femmes"] + "_" + nom](A, pc); A.finir(pc, nom); print("  %.0f s" % (time.time() - t), flush=True)
        except Exception: print("ECHEC", nom, traceback.format_exc().splitlines()[-4:], flush=True)
