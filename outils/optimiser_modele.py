"""Allège un modèle 3D avec Blender (sans écran) et l'exporte en .glb pour Godot.

Usage :
  blender -b -P outils/optimiser_modele.py -- entree.gltf sortie.glb [ratio] [taille_textures]
- ratio : part des triangles à garder (1.0 = tout, 0.1 = 10 %).
- taille_textures : côté maximal des textures en pixels (0 = inchangé).
Blender : https://www.blender.org (version portable, rien à installer).
"""
import sys
import bpy

args = sys.argv[sys.argv.index("--") + 1:]
entree, sortie = args[0], args[1]
ratio = float(args[2]) if len(args) > 2 else 1.0
taille = int(args[3]) if len(args) > 3 else 0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entree)


def triangles():
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")


avant = triangles()
if ratio < 1.0:
    for objet in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.context.view_layer.objects.active = objet
        mod = objet.modifiers.new("Decimer", "DECIMATE")
        mod.ratio = ratio
        bpy.ops.object.modifier_apply(modifier=mod.name)
if taille > 0:
    for image in bpy.data.images:
        l, h = image.size
        if max(l, h) > taille:
            k = taille / max(l, h)
            image.scale(max(1, int(l * k)), max(1, int(h * k)))
            # L'image redimensionnée est réenregistrée en PNG (sinon le .glb annonce un JPEG illisible).
            image.file_format = "PNG"
            image.filepath_raw = "//" + image.name + ".png"
            image.pack()
bpy.ops.export_scene.gltf(filepath=sortie, export_format="GLB", export_image_format="AUTO")
print("Triangles : %d -> %d" % (avant, triangles()))
