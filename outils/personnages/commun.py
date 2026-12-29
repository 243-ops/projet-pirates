"""Outils partagés par la fabrique des personnages (Blender 5, en ligne de commande).
Repère : celui de Blender, +Z en haut, -Y devant, mètres. « Pose A » = pose d'origine du corps (bras à 35°),
mise à l'échelle ; « repos » = pose du squelette du jeu (bras à l'horizontale)."""
import bpy, json, os, sys
import numpy as np
from mathutils import Matrix, Vector

ICI = os.path.dirname(os.path.abspath(__file__))
PROJET = os.path.dirname(os.path.dirname(ICI))
TRAVAIL = os.environ.get("TRAVAIL", "/tmp/personnages")
os.makedirs(TRAVAIL, exist_ok=True)
SEXES = {"hommes": ("male", 1.07), "femmes": ("female", 1.10)}

def lire(me, attr="co", n=3):
    a = np.empty(len(me.vertices) * n)
    me.vertices.foreach_get(attr, a)
    return a.reshape(-1, n)

def ecrire(me, co):
    me.vertices.foreach_set("co", np.asarray(co, float).ravel()); me.update()

def triangles(me):
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", t)
    v = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", v)
    p = np.empty(len(me.loop_triangles), int); me.loop_triangles.foreach_get("polygon_index", p)
    return t.reshape(-1, 3), v, p

def uvs(me, couche=0):
    u = np.empty(len(me.loops) * 2); me.uv_layers[couche].data.foreach_get("uv", u)
    return u.reshape(-1, 2)

def zones(me):
    f = np.empty(len(me.polygons), int); me.attributes[".sculpt_face_set"].data.foreach_get("value", f)
    return f

def voisins(me):
    a = np.empty(len(me.edges) * 2, int); me.edges.foreach_get("vertices", a)
    return a.reshape(-1, 2)

def flou(val, aretes, tours, force=0.5):
    """Moyenne avec les voisins, « tours » fois."""
    val = np.asarray(val, float).copy(); un = val.ndim == 1
    if un: val = val[:, None]
    d = np.bincount(aretes.ravel(), minlength=len(val))[:, None].clip(1)
    for _ in range(tours):
        s = np.zeros_like(val)
        np.add.at(s, aretes[:, 0], val[aretes[:, 1]]); np.add.at(s, aretes[:, 1], val[aretes[:, 0]])
        val += (s / d - val) * force
    return val[:, 0] if un else val

def rampe(x, a, b):
    t = np.clip((np.asarray(x) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def tourner(a, b):
    """Rotation la plus courte de la direction a vers b."""
    return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())

def ouvrir():
    """Charge les corps préparés par l'étape 1 dans une scène vide."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with bpy.data.libraries.load(TRAVAIL + "/corps.blend") as (a, b): b.meshes = a.meshes

class Pose:
    """Passage de la pose A au repos du jeu (mélange linéaire des os)."""
    def __init__(self, sexe):
        d = np.load(TRAVAIL + "/rig_%s.npz" % sexe)
        self.os = list(d["os"]); self.M = d["M"]; self.T = d["T"]; self.bas = float(d["bas"])
        self.repos = dict(zip(d["repos_noms"], d["repos"])); self.J = {k: np.array(v) for k, v in json.loads(str(d["J"])).items()}
        self.W = np.load(TRAVAIL + "/poids_%s.npy" % sexe).astype(float)
    def appliquer(self, co, W):
        return np.einsum("vb,bij,vj->vi", W, self.M, co) + W @ self.T

def objet(nom, co, faces, matiere=None):
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(c) for c in co], [], [tuple(f) for f in faces])
    me.shade_smooth(); o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o)
    if matiere: me.materials.append(matiere)
    return o

def photo(chemin, cible, direction, taille, res=(700, 900), moteur="wb", couleur="MATERIAL"):
    sc = bpy.context.scene
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if cam.name not in sc.objects: sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = taille; d = Vector(direction).normalized()
    cam.location = Vector(cible) - d * 5; cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler(); sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = couleur; sh.show_cavity = True; sh.cavity_type = "BOTH"
    sc.render.filepath = chemin; bpy.ops.render.render(write_still=True)
