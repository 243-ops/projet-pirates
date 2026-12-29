"""Étape 5 : assemble corps, têtes, yeux, cheveux, chapeaux et tenues en fichiers GLB prêts pour le jeu.
blender -b -P 5_exporter.py -- <sexe> [Tenue …]   -> assets/corps/<sexe>/<Tenue>.glb
Chaque fichier garde la structure des anciens modèles : squelette de mêmes noms, maillages <Tenue>_Body, _Legs, _Feet, _Head."""
import sys, os, json, base64, struct; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from couture import *
from teintes import COULEURS

SQUELETTE = PROJET + "/outils/personnages/squelette_%s.json"  # noms, parents et orientations des os (animations Quaternius)
SORTIE = PROJET + "/assets/corps/%s/%s.glb"
TENUES = {"hommes": ["Adventurer", "Beach", "Casual_2", "Casual_Hoodie", "Farmer", "King", "Punk", "Suit", "Swat", "Worker"],
    "femmes": ["Adventurer", "Casual", "Formal", "Medieval", "Punk", "SciFi", "Soldier", "Suit", "Witch", "Worker"]}
# Coupe de cheveux et chapeau de chaque tête (la coupe a le nom de la tenue, sauf ici).
COUPES = {"hommes": {"Farmer": "Casual_2", "Swat": "Worker"}, "femmes": {"Suit": "Formal", "Worker": "Soldier"}}
CHAPEAUX = {"hommes": {"King": "couronne", "Farmer": "paille", "Worker": "bandana", "Swat": "bandana_cuir"}, "femmes": {"Witch": "pointu", "Medieval": "capuche", "Worker": "bandana"}}
AJOUTS = {"hommes": ["Suit+catogan", "Casual_2+nattes", "Adventurer+barbe_tressee"], "femmes": ["Adventurer+queue", "Soldier+tresse", "Adventurer+couettes", "Casual+cascade"]}

vers_y = lambda p: np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1)

