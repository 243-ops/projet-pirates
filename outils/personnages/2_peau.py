"""Étape 2 : textures de peau (relief photographié sur le corps très fin, teintes neutres) et yeux.
blender -b -P 2_peau.py -- hommes femmes yeux"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *
SORTIE = PROJET + "/assets/corps/textures/"; os.makedirs(SORTIE, exist_ok=True)
TAILLE = 2048

def ranger_uv(me):
    """Tête : moitié droite à gauche de l'image, moitié gauche à droite. Corps : 4x3 cases, les deux côtés partagés."""
    u = uvs(me); ls = np.array([q.loop_start for q in me.polygons]); lt = np.array([q.loop_total for q in me.polygons])
    c = np.array([u[a:a + t].mean(0) for a, t in zip(ls, lt)]) if len(ls) < 100000 else np.add.reduceat(u, ls)[:] / lt[:, None]
    tu = c[:, 0].astype(int); tv = c[:, 1].astype(int); gauche = tv >= 2; haut = tv % 2
    mat = np.where((tu == 0) & (haut == 0) | (tu == 1) & (haut == 0), 0, 1)
    f = np.repeat(np.arange(len(ls)), lt); loc = u - np.floor(c)[f]
    n = loc.copy(); T = mat[f] == 0; bouche = T & (tu[f] == 1)
    n[bouche] = np.array([.8, .32]) + (loc[bouche] - np.array([1.05 - 1, .2])) * np.array([.7, .45])
    n[T, 0] = n[T, 0] / 2 + np.where(gauche[f][T], .5, 0)
    cases = {(0, 1): 0, (1, 1): 1, (2, 0): 2, (2, 1): 3, (3, 0): 4, (4, 0): 5, (5, 0): 6, (6, 0): 7, (7, 0): 8, (8, 0): 9}
    k = np.array([cases.get((a, b), 0) for a, b in zip(tu, haut)])[f][~T]
    n[~T] = (loc[~T] + np.stack([k % 4, k // 4], 1)) / np.array([4, 3])
    me.uv_layers[0].data.foreach_set("uv", n.ravel()); me.polygons.foreach_set("material_index", mat); return gauche

def bruit(p, graine, pas):
    """Bruit doux en 3D (valeurs -1..1)."""
    from mathutils import noise
    q = p / pas + graine * 17.3; g = np.floor(q).astype(int); f = q - g; f = f * f * (3 - 2 * f); r = 0
    h = lambda a: ((np.sin(a[:, 0] * 127.1 + a[:, 1] * 311.7 + a[:, 2] * 74.7) * 43758.5453) % 1) * 2 - 1
    for i in range(8):
        d = np.array([i & 1, i >> 1 & 1, i >> 2]); r = r + h(g + d) * np.prod(np.where(d, f, 1 - f), axis=1)
    return r

def peindre(me, sexe, k):
    """Teinte neutre (multipliée ensuite par la couleur de peau) et brillance, calculées sur chaque point fin."""
    co = lire(me); no = np.empty(len(co) * 3); me.vertices.foreach_get("normal", no); no = no.reshape(-1, 3); a = voisins(me)
    creux1 = ((flou(co, a, 6) - co) * no).sum(1); creux2 = ((flou(co, a, 40) - co) * no).sum(1)
    c1 = np.clip(creux1 / 0.00035, -1, 1); c2 = np.clip(creux2 / 0.0016, -1, 1)
    p = co / k; x = abs(p[:, 0]); y = p[:, 1]; z = p[:, 2]
    # Repères du visage lus sur le modèle : z des yeux, bouche, nez.
    oz = lire(bpy.data.meshes["oeil_%s_L" % sexe]).mean(0) / k; fs = zones(me)
    fb = np.unique(np.concatenate([np.array(me.polygons[i].vertices[:]) for i in np.where((fs == 8) | (fs == 7))[0][::7]]))
    b = p[fb]; bz = b[b[:, 1] < np.quantile(b[:, 1], .04)][:, 2].mean(); by = b[:, 1].min(); bx = np.quantile(abs(b[:, 0]), .995)
    nez = p[(x < .004) & (z > bz + .01) & (z < oz[2])]; nez = nez[nez[:, 1].argmin()]
    print("REPERES", sexe, "yeux", oz.round(3), "bouche", round(bz, 4), round(by, 4), round(bx, 4), "nez", nez.round(3))
    g = lambda cx, cy, cz, r: np.exp(-(((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / r ** 2))
    tete = rampe(z, 1.40, 1.46) * (x < .12)
    rouge = np.zeros(len(p))
    rouge += 1.0 * g(0, nez[1] + .004, nez[2], .017) + .55 * g(.015, nez[1] + .02, nez[2] - .002, .012)
    rouge += .65 * g(.045, by + .035, (nez[2] + oz[2]) / 2 - .008, .024) + .9 * g(.083, -.045 / k, oz[2] - .02, .03) * (x > .068)
    rouge += .35 * g(0, by + .005, bz - .035, .018) + .35 * g(oz[0], oz[1] - .005, oz[2] - .012, .012)
    cerne = g(oz[0] - .003, oz[1] - .008, oz[2] - .016, .009)
    # Jointures, coudes, genoux, bouts des doigts, pieds.
    J = {n: np.array(v) / k for n, v in json.loads(str(np.load(TRAVAIL + "/rig_%s.npz" % sexe)["J"])).items()}
    for n in ("Index", "Middle", "Ring", "Pinky"):
        for i, r in ((2, .012), (3, .009), (4, .007), (5, .009)): rouge += .55 * g(*J["%s%d.L" % (n, i)], r)
    rouge += .6 * g(*J["Thumb3.L"], .01) + .6 * g(*J["Thumb4.L"], .01) + .5 * g(J["LowerArm.L"][0], J["LowerArm.L"][1] + .03, J["LowerArm.L"][2], .035) + .45 * g(J["LowerLeg.L"][0], J["LowerLeg.L"][1] - .05, J["LowerLeg.L"][2], .04)
    rouge += .45 * rampe(z, .06, .0) + .25 * rampe(-no[:, 2], .3, 1) * (z < .05)
    rouge = np.clip(rouge, 0, 1.1)
    # Lèvres : bande autour de la fente de la bouche, dessin par le relief.
    t = np.clip(x / bx, 0, 1); coin = by + .5 * bx * t ** 2.2 * .55
    haut = (.0085 if sexe == "hommes" else .0100) * (1 - t ** 2.6) * (1 - .22 * np.exp(-(x / .0035) ** 2)); bas = (.0110 if sexe == "hommes" else .0125) * (1 - t ** 2.4)
    dz = z - bz
    lev = np.where(dz > 0, 1 - rampe(dz, haut * .82, haut * 1.12 + .0006), 1 - rampe(-dz, bas * .82, bas * 1.1 + .0006)) * (1 - rampe(x, bx * .50, bx * .74)) * (y < by + .022)
    dedans = np.isin(np.arange(len(p)), fb) & (y > by + .008)
    grain = bruit(p, 1, .0022) * .5 + bruit(p, 2, .0009) * .5; tache = bruit(p, 3, .02) * .6 + bruit(p, 4, .055) * .4; large = bruit(p, 9, .11)
    veine = np.clip(1 - abs(bruit(p, 5, .03) + .4 * bruit(p, 6, .012)) * 9, 0, 1) * rampe(x, .3, .36) * .16
    rousseur = np.clip(bruit(p, 7, .0026) - .52, 0, 1) * 2.4 * (g(0, nez[1] + .02, nez[2] + .015, .05) + .5 * (x > .15) * (y > -.02))
    c = np.ones((len(p), 3)) * .93
    c *= 1 + .035 * grain[:, None] + tache[:, None] * np.array([.02, .045, .05]) + large[:, None] * np.array([.02, .03, .03])
    c *= 1 - rouge[:, None] * np.array([.03, .13, .13])
    c *= 1 - cerne[:, None] * np.array([.10, .13, .09])
    c *= 1 - veine[:, None] * np.array([.5, .25, .05])
    c *= 1 - .3 * np.clip(rousseur, 0, .5)[:, None] * np.array([.35, .5, .6])
    c *= 1 - np.clip(c1, 0, 1)[:, None] * np.array([.12, .17, .18]) - np.clip(c2, 0, 1)[:, None] * np.array([.10, .15, .16]) + np.clip(-c1, 0, 1)[:, None] * .035
    lc = np.array([.87, .78, .79]) if sexe == "hommes" else np.array([.86, .68, .72])
    ride = np.clip(bruit(np.stack([x * 1.0, z * .12, y * .12], 1), 8, .0011), -1, 1)
    c = c * (1 - lev[:, None]) + lev[:, None] * lc * (1 + .07 * ride[:, None] - np.clip(c1, 0, 1)[:, None] * .3)
    c[dedans] = [.34, .13, .12]
    # Ongles plus clairs.
    ong = np.isin(fs, [79, 75, 71, 67, 83, 91, 95, 99, 103, 87]); vo = np.unique(np.concatenate([np.array(me.polygons[i].vertices[:]) for i in np.where(ong)[0]])) if ong.any() else []
    if len(vo): c[vo] = c[vo] * .3 + np.array([.98, .82, .78]) * .7
    r = .56 - .10 * g(0, nez[1] + .01, nez[2] + .01, .03) - .08 * g(0, nez[1] + .02, oz[2] + .055, .045) + .06 * np.clip(c1, 0, 1) + .05 * grain - .1 * lev
    if len(vo): r[vo] = .3
    return np.clip(c, 0, 1), np.clip(r, .1, 1), dict(oeil=oz * k, bouche=[bx * k, by * k, bz * k], nez=(nez * k).tolist())

def cuire(sexe):
    k = SEXES[sexe][1]; hd = bpy.data.meshes["corps_%s_3" % sexe]; bd = bpy.data.meshes["corps_%s_1" % sexe]
    for me in (hd, bd):
        me.materials.clear()
        for n in ("tete", "corps"):
            m = bpy.data.materials.new(n + me.name); m.use_nodes = True; me.materials.append(m)
        g = ranger_uv(me); me.shade_smooth()
        if me is bd: np.save(TRAVAIL + "/uv_%s.npy" % sexe, uvs(me)); np.save(TRAVAIL + "/mat_%s.npy" % sexe, np.array([q.material_index for q in me.polygons]))
        garder = g | (np.array([q.material_index for q in me.polygons]) == 0)
        if me is hd: gh = garder
        else: gb = garder
    c, r, rep = peindre(hd, sexe, k); rep["oeil"] = rep["oeil"].tolist(); json.dump(rep, open(TRAVAIL + "/reperes_%s.json" % sexe, "w"))
    a = hd.color_attributes.new("c", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([c, r[:, None]], 1).ravel())
    import bmesh
    for me, g in ((hd, gh), (bd, gb)):  # côté droit du corps retiré : il partage l'image du côté gauche
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.where(~g)[0]], context="FACES"); bm.to_mesh(me); bm.free()
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 1; sc.cycles.use_denoising = False; sc.render.bake.margin = 12
    oh = bpy.data.objects.new("hd", hd); ob = bpy.data.objects.new("bd", bd)
    for o in (oh, ob): sc.collection.objects.link(o)
    def images(nom, me, lineaire):
        L = []
        for m, n in zip(me.materials, ("tete", "corps")):
            im = bpy.data.images.new("%s_%s_%s" % (n, sexe, nom), TAILLE, TAILLE, float_buffer=True); im.colorspace_settings.name = "Non-Color"
            t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; m.node_tree.nodes.active = t; L.append(im)
        return L
    def pix(im): a = np.empty(TAILLE * TAILLE * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(TAILLE, TAILLE, 4)
    # Couleur : émission des points peints.
    emis = {}
    for canal in ("Color", "Alpha"):
        for m in hd.materials:
            nt = m.node_tree; nt.nodes.clear(); s = nt.nodes.new("ShaderNodeOutputMaterial"); e = nt.nodes.new("ShaderNodeEmission"); v = nt.nodes.new("ShaderNodeVertexColor"); v.layer_name = "c"
            nt.links.new(v.outputs[canal], e.inputs[0]); nt.links.new(e.outputs[0], s.inputs[0])
        L = images(canal, hd, True); bpy.ops.object.select_all(action="DESELECT"); oh.select_set(True); bpy.context.view_layer.objects.active = oh
        bpy.ops.object.bake(type="EMIT"); emis[canal] = [pix(i) for i in L]
    L = images("ao", hd, True); ob.hide_render = True; sc.cycles.samples = 24
    if sc.world is None: sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = .06; bpy.ops.object.bake(type="AO"); ao = [pix(i) for i in L]
    sc.cycles.samples = 1; ob.hide_render = False
    L = images("normale", bd, True); bpy.ops.object.select_all(action="DESELECT"); oh.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type="NORMAL", use_selected_to_active=True, cage_extrusion=.004, max_ray_distance=.012, normal_space="TANGENT"); nm = [pix(i) for i in L]
    for i, n in enumerate(("tete", "corps")):
        o_ = ao[i][:, :, :1]; o_ = np.clip(o_, 0, 1) ** .7
        z_ = nm[i][:, :, 2:3]; nm[i][:, :, :3] = np.where(z_ < .72, [.5, .5, 1], nm[i][:, :, :3])
        alb = emis["Color"][i][:, :, :3] * (1 - (1 - o_) * np.array([.42, .6, .62]))
        enreg("%s_%s_teinte" % (n, sexe), alb, 93); enreg("%s_%s_relief" % (n, sexe), nm[i][:, :, :3], 95)
        orm = np.concatenate([.35 + .65 * o_, emis["Alpha"][i][:, :, :1], np.zeros_like(o_)], 2); enreg("%s_%s_orm" % (n, sexe), orm, 88, 2)
    for x in list(sc.objects): bpy.data.objects.remove(x)

def enreg(nom, a, qualite, reduire=1):
    a = np.clip(a, 0, 1)
    if reduire > 1: h = a.shape[0] // reduire; a = a.reshape(h, reduire, h, reduire, -1).mean((1, 3))
    im = bpy.data.images.new(nom, a.shape[1], a.shape[0]); im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.concatenate([a, np.ones(a.shape[:2] + (1,))], 2).astype(np.float32).ravel())
    im.filepath_raw = SORTIE + nom + ".webp"; im.file_format = "WEBP"; im.save(quality=qualite)

def yeux():
    n = 512; yy, xx = np.mgrid[0:n, 0:n]; x = (xx + .5) / n * 2 - 1; y = (yy + .5) / n * 2 - 1; r = np.hypot(x, y); t = np.arctan2(y, x); rng = np.random.default_rng(3)
    # Blanc de l'œil : rayon 1 = bord vu de face ; veines fines près du bord
    c = np.ones((n, n, 3)) * np.array([.93, .90, .87]); v = np.zeros((n, n))
    for _ in range(70):
        a = rng.uniform(0, 2 * np.pi); rr = 1.0
        while rr > rng.uniform(.5, .85):
            px, py = int((np.cos(a) * rr + 1) / 2 * n), int((np.sin(a) * rr + 1) / 2 * n)
            if 0 < px < n - 1 and 0 < py < n - 1: v[py - 1:py + 1, px] += .5
            rr -= .004; a += rng.normal(0, .02)
    c -= np.clip(v, 0, 1)[..., None] * np.array([.10, .34, .34]); c *= 1 - rampe(r, .55, 1.0)[..., None] * np.array([.18, .32, .34]); enreg("oeil_blanc", c, 92)
    f = np.zeros(4096)
    for k_ in (30, 57, 90, 140, 210): f += np.sin(np.linspace(0, 2 * np.pi, 4096) * k_ + rng.uniform(0, 6)) * rng.uniform(.5, 1)
    idx = ((t / (2 * np.pi) + .5) * 4095).astype(int); fib = f[idx] / 3
    g = .80 + .26 * fib * rampe(r, .3, .5) + .22 * np.exp(-((r - .46) / .1) ** 2); g *= 1 - .72 * rampe(r, .8, .99); g *= rampe(r, .33, .40)
    c = np.repeat(np.clip(g, .015, 1)[..., None], 3, 2); c[..., 0] *= 1 + .18 * np.exp(-((r - .45) / .1) ** 2); enreg("oeil_iris", c, 92)

def pores():
    """Grain de peau répétable : petites cellules serrées, en relief."""
    n = 512; rng = np.random.default_rng(5); pts = rng.uniform(0, 1, (2300, 2)); yy, xx = np.mgrid[0:n, 0:n] / n; h = np.zeros((n, n))
    from mathutils.kdtree import KDTree
    kd = KDTree(len(pts) * 9); i = 0
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for p in pts: kd.insert((p[0] + dx, p[1] + dy, 0), i); i += 1
    kd.balance(); d = np.array([[q[2] for q in kd.find_n((x, y, 0), 2)] for x, y in zip(xx.ravel(), yy.ravel())]).reshape(n, n, 2)
    m = d[..., 0].mean(); h = np.clip((d[..., 1] - d[..., 0]) / m, 0, .5) * 1.1 - .9 * np.exp(-(d[..., 0] / (m * .42)) ** 2) * (rng.uniform(0, 1, len(pts))[0] + .3)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); N = np.stack([-gx, -gy, np.full_like(h, 1.1)], 2); N /= np.linalg.norm(N, axis=2, keepdims=True)
    enreg("pores_relief", N * .5 + .5, 95)

ouvrir()
for s in SEXES:
    if s in sys.argv: cuire(s)
if "yeux" in sys.argv: yeux(); pores()
