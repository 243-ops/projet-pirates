"""Étape 1 : corps humain (Blender Studio Human Base Meshes, CC0) -> poids et passage dans la pose du squelette du jeu.
blender -b human_base_meshes_bundle.blend -P 1_corps.py   (dossier de travail : $TRAVAIL)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *

def fabriquer(sexe):
    nom, k = SEXES[sexe]
    o = bpy.data.objects["GEO-body_%s_realistic" % nom]
    if o.name not in bpy.context.scene.objects: bpy.context.scene.collection.objects.link(o)
    o.hide_viewport = False; o.hide_set(False); o.location = (0, 0, 0)
    base = o.data.copy(); co = lire(base) * k; ecrire(base, co); fs = zones(base)
    faces = [np.array(p.vertices[:]) for p in base.polygons]
    par = {s: np.unique(np.concatenate([faces[i] for i in np.where(fs == s)[0]])) for s in np.unique(fs)}
    bord = lambda a, b: co[np.intersect1d(np.concatenate([par[i] for i in a]), np.concatenate([par[i] for i in b]))].mean(0)
    # --- Articulations du corps (côté gauche, x > 0)
    def tranche(s, z, e=0.02):
        v = co[par[s]]; v = v[abs(v[:, 2] - z * k) < e * k]; return (v.min(0) + v.max(0)) / 2
    J = {}
    J["UpperLeg.L"] = np.array([0.092 * k, 0.005 * k, 0.885 * k])
    J["LowerLeg.L"] = bord([24], [15]) + np.array([0, 0, .01])
    J["Foot.L"] = bord([15], [14]) + np.array([0, 0.0, 0.0])
    J["orteils"] = bord([25], [46, 48, 52, 56, 60])
    d = co[par[21]]; h = d[d[:, 2] > d[:, 2].max() - 0.06 * k]
    J["UpperArm.L"] = np.array([h[:, 0].mean(), h[:, 1].mean(), 0]) ; J["UpperArm.L"][2] = d[:, 2].max() - 0.035 * k
    J["UpperArm.L"][0] = (0.158 if sexe == "hommes" else 0.138) * k
    J["LowerArm.L"] = bord([21], [12]); J["Wrist.L"] = bord([12], [9])
    for doigt, (p, m, dd, ongle) in {"Index": (76, 77, 78, 79), "Middle": (72, 73, 74, 75), "Ring": (68, 69, 70, 71), "Pinky": (64, 65, 66, 67)}.items():
        a = bord([9], [p]); b = bord([p], [m]); c = bord([m], [dd]); bout = co[par[dd]][co[par[dd]][:, 2].argmin()]
        J[doigt + "2.L"] = a + (a - b) * 0.55; J[doigt + "3.L"] = b; J[doigt + "4.L"] = c; J[doigt + "5.L"] = bout
    a = bord([9], [80]); b = bord([80], [81]); c = bord([81], [82]); bout = co[par[82]][co[par[82]][:, 1].argmin()]
    J["Thumb1.L"] = a + (a - b) * 0.6; J["Thumb2.L"] = b; J["Thumb3.L"] = c; J["Thumb4.L"] = bout
    # --- Squelette du jeu au repos
    bpy.ops.import_scene.gltf(filepath=PROJET + "/assets/quaternius/%s-modulaires/Adventurer.gltf" % sexe, bone_heuristic="BLENDER")
    arm = [x for x in bpy.context.selected_objects if x.type == "ARMATURE"][0]
    R = {b.name: np.array(arm.matrix_world @ b.head_local) for b in arm.data.bones}
    for x in list(bpy.context.selected_objects): bpy.data.objects.remove(x)
    # Jambes de femme trop longues : tout le bas est réduit (les pistes de position le seront aussi dans le jeu).
    s = J["UpperLeg.L"][2] / R["UpperLeg.L"][2] if sexe == "femmes" else 1.0
    if s != 1.0:
        for n in R:
            if n in ("Root", "Body", "Hips", "Abdomen") or "Leg" in n or n[:4] == "Foot" or n[:2] == "PT": R[n] = R[n] * s
    Aff = {}  # os -> (3x3, translation) : pose A -> repos
    un = (np.eye(3), np.zeros(3))
    torse = ["Body", "Abdomen", "Torso", "Chest", "Neck", "Head", "Shoulder.L"]
    for n in torse: Aff[n] = un
    def segment(n, a, b, ra, rb, etire=True):
        q = tourner(b - a, rb - ra); l = np.linalg.norm(rb - ra) / np.linalg.norm(b - a) if etire else 1.0
        u = (rb - ra) / np.linalg.norm(rb - ra)
        M = (np.eye(3) + (l - 1) * np.outer(u, u)) @ q
        Aff[n] = (M, ra - M @ a)
    ap = lambda n, p: Aff[n][0] @ p + Aff[n][1]
    # Jambes : les longueurs du jeu ; le pied reste à plat, tourné vers l'avant.
    cheville = J["Foot.L"]; pied = R["Foot.L"].copy(); genou = R["LowerLeg.L"]
    t = (genou[2] - cheville[2]) / (genou[2] - pied[2]); cible = genou + (pied - genou) * t
    decale = J["UpperLeg.L"] - R["UpperLeg.L"]
    segment("UpperLeg.L", J["UpperLeg.L"], J["LowerLeg.L"], R["UpperLeg.L"] + decale * np.array([.3, 1, .0]), genou + np.array([0, .035, 0]))
    segment("LowerLeg.L", J["LowerLeg.L"], cheville, genou + np.array([0, .035, 0]), cible + np.array([0, .03, 0]))
    v = J["orteils"] - cheville; a = np.arctan2(v[0], -v[1]) - np.radians(7)
    Z = np.array(Matrix.Rotation(-a, 3, "Z")); Aff["Foot.L"] = (Z, cible + np.array([0, .03, 0]) - Z @ cheville)
    # Bras : vraies longueurs, directions du jeu.
    R["UpperArm.L"] = J["UpperArm.L"].copy()
    for n, m in (("UpperArm.L", "LowerArm.L"), ("LowerArm.L", "Wrist.L")):
        u = {"UpperArm.L": np.array([1, 0.02, 0]), "LowerArm.L": np.array([1, -.1, 0])}[n]; u /= np.linalg.norm(u)
        R[m] = R[n] + u * np.linalg.norm(J[m] - J[n]) * 0.96
        segment(n, J[n], J[m], R[n], R[m])
    # Main : à plat, doigts dans le prolongement.
    q = tourner(J["Middle2.L"] - J["Wrist.L"], np.array([1, 0, 0.03]))
    trav = q @ (J["Index2.L"] - J["Pinky2.L"]); ang = np.arctan2(trav[2], -trav[1])
    q = np.array(Matrix.Rotation(ang, 3, "X")) @ q
    Aff["Wrist.L"] = (q, R["Wrist.L"] - q @ J["Wrist.L"])
    for f in ("Index", "Middle", "Ring", "Pinky"):
        R[f + "1.L"] = R["Wrist.L"] + np.array([.028, 0, 0]); R[f + "2.L"] = ap("Wrist.L", J[f + "2.L"])
        for i in (2, 3, 4):
            a, b = J[f + "%d.L" % i], J[f + "%d.L" % (i + 1)]
            u = np.array([1, {"Index": -.08, "Middle": 0, "Ring": .06, "Pinky": .14}[f], 0.0]); u /= np.linalg.norm(u)
            R[f + "%d.L" % (i + 1)] = R[f + "%d.L" % i] + u * np.linalg.norm(b - a)
            segment(f + "%d.L" % i, a, b, R[f + "%d.L" % i], R[f + "%d.L" % (i + 1)])
    for i in (1, 2, 3): R["Thumb%d.L" % i] = ap("Wrist.L", J["Thumb%d.L" % i])
    for i in (1, 2, 3): Aff["Thumb%d.L" % i] = Aff["Wrist.L"]
    mi = np.array([-1, 1, 1.])
    for n in list(Aff):
        if n.endswith(".L"): M, t = Aff[n]; Aff[n[:-1] + "R"] = (np.diag(mi) @ M @ np.diag(mi), t * mi)
    for n in list(R):
        if n.endswith(".L") and n[:-1] + "R" in R: R[n[:-1] + "R"] = R[n] * mi
    for n in list(J):
        if n.endswith(".L"): J[n[:-1] + "R"] = J[n] * mi
    # --- Poids par diffusion de chaleur, sur le corps en pose A
    ad = bpy.data.armatures.new("os"); ao = bpy.data.objects.new("os", ad); bpy.context.scene.collection.objects.link(ao)
    bo = bpy.data.objects.new("base", base); bpy.context.scene.collection.objects.link(bo)
    bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode="EDIT")
    m = lambda x, y, z: np.array([x, y, z]) * k
    seg = {"Body": (m(0, -.0, .87), m(0, .0, .96)), "Abdomen": (m(0, .0, .96), m(0, .0, 1.09)), "Torso": (m(0, .0, 1.09), m(0, .01, 1.26)), "Chest": (m(0, .01, 1.26), m(0, .0, 1.42)),
           "Neck": (m(0, -.005, 1.42), m(0, -.03, 1.5)), "Head": (m(0, -.03, 1.5), m(0, -.05, 1.66))}
    for c in ("L", "R"):
        g = lambda n: J[n + "." + c]; sx = 1 if c == "L" else -1
        seg["Shoulder." + c] = (m(sx * .04, -.03, 1.375), g("UpperArm") - np.array([sx * .025, 0, 0])); seg["UpperArm." + c] = (g("UpperArm"), g("LowerArm")); seg["LowerArm." + c] = (g("LowerArm"), g("Wrist"))
        seg["Wrist." + c] = (g("Wrist"), g("Middle2")); seg["UpperLeg." + c] = (g("UpperLeg"), g("LowerLeg")); seg["LowerLeg." + c] = (g("LowerLeg"), g("Foot"))
        seg["Foot." + c] = (g("Foot"), J["orteils"] * (1 if c == "L" else mi))
        for f in ("Index", "Middle", "Ring", "Pinky"):
            for i in (2, 3, 4): seg["%s%d.%s" % (f, i, c)] = (g("%s%d" % (f, i)), g("%s%d" % (f, i + 1)))
        for i in (1, 2, 3): seg["Thumb%d.%s" % (i, c)] = (g("Thumb%d" % i), g("Thumb%d" % (i + 1)))
    for n, (a, b) in seg.items():
        e = ad.edit_bones.new(n); e.head = a; e.tail = b
    bpy.ops.object.mode_set(mode="OBJECT"); bpy.ops.object.select_all(action="DESELECT")
    bo.select_set(True); ao.select_set(True); bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    os_ = sorted(seg); W = np.zeros((len(co), len(os_)))
    idx = {g.index: os_.index(g.name) for g in bo.vertex_groups}
    for v in base.vertices:
        for g in v.groups: W[v.index, idx[g.group]] = g.weight
    vides = (W.sum(1) < 1e-4).sum()
    aretes = voisins(base)
    # La tête entière suit l'os de la tête (yeux et bouche compris).
    tete = rampe(co[:, 2] - 0.35 * (co[:, 1] + .03 * k), 1.455 * k, 1.51 * k) * (abs(co[:, 0]) < .12 * k)
    W = flou(W, aretes, 3)
    W *= (1 - tete)[:, None]; W[:, os_.index("Head")] += tete
    W[W.sum(1) < 1e-4, os_.index("Chest")] = 1
    W /= W.sum(1, keepdims=True)
    print("CORPS", sexe, "sommets sans poids", vides, {n: J[n].round(3).tolist() for n in ("LowerArm.L", "Wrist.L", "LowerLeg.L", "Foot.L", "Middle2.L")}, {n: R[n].round(3).tolist() for n in ("UpperArm.L", "LowerArm.L", "Wrist.L", "Middle2.L", "Middle4.L")})
    np.savez(TRAVAIL + "/rig_%s.npz" % sexe, W=W, os=np.array(os_), co=co, M=np.array([Aff[n][0] for n in os_]), T=np.array([Aff[n][1] for n in os_]),
             bas=s, repos_noms=np.array(list(R)), repos=np.array(list(R.values())), J=json.dumps({n: v.tolist() for n, v in J.items()}))
    # --- Niveaux de détail : 1 pour le jeu, 3 pour photographier le relief
    for niveau in (1, 3):
        o.modifiers[0].levels = niveau; bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        me.name = "corps_%s_%d" % (sexe, niveau); ecrire(me, lire(me) * k); me.use_fake_user = True
        # Poids du niveau de base transmis aux points ajoutés.
        if niveau == 1:
            from mathutils.kdtree import KDTree
            w = np.zeros((len(me.vertices), len(os_))); w[:len(co)] = W
            nb = len(co); ne = len(base.edges); ar = voisins(base)
            e1 = voisins(me); reste = np.ones(len(w), bool); reste[:nb] = False
            # arêtes puis faces : moyenne des voisins déjà connus, deux passes
            for _ in range(2):
                s1 = np.zeros_like(w); c1 = np.zeros(len(w)); ok = w.sum(1) > 0
                for a, b in ((0, 1), (1, 0)):
                    g = ok[e1[:, b]]; np.add.at(s1, e1[g, a], w[e1[g, b]]); np.add.at(c1, e1[g, a], 1)
                n = ~ok & (c1 > 0); w[n] = s1[n] / c1[n][:, None]
            w = flou(w, e1, 2); w /= w.sum(1, keepdims=True)
            np.save(TRAVAIL + "/poids_%s.npy" % sexe, w.astype(np.float32))
        print("NIVEAU", niveau, len(me.vertices))
    for e in o.children:
        if e.type == "MESH":
            m2 = e.data.copy(); m2.name = "oeil_%s_%s" % (sexe, "L" if e.name.endswith("L") else "R"); m2.use_fake_user = True
            M = e.matrix_local.copy() if False else (o.matrix_world.inverted() @ e.matrix_world)
            c = lire(m2); ecrire(m2, (c @ np.array(M.to_3x3()).T + np.array(M.translation)) * k)
            print("OEIL", m2.name, lire(m2).mean(0).round(4), np.ptp(lire(m2), axis=0).round(4))

bpy.context.view_layer.update()
for s in SEXES: fabriquer(s)
for me in list(bpy.data.meshes):
    if not me.name.startswith(("corps_", "oeil_")): me.user_clear() if False else None
bpy.data.libraries.write(TRAVAIL + "/corps.blend", {m for m in bpy.data.meshes if m.name.startswith(("corps_", "oeil_"))})