# === Écriture du fichier =====================================================
def quat(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

from mathutils.kdtree import KDTree
class Fichier:
    def __init__(self, sexe, C):
        g = json.load(open(SQUELETTE % sexe)); self.C = C; N = g["nodes"]; J = g["skins"][0]["joints"]; self.noms = [N[j]["name"] for j in J]
        pere = {c: i for i, n in enumerate(N) for c in n.get("children", [])}; os_ = set(J); R, T, A = {}, {}, {}
        # Pose de lien (bras écartés) : mêmes orientations d'os que l'ancien squelette, articulations du nouveau corps.
        for j in J:
            m = np.array(g["pose_de_lien"][N[j]["name"]]); R[j] = m[:, :3] / np.linalg.norm(m[:, :3], axis=0); A[j] = m[:, 3]; q = C.P.repos[N[j]["name"]]; T[j] = np.array([q[0], q[2], -q[1]])
        noeuds = []; num = {j: k for k, j in enumerate(J)}
        for j in J:
            # Pose de repos : celle de l'ancien fichier (debout, bras le long du corps), le jeu y accroche ses accessoires.
            p = pere.get(j); bas = C.P.bas if N[j]["name"][:4] in ("Body", "Foot", "PT.L", "PT.R") else 1; vieux = np.array(N[j].get("translation", [0, 0, 0])) * bas
            loc = lambda X, k=1: R[p].T @ (X[j] - X[p]) * k if p in os_ else X[j] * k
            t = vieux + loc(T) - loc(A, bas)
            n = {"name": N[j]["name"], "rotation": N[j].get("rotation", [0, 0, 0, 1]), "translation": [float(x) for x in t]}
            e = [num[c] for c in N[j].get("children", []) if c in os_]
            if e: n["children"] = e
            noeuds.append(n)
        self.b = b""; self.g = {"asset": {"version": "2.0", "generator": "Projet Pirates"}, "nodes": noeuds, "materials": [], "meshes": [], "accessors": [], "bufferViews": [], "skins": [{"name": "CharacterArmature", "joints": list(range(len(J)))}]}
        inv = np.zeros((len(J), 4, 4), np.float32)
        for k, j in enumerate(J): inv[k, :3, :3] = R[j].T; inv[k, :3, 3] = -R[j].T @ T[j]; inv[k, 3, 3] = 1
        self.g["skins"][0]["inverseBindMatrices"] = self.acces(inv.transpose(0, 2, 1).reshape(-1, 16), "MAT4")
        ordre = {n: k for k, n in enumerate(self.noms)}; self.os = np.array([ordre[n] for n in C.P.os]); self.racines = [k for k, j in enumerate(J) if pere.get(j) not in os_]; self.maille = []
    def acces(self, a, sorte, norm=False, bornes=False, cible=None, pas=None):
        a = np.ascontiguousarray(a); t = {"float32": 5126, "int8": 5120, "uint8": 5121, "uint16": 5123, "uint32": 5125}[a.dtype.name]; self.b += b"\0" * (-len(self.b) % 4); d = a.tobytes()
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(d)}
        if cible: v["target"] = cible
        if pas: v["byteStride"] = pas
        self.g["bufferViews"].append(v); self.b += d; c = {"bufferView": len(self.g["bufferViews"]) - 1, "componentType": t, "count": len(a), "type": sorte}
        if norm: c["normalized"] = True
        if bornes: c["min"] = [float(x) for x in a.min(0)]; c["max"] = [float(x) for x in a.max(0)]
        self.g["accessors"].append(c); return len(self.g["accessors"]) - 1
    def matiere(self, nom):
        for i, m in enumerate(self.g["materials"]):
            if m["name"] == nom: return i
        c = COULEURS[nom]; self.g["materials"].append({"name": nom, "doubleSided": nom not in ("Skin", "Eye", "Iris"), "pbrMetallicRoughness": {"baseColorFactor": [((x + .055) / 1.055) ** 2.4 if x > .04 else x / 12.92 for x in c] + [1], "metallicFactor": 0, "roughnessFactor": .8}}); return len(self.g["materials"]) - 1
    def maillage(self, nom, pieces):
        """pieces : liste de (matière, dict p n f uv o j w) ; uv par coin ou par sommet ; une surface par matière."""
        par = {}
        for m, d in pieces: par.setdefault(m, []).append(d)
        prim = []
        for m, L in par.items():
            lots, base, tris = [], 0, []
            for d in L:
                f = np.asarray(d["f"]); q = np.arange(f.size).reshape(f.shape) if d["uv"].ndim == 3 else f
                uv = d["uv"].reshape(-1, 2) if d["uv"].ndim == 3 else d["uv"]; v = f.ravel() if d["uv"].ndim == 3 else np.arange(len(d["p"]))
                cle = np.concatenate([v[:, None].astype(np.float64), np.round(uv, 5)], 1); _, un, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
                q = inv[q]; t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]) if q.shape[1] == 4 else q; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
                # Chaque triangle regarde du côté de ses normales : Godot éclaire à l'envers les faces retournées.
                g = d["p"][v[un[t]]]; dos = (np.cross(g[:, 1] - g[:, 0], g[:, 2] - g[:, 0]) * d["n"][v[un[t]]].sum(1)).sum(1) < 0; t[dos] = t[dos][:, ::-1]
                sert, r = np.unique(t, return_inverse=True); t = r.reshape(t.shape); un = un[sert]; s = v[un]
                lots.append((d["p"][s], d["n"][s], uv[un], d["o"][s], d["j"][s], d["w"][s])); tris.append(t + base); base += len(s)
            p, n, uv, o, j, w = (np.concatenate(x) for x in zip(*lots)); t = np.concatenate(tris); n = n / np.linalg.norm(n, axis=1, keepdims=True).clip(1e-9); uv = np.stack([uv[:, 0], 1 - uv[:, 1]], 1).astype(np.float32)
            w = np.round(w * 255).astype(int); w[np.arange(len(w)), w.argmax(1)] += 255 - w.sum(1); c = np.round(np.clip(o / (1.25 if m[:4] in ("Hair", "Sour") else 1), 0, 1) * 255).astype(np.uint8)
            j = np.where(w > 0, self.os[j], 0)
            at = {"POSITION": self.acces(vers_y(p).astype(np.float32), "VEC3", bornes=True, cible=34962), "NORMAL": self.acces(np.concatenate([np.round(vers_y(n) * 127), np.zeros((len(n), 1))], 1).astype(np.int8), "VEC3", True, cible=34962, pas=4), "TEXCOORD_0": self.acces(uv, "VEC2", cible=34962),
                "COLOR_0": self.acces(np.stack([c, c, c, np.full_like(c, 255)], 1), "VEC4", True, cible=34962), "JOINTS_0": self.acces(j.astype(np.uint8), "VEC4", cible=34962), "WEIGHTS_0": self.acces(w.astype(np.uint8), "VEC4", True, cible=34962)}
            if m == "Skin": at["TEXCOORD_1"] = at["TEXCOORD_0"]
            prim.append({"attributes": at, "indices": self.acces(t.ravel().astype(np.uint32 if len(p) > 65535 else np.uint16), "SCALAR", cible=34963), "material": self.matiere(m)})
        self.g["meshes"].append({"name": nom, "primitives": prim}); self.g["nodes"].append({"name": nom, "mesh": len(self.g["meshes"]) - 1, "skin": 0}); self.maille.append(len(self.g["nodes"]) - 1)
    def ecrire(self, chemin):
        g = self.g; g["nodes"].append({"name": "CharacterArmature", "children": self.maille + self.racines}); g["scenes"] = [{"name": "Scene", "nodes": [len(g["nodes"]) - 1]}]; g["scene"] = 0
        self.b += b"\0" * (-len(self.b) % 4); g["buffers"] = [{"byteLength": len(self.b)}]; j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
        open(chemin, "wb").write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(j) + len(self.b), len(j), 0x4E4F534A) + j + struct.pack("<II", len(self.b), 0x004E4942) + self.b)

# === Têtes ===================================================================
class Tetes:
    def __init__(self, sexe, C):
        self.C = C; self.sexe = sexe; self.uv = np.load(TRAVAIL + "/uv_%s.npy" % sexe).reshape(-1, 4, 2); self.mat = np.load(TRAVAIL + "/mat_%s.npy" % sexe); self.n = normales(C.r, C.f); self.j4, self.w4 = quatre(C.W)
        self.d = np.load(TRAVAIL + "/coiffures_%s.npz" % sexe); self.lu = {}
        self.haut = C.r[:, 2].max(); self.oeil = json.load(open(TRAVAIL + "/reperes_%s.json" % sexe))["oeil"][2]
    def peau(self, faces, ombre=None):
        C = self.C; return dict(p=C.r, n=self.n, f=C.f[faces], uv=self.uv[faces], o=np.ones(len(C.r)) if ombre is None else ombre, j=self.j4, w=self.w4)
    def suivre(self, p, n, barbe=None):
        """Poids des cheveux : la tête, puis le cou et le buste pour les mèches longues."""
        P = self.C.P; W = np.zeros((len(p), len(P.os))); i = P.os.index; h = rampe(p[:, 2], 1.40, 1.56); devant = p[:, 1] < -.085
        if barbe is not None: devant |= barbe
        h = np.where(devant & (np.abs(p[:, 0]) < .075), 1, h); c = rampe(p[:, 2], 1.36, 1.47); W[:, i("Head")] = h; W[:, i("Neck")] = (1 - h) * c; W[:, i("Chest")] = (1 - h) * (1 - c)
        j, w = quatre(W); return dict(p=P.appliquer(p, W), n=n, j=j, w=w)
    def cheveux(self, cle, matiere):
        d = {c: self.d["%s|%s" % (cle, c)] for c in "pnutf"}; return matiere, dict(self.suivre(d["p"], d["n"]), f=d["f"], uv=d["u"], o=np.clip(d["t"], 0, 1.25)), d["p"]
    def yeux(self):
        for g in "LR":
            me = bpy.data.meshes["oeil_%s_%s" % (self.sexe, g)]; co = lire(me); f = [list(q.vertices) for q in me.polygons]; f = np.array([(q + q[-1:])[:4] for q in f]); c = (co.min(0) + co.max(0)) / 2; R = (co.max(0) - co.min(0)).max() / 2
            q = (co - c) / R; n = q / np.linalg.norm(q, axis=1, keepdims=True); devant = n @ np.array([0, -1., 0]); k = self.suivre(co, n); a = .0060 / R
            iris = (np.hypot(n[f][:, :, 0], n[f][:, :, 2]).min(1) < a * 1.3) & (devant[f].min(1) > 0); ray = a  # l'iris est un calque rond posé sur le blanc
            yield "Eye", dict(k, f=f, uv=np.stack([.5 + n[:, 0] * .5, .5 + n[:, 2] * .5], 1), o=np.ones(len(co)))
            yield "Iris", dict(k, p=k["p"] + k["n"] * .00012, f=f[iris], uv=np.stack([.5 + n[:, 0] * .5 / ray, .5 + n[:, 2] * .5 / ray], 1), o=np.ones(len(co)))
    def tete(self, nom, coupe=None):
        C = self.C; coupe = coupe or COUPES[self.sexe].get(nom, nom); chapeau = CHAPEAUX[self.sexe].get(nom) if "+" not in nom else None
        L = [("Skin", self.peau(np.nonzero(self.mat == 0)[0]))] + list(self.yeux())
        m, k, _ = self.cheveux("sourcils", "Sourcils"); L.append((m, k)); m, k, _ = self.cheveux("cils", "Cils"); L.append((m, k))
        m, k, p = self.cheveux(coupe, "Hair")
        plan = self.plan(1.744, 1.700)
        if chapeau:
            pc = Piece(C); plan = getattr(self, chapeau)(pc, p, k["f"]) or plan
            for s in pc.s: b, n = quatre(s["W"]); q = self.suivre(s["p"], s["n"]); L.append((s["m"], dict(q, f=s["f"], uv=s["uv"], o=s["o"])))
        # Le haut des cheveux est une matière à part : le jeu le cache sous un chapeau.
        sous = (plan(p)[k["f"]] > 0).all(1); L.append(("Hair", dict(k, f=k["f"][~sous])))
        if sous.any(): L.append(("Hair_Dessous", dict(k, f=k["f"][sous])))
        if coupe + "#lien|p" in self.d: L.append((lambda x: x[:2])(self.cheveux(coupe + "#lien", "Gold" if "natte" in coupe or "barbe" in coupe else "Cuir_Lien")))
        return L
    # --- Chapeaux ------------------------------------------------------------
    CENTRE = np.array([0, -.005, 1.735])
    def enveloppe(self, dirs, voisins, marge, cheveux=None, f=None, doux=4):
        """Distance de la tête (et des cheveux) au centre, dans chaque direction ; tendue comme un tissu."""
        C = self.C; garde = C.co[C.f][:, :, 2].min(1) > 1.5; bv = [BVHTree.FromPolygons(C.co.tolist(), C.f[garde].tolist())]; r = np.zeros(len(dirs))
        if cheveux is not None: bv.append(BVHTree.FromPolygons(cheveux.tolist(), nets(f)))
        for b in bv:
            for i, d in enumerate(dirs):
                h = b.ray_cast(self.CENTRE + d * .5, -d, .5)
                if h[0] is not None: r[i] = max(r[i], .5 - h[3])
        r[r == 0] = np.median(r[r > 0]); r += marge; q = dirs * r[:, None]
        g = dirs @ dirs.T; r = np.maximum(r, np.where(g > .8, (q @ dirs.T).T * .97, 0).max(1)); r = flou(r, voisins, doux); return r
    def grille(self, lignes, col):
        i, j = np.meshgrid(np.arange(lignes - 1), np.arange(col), indexing="ij"); k = i * col + j; return np.concatenate([np.stack([k, k + col], -1).reshape(-1, 2), np.stack([i * col + j, i * col + (j + 1) % col], -1).reshape(-1, 2)])
    def dome(self, pc, matiere, avant, arriere, marge, lignes=16, col=64, haut=None):
        """Coiffe posée sur le crâne, au-dessus d'un plan penché (z devant, z derrière). Rend les rangées."""
        a = np.arange(col) * 2 * np.pi / col; D = []
        for s in np.linspace(0, 1, lignes):
            for t in a:
                z = (avant * (1 + np.cos(t)) + arriere * (1 - np.cos(t))) / 2 - self.CENTRE[2]; e0 = np.arctan2(z, .095); e = e0 + (np.pi / 2 - e0) * min(s, .985); D.append([np.sin(t) * np.cos(e), -np.cos(t) * np.cos(e), np.sin(e)])
        D = np.array(D); r = self.enveloppe(D, self.grille(lignes, col), marge); P = self.CENTRE + D * r[:, None]
        if haut: P = haut(P)
        R = P.reshape(lignes, col, 3); W = np.zeros((col, len(self.C.P.os))); W[:, 0] = 1; anneau(pc, matiere, R[::1], True, W, np.interp(np.arange(lignes), [0, 3], [.8, 1])); self.droit(pc); return R, W
    def droit(self, pc):
        s = pc.s[-1]; c = s["p"].mean(0)
        if ((s["p"] - c) * s["n"]).sum() < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def plan(self, avant, arriere, dy=.10): return lambda p: p[:, 2] - np.interp(p[:, 1], [-dy, dy], [avant, arriere])
    def bandana(self, pc, p, f, matiere="Toile_Chapeau", bords=(1.755, 1.675)):
        R, W = self.dome(pc, matiere, *bords, .009); s = pc.s[-1]; q = s["p"]; a = np.arctan2(q[:, 0], q[:, 1]); s["p"] = q + s["n"] * (np.sin(a * 9 + q[:, 2] * 60) * .0012 + np.maximum(0, np.cos(a)) * np.sin(q[:, 2] * 190) * .0016)[:, None]; s["n"] = normales(s["p"], s["f"]); m = len(R[0])
        d = R[0] - self.CENTRE; d[:, 2] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); anneau(pc, matiere, [R[0] - d * .004, R[0] + d * .003 - [0, 0, .003], R[0] + d * .0055 + [0, 0, .004], R[0] + d * .0045 + [0, 0, .012], R[0] + d * .003 + [0, 0, .020], R[1] + d * .000], True, W, np.array([.5, .8, 1, 1, .9, .8])); self.droit(pc)
        c = R[0][m // 2] + [0, .008, .006]; bloc(pc, matiere, [(.004, -.008), (.014, -.004), (.017, .004), (.012, .012), (.0005, .014)], c, np.array([0, 1, -.1]), (0, 0, 1), W[:1], echelle=(1.1, .9))
        for g, l in ((-1, .115), (1, .15)):
            t = np.linspace(-1, 1, 9); u = np.linspace(0, 1, 12); r = [np.stack([g * (.006 + .030 * x) + t * (.007 + .017 * x), np.full(9, c[1] + .004 + .022 * np.sin(x * 2.2)) + .005 * np.sin(t * 4 + x * 5 + g), c[2] - .004 - l * x + .012 * t * g * x], 1) for x in u]; anneau(pc, matiere, r, False, W[:9])
        return self.plan(1.750, 1.672)
    def bandana_cuir(self, pc, p, f): return self.bandana(pc, p, f, "Cuir_Chapeau")
    def bord(self, pc, matiere, base, W, large, onde, ep=.004):
        """Bord de chapeau : part de la coiffe et s'élargit."""
        d = base - base.mean(0); d[:, 2] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); a = np.arctan2(d[:, 0], -d[:, 1]); L = large(a) if callable(large) else np.full(len(a), large); R = []
        for s, h in [(x, ep / 2) for x in np.linspace(-.02, 1, 14)] + [(1.012, 0)] + [(x, -ep / 2) for x in np.linspace(1, -.02, 14)]: R.append(base + d * (L * s)[:, None] + np.stack([a * 0, a * 0, onde(a, max(s, 0)) + h], 1))
        anneau(pc, matiere, R, True, W, np.concatenate([np.full(15, 1.), np.full(14, .62)])); s = pc.s[-1]
        if s["n"][len(a) * 6][2] < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def ruban_(self, pc, matiere, R, W, h0, h1, ep=.003):
        """Ruban autour de la coiffe, entre deux rangées."""
        c = R.mean(1, keepdims=True); d = R - c; d[:, :, 2] = 0; d /= np.linalg.norm(d, axis=2, keepdims=True); z = np.linspace(0, len(R) - 1, len(R)); pt = lambda h, e: np.stack([np.stack([np.interp(h, z, (R + d * e)[:, i, k]) for k in range(3)]) for i in range(R.shape[1])])
        anneau(pc, matiere, [pt(h0, -.002), pt(h0, ep), pt((h0 + h1) / 2, ep * 1.3), pt(h1, ep), pt(h1, -.002)], True, W); self.droit(pc)
    def paille(self, pc, p, f):
        def haut(P): z = P[:, 2]; P[:, 2] = np.where(z > 1.80, 1.80 + (z - 1.80) * .92 + .02 * rampe(z, 1.80, 1.86), z); return P
        R, W = self.dome(pc, "Paille_Chapeau", 1.768, 1.725, .016, haut=haut); self.bord(pc, "Paille_Chapeau", R[0], W, lambda a: .125 + .012 * np.cos(a * 2 + .4) + .003 * np.sin(a * 23), lambda a, s: s * s * (.022 * np.cos(a * 2) - .012) + .004 * np.sin(a * 5 + 1) * s); self.ruban_(pc, "Toile_Chapeau", R, W, .4, 3.4); return self.plan(1.765, 1.722)
    def pointu(self, pc, p, f):
        def haut(P):
            u = np.clip((P[:, 2] - 1.775) / .10, 0, 1) ** 1.5; c = np.array([0, .005]); k = 1 - .10 * u; P[:, :2] = c + (P[:, :2] - c) * k[:, None]; h = u * .26; P[:, 2] += h; P[:, 1] += .10 * u ** 2.2; P[:, 0] += .035 * u ** 3; P[:, 2] -= .055 * u ** 4; return P
        R, W = self.dome(pc, "Laine_Chapeau", 1.770, 1.725, .016, lignes=26, haut=haut); s = pc.s[-1]; q = s["p"]; s["p"] = q + s["n"] * (.0035 * np.sin(q[:, 2] * 120 + np.arctan2(q[:, 0], q[:, 1]) * 2) * rampe(q[:, 2], 1.80, 1.86))[:, None]; s["n"] = normales(s["p"], s["f"])
        self.bord(pc, "Laine_Chapeau", R[0], W, lambda a: .135 + .01 * np.sin(a * 3 + 1), lambda a, s: -.030 * s * s + .014 * np.sin(a * 3 + .6) * s * s, .005); self.ruban_(pc, "Gold_Chapeau", R, W, .3, 2.6); return self.plan(1.766, 1.722)
    def couronne(self, pc, p, f):
        n = 128; a = np.arange(n) * 2 * np.pi / n; z = 1.785 - .018 * np.cos(a) * -1 - .02; L = []
        D = np.stack([np.sin(a), -np.cos(a), np.full(n, .28)], 1); D /= np.linalg.norm(D, axis=1, keepdims=True); r = self.enveloppe(D, np.stack([np.arange(n), (np.arange(n) + 1) % n], 1), .010, None, None, 12); base = self.CENTRE + D * r[:, None]; base[:, 2] = 1.772 + .012 * np.cos(a) ; d = D * [1, 1, 0]; d /= np.linalg.norm(d, axis=1, keepdims=True); base = base + d * .004
        t = (a * 8 / (2 * np.pi) + .5) % 1; fleur = np.where(np.abs(t - .5) < .26, np.cos((t - .5) / .26 * np.pi / 2) ** .55 * .040, .0) + .003 * np.cos(t * 4 * np.pi)
        lig = lambda e, h, k=0: base + d * (e + .012 * np.asarray(h)[..., None] / .06 if np.ndim(h) else e + .012 * h / .06) + np.stack([a * 0, a * 0, np.broadcast_to(h, n) * 1.], 1)
        W = np.zeros((n, len(self.C.P.os))); W[:, 0] = 1; E = .0022; R = [lig(-E, 0.), lig(E * 1.9, 0.), lig(E * 1.9, .005), lig(E, .007), lig(E, .018), lig(E * 1.9, .020), lig(E * 1.9, .024), lig(E, .026)] + [lig(E, .026 + fleur * s + .002) for s in (.35, .7, 1)] + [lig(-E, .026 + fleur * s + .002) for s in (1, .7, .35)] + [lig(-E, .026), lig(-E, .0)]
        anneau(pc, "Gold_Chapeau", R, True, W, np.array([.6, .9, 1, .8, .95, 1, 1, .85, 1, 1, 1, .8, .7, .65, .6, .55])); self.droit(pc)
        for k in range(8):
            i = int((k + .0) * 16 + 0) % n; bloc(pc, "Velours_Chapeau", [(.006, 0), (.0055, .003), (.003, .0052), (.0004, .0058)], (lig(E, .0125))[(i + 8) % n], d[(i + 8) % n], (0, 0, 1), W[:1]); bloc(pc, "Gold_Chapeau", [(.004, -.003), (.0055, 0), (.004, .004), (.0004, .0055)], (lig(E * .3, .026 + .041))[(i + 8) % n] + [0, 0, .004], d[(i + 8) % n], (0, 0, 1), W[:1])
        return None
    def lisere(self, pc, matiere, base, W, large, onde, e=.0028):
        """Galon cousu sur le tranchant d'un bord (mêmes formules que « bord »)."""
        d = base - base.mean(0); d[:, 2] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); a = np.arctan2(d[:, 0], -d[:, 1]); pt = lambda s, h: base + d * (large(a) * s)[:, None] + np.stack([a * 0, a * 0, onde(a, s) + h], 1)
        anneau(pc, matiere, [pt(.93, .0022), pt(.93, e + .001), pt(1.01, e + .001), pt(1.03, 0), pt(1.01, -e - .001), pt(.93, -e - .001), pt(.93, -.0022)], True, W); s = pc.s[-1]
        if s["n"][len(a) + 1][2] < 0: s["f"] = s["f"][:, ::-1]; s["uv"] = s["uv"][:, ::-1]; s["n"] = -s["n"]
    def plume(self, pc, matiere, c, vers, W, long=.26, large=.034):
        """Plume : une tige courbe et deux rangs de barbes qui frisent au bout."""
        c = np.asarray(c, float); vers = np.asarray(vers, float) / np.linalg.norm(vers); cote = np.cross(vers, [0, 0, 1]); cote /= np.linalg.norm(cote); u = np.linspace(0, 1, 40); t = np.linspace(-1, 1, 11); R = []
        r = np.random.default_rng(int(large * 1e4)); tige = np.array([c + vers * long * x + np.array([0, 0, 1]) * (.09 * np.sin(x * 2.5) - .05 * x * x) for x in u]); haut = np.array([0, 0, 1.])
        anneau(pc, matiere, [np.array([o + (cote * np.cos(q) + haut * np.sin(q)) * .0016 * (1 - .8 * x) for q in np.linspace(0, 2 * np.pi, 5)[:4]]) for o, x in zip(tige, u)], True, W[:4], .7)
        for x in np.linspace(.06, 1, 85):  # une barbe après l'autre, de chaque côté
            o = np.array([np.interp(x, u, tige[:, k]) for k in range(3)]); av = np.array([np.interp(min(x + .03, 1), u, tige[:, k]) - np.interp(max(x - .03, 0), u, tige[:, k]) for k in range(3)]); av /= np.linalg.norm(av)
            for s in (-1, 1):
                l = large * np.interp(x, [0, .10, .45, .85, 1], [.45, .9, 1.15, .9, .5]) * r.uniform(.85, 1.12); q = o.copy(); d = cote * s * (1 - .55 * x) + av * (.35 + .8 * x) + haut * .25; L = []; ep = av * long / 85 * 1.0
                for k in range(6):
                    v = k / 5; e = ep * (1 - v) ** .6 + av * .0002; L.append(np.array([q - e, q + e])); d = d / np.linalg.norm(d) - haut * (.16 + .42 * v) + av * r.normal(0, .06); q = q + d / np.linalg.norm(d) * l / 5
                anneau(pc, matiere, L, False, W[:2], np.interp(np.arange(6), [0, 5], [.7, 1]))
    def objet(self, n):
        """Chapeaux que le joueur achète : bandeau, bonnet de cuir, bonnet de marin, tricorne, chapeau de capitaine."""
        pc = Piece(self.C); rien = (pc, None, None); co = lambda q: np.arctan2(q[:, 0], -q[:, 1])
        def froisser(f): s = pc.s[-1]; s["p"] = s["p"] + s["n"] * f(s["p"])[:, None]; s["n"] = normales(s["p"], s["f"])
        if n == 6: self.couronne(*rien)
        if n == 1: self.bandana(*rien, bords=(1.748, 1.706))
        if n == 2:
            R, W = self.dome(pc, "Cuir_Chapeau", 1.750, 1.700, .013); froisser(lambda q: .0016 * np.sin(q[:, 2] * 85 + co(q) * 3) - .0022 * np.exp(-(np.abs(np.sin(co(q) * 2)) / .05) ** 2)); self.ruban_(pc, "Cuir_Chapeau", R, W, .1, 2.6, .004)
            for k in range(0, 64, 8): bloc(pc, "Gold_Chapeau", [(.0036, 0), (.003, .0015), (.0004, .0026)], R[1][k] + (R[1][k] - self.CENTRE) * [1, 1, 0] / np.linalg.norm((R[1][k] - self.CENTRE)[:2]) * .0055, (R[1][k] - self.CENTRE) * [1, 1, 0], (0, 0, 1), W[:1])
        if n == 3:
            def haut(P): z = P[:, 2]; u = np.clip((z - 1.80) / .06, 0, 1); P[:, 2] += .030 * u; P[:, 1] += .022 * u * u; return P
            R, W = self.dome(pc, "Laine_Chapeau", 1.748, 1.704, .015, lignes=24, col=192, haut=haut); froisser(lambda q: .0014 * np.cos(co(q) * 48) * np.clip((1.885 - q[:, 2]) / .03, 0, 1) + .003 * np.sin(q[:, 2] * 70 + co(q) * 2) * rampe(q[:, 2], 1.80, 1.84))
            d = R[0] - self.CENTRE; d[:, 2] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); a = co(d); c = .0011 * np.cos(a * 48); L = [R[0] + d * (e + c * (e > .003))[:, None] + [0, 0, h] for e, h in ((-.003, .004), (.003, -.004), (.009, -.003), (.0115, .004), (.0115, .022), (.0095, .032), (.005, .034), (.000, .030)) for e in [np.full(len(a), e)]]
            anneau(pc, "Laine_Chapeau", L, True, W, np.array([.5, .8, 1, 1, 1, 1, .8, .6])); self.droit(pc)
        if n in (4, 5):
            def haut(P): z = P[:, 2]; u = rampe(z, 1.79, 1.83); P[:, 2] = np.where(z > 1.80, 1.80 + (z - 1.80) * .8 + (.028 if n == 4 else .044) * u, z); return P
            m = "Cuir_Chapeau" if n == 4 else "Velours_Chapeau"; R, W = self.dome(pc, m, 1.754, 1.716, .016, col=128, haut=haut)
            if n == 4: k = lambda a: ((1 + np.cos(3 * a)) / 2) ** 1.4; large = lambda a: .040 + .095 * k(a); onde = lambda a, s: s ** 1.4 * (.082 - .060 * k(a)) + .002 * np.sin(a * 7 + 1) * s
            else: large = lambda a: .150 + .018 * np.cos(a * 2 + .3) - .045 * np.clip(np.sin(a), 0, 1) ** 2; onde = lambda a, s: s * s * (.018 * np.sin(a) ** 2 - .016 + .095 * np.clip(np.sin(a), 0, 1) ** 3) + .005 * np.sin(a * 4 + 1) * s
            self.bord(pc, m, R[0], W, large, onde); self.lisere(pc, "Gold_Chapeau", R[0], W, large, onde); self.ruban_(pc, "Gold_Chapeau" if n == 5 else "Toile_Chapeau", R, W, .5, 3.2)
            if n == 5:
                e = R[3][32]; g = 1 if e[0] > 0 else -1; b = e + [g * .010, 0, 0]; self.plume(pc, "Plume_Chapeau", b, (g * .12, 1, .12), W); self.plume(pc, "Toile_Chapeau", b + [g * .004, -.012, -.004], (g * .30, 1, .05), W, .19, .026); bloc(pc, "Gold_Chapeau", [(.013, 0), (.0135, .003), (.010, .0055), (.004, .0065), (.0004, .008)], b + [g * .002, 0, 0], np.array([g, 0, 0]), (0, 0, 1), W[:1])
        L = []
        for s in pc.s: L.append((s["m"], dict(self.suivre(s["p"], s["n"]), f=s["f"], uv=s["uv"], o=s["o"])))
        return L
    def capuche(self, pc, p, f):
        nf, nt = 73, 22; F = np.radians(np.linspace(-138, 138, nf)); D = []
        for s in np.linspace(0, 1, nt):
            for q in F: th = np.radians(np.interp(s, [0, 1], [74 - 6 * np.cos(q), 176])); D.append([np.sin(th) * np.sin(q), -np.cos(th), np.sin(th) * np.cos(q)])
        D = np.array(D); i, j = np.meshgrid(np.arange(nt), np.arange(nf), indexing="ij"); k = i * nf + j; e = np.concatenate([np.stack([k[:-1], k[1:]], -1).reshape(-1, 2), np.stack([k[:, :-1], k[:, 1:]], -1).reshape(-1, 2)])
        r = self.enveloppe(D, e, .014, p, f, 6); P = self.CENTRE + D * r[:, None]; R = P.reshape(nt, nf, 3); s = np.linspace(0, 1, nt)[:, None]
        # Le tissu retombe un peu en pointe derrière et baille autour du visage.
        R[:, :, 1] += .035 * s ** 3 * np.maximum(0, np.cos(F))[None] ; R = R + (np.sin(F * 11)[None] * .0025 * (1 - s) + np.sin(F * 6 + s * 9) * .002)[..., None] * D.reshape(nt, nf, 3); W = np.zeros((nf, len(self.C.P.os))); W[:, 0] = 1
        dd = D.reshape(nt, nf, 3); L = [R[2] - dd[2] * .004, R[1] - dd[1] * .004, R[0] - dd[0] * .003, R[0] - [0, .003, 0]] + list(R); anneau(pc, "Laine_Chapeau", L, False, W, np.concatenate([[.4, .5, .7, .9], np.ones(nt)])); self.droit(pc)
        # Collet : du bas de la capuche aux épaules.
        b = np.concatenate([R[:, 0], R[::-1][1:, -1]]); a = np.arctan2(b[:, 0], b[:, 1]); o = np.argsort(a); b = b[o]; a = a[o]; g = np.linspace(-np.pi * .86, np.pi * .86, 61); b = np.stack([np.interp(g, a, b[:, c]) for c in range(3)], 1); C = self.C; Z = []
        for u in np.linspace(0, 1, 12):
            l = []
            for q, t in zip(b, g):
                h = np.array([np.sin(t), np.cos(t), 0]); z = q[2] + .01 - (q[2] - 1.475 + .015 * np.cos(t * 2)) * u; r0 = np.hypot(q[0], q[1] - .0); c = C.bvh.ray_cast(np.array([0, 0, z]) + h * .5, -h, .5); rb = .5 - c[3] if c[0] is not None else 0; l.append(np.array([0, 0, z]) + h * max(r0 * .93 + .030 * u, min(rb, .13) + .018 + .008 * np.sin(t * 7) * u))
            Z.append(flouligne(np.array(l), False, 2))
        anneau(pc, "Laine_Chapeau", Z, False, np.zeros((61, len(C.P.os))) + W[0], np.linspace(.75, 1, 12)); self.droit(pc); th = np.cos(np.radians(80))
        return lambda q: (lambda v: th * 1. - (-(v[:, 1]) / np.linalg.norm(v, axis=1)) - .05)(q - self.CENTRE)

def quatre(W):
    j = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, j, 1); return j, w / w.sum(1, keepdims=True).clip(1e-9)

def alleger(k, garde=7000):
    """Moins de triangles là où le relief n'en demande pas ; les attributs sont relus sur la pièce d'origine."""
    q = np.asarray(k["f"]); f, u = (q, k["uv"]) if q.shape[1] == 3 else (np.concatenate([q[:, :3], q[:, [0, 2, 3]]]), np.concatenate([k["uv"][:, :3], k["uv"][:, [0, 2, 3]]]))
    bon = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2]); f = f[bon]; u = u[bon]
    if len(f) <= garde: return k
    me = bpy.data.meshes.new("a"); me.from_pydata(k["p"].tolist(), [], f.tolist()); me.uv_layers.new(name="u").data.foreach_set("uv", u.astype(np.float32).ravel())
    o = bpy.data.objects.new("a", me); bpy.context.collection.objects.link(o); m = o.modifiers.new("d", "DECIMATE"); m.ratio = max(garde / len(f), .5); m.use_collapse_triangulate = True
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); nl = len(e.loops); lv = np.zeros(nl, int); e.loops.foreach_get("vertex_index", lv); P = np.zeros(len(e.vertices) * 3); e.vertices.foreach_get("co", P); P = P.reshape(-1, 3); U = np.zeros(nl * 2); e.uv_layers[0].data.foreach_get("uv", U); U = U.reshape(-1, 2); T = np.zeros(len(e.loop_triangles) * 3, int); e.loop_triangles.foreach_get("loops", T)
    arbre = KDTree(len(k["p"])); [arbre.insert(q, n) for n, q in enumerate(k["p"])]; arbre.balance(); v = np.array([arbre.find(q)[1] for q in P]); T = T.reshape(-1, 3)
    bpy.data.objects.remove(o); return dict({x: k[x][v] for x in k if x not in ("p", "f", "uv")}, p=P, f=lv[T], uv=U[T])

# === Assemblage ==============================================================
def exporter(sexe, noms=()):
    ouvrir(); C = Corps(sexe); T = Tetes(sexe, C); fin = lambda nom, F: (F.ecrire(SORTIE % (sexe, nom)), print("GLB", sexe, nom, os.path.getsize(SORTIE % (sexe, nom)) // 1024, "Ko", flush=True))
    for nom in noms or TENUES[sexe] + AJOUTS[sexe] + ["Accessoires"]:
        F = Fichier(sexe, C)
        if nom == "Accessoires":
            for n in range(1, 7): F.maillage("Chapeau_%d" % n, T.objet(n))
            for a in ["Gants_%d" % n for n in range(1, 6)] + ["Echarpe"]:
                d = np.load(TRAVAIL + "/tenues/%s_Acc_%s.npz" % (sexe, a)); F.maillage(a, [(q.split("|")[1], {x: d[q[:-1] + x] for x in ("p", "n", "f", "uv", "o", "j", "w")}) for q in d.files if q.endswith("|p")])
            fin(nom, F); continue
        fichier = nom.replace("+", "_")
        if nom in TENUES[sexe]:
            for partie in ("Body", "Legs", "Feet"):
                c = TRAVAIL + "/tenues/%s_%s_%s.npz" % (sexe, nom, partie)
                if not os.path.exists(c): print("MANQUE", c); continue
                d = np.load(c); L = []; k = d["peau"] if "peau" in d.files else np.zeros(0, int); k = k[T.mat[k] == 1]
                if len(k): L.append(("Skin", T.peau(k, d["ombre"])))
                for q in d.files:
                    if q.endswith("|p"): i, m, _ = q.split("|"); L.append((m, alleger({x: d["%s|%s|%s" % (i, m, x)] for x in ("p", "n", "f", "uv", "o", "j", "w")})))
                L.sort(key=lambda x: x[0] == "Skin"); F.maillage("%s_%s" % (nom, partie), L)
        F.maillage(fichier + "_Head", T.tete(nom)); fin(fichier, F)

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; exporter(a[0], a[1:])
