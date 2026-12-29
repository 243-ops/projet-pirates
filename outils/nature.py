"""Allège la végétation et les rochers scannés de Poly Haven (CC0) pour le jeu.

Usage : blender -b -P outils/nature.py -- <dossier des sources> <dossier de sortie> nom [nom…]
Les sources (téléchargées par nature_textures.py) sont les glTF 1k de Poly Haven : <sources>/<nom>/<nom>.gltf (voir RECETTES).

- arbres : le tronc est simplifié ; dans le feuillage on ne garde qu'une feuille sur N, un peu
  agrandie, pour que la couronne reste aussi pleine. Deux versions : `<nom>.glb` (de près) et `<nom>_loin.glb`.
- arbustes et herbes : même chose, une seule version, un nœud par variante.
- rochers : simplifiés, le relief vient de la texture normale.
"""
import os
import sys

import bpy
import numpy as np

# nom : (sorte, triangles visés de près, triangles visés de loin (0 = pas de version))
RECETTES = {
    "island_tree_01": ("arbre", 46000, 12000), "island_tree_02": ("arbre", 42000, 12000),
    "island_tree_03": ("arbre", 34000, 11000), "tree_small_02": ("arbre", 44000, 12000),
    "searsia_lucida": ("touffe", 5000, 0), "shrub_02": ("touffe", 2600, 0), "wild_rooibos_bush": ("touffe", 2200, 0),
    "fern_02": ("touffe", 1500, 0), "grass_medium_01": ("touffe", 420, 0), "grass_medium_02": ("touffe", 420, 0),
    "celandine_01": ("touffe", 700, 0), "flower_empodium": ("touffe", 600, 0), "flower_gazania": ("touffe", 900, 0),
    "weed_plant_02": ("touffe", 800, 0), "periwinkle_plant": ("touffe", 1200, 0),
    "boulder_01": ("roche", 3500, 0), "namaqualand_boulder_02": ("roche", 3500, 0), "namaqualand_boulder_04": ("roche", 4000, 0),
    "namaqualand_boulder_05": ("roche", 3000, 0), "rock_moss_set_01": ("roche", 2500, 0), "rock_moss_set_02": ("roche", 2000, 0),
    # Mycélia : vieux troncs couchés, racines, mousse, sous-bois.
    "dead_tree_trunk": ("roche", 3500, 0), "dead_tree_trunk_02": ("roche", 3500, 0), "root_cluster_01": ("roche", 3500, 0), "dry_branches_medium_01": ("roche", 700, 0),
    "moss_01": ("touffe", 700, 0), "shrub_sorrel_01": ("touffe", 900, 0), "nettle_plant": ("touffe", 1200, 0),
    "wooden_barrels_01": ("roche", 1800, 0), "wine_barrel_01": ("objet", 2400, 0), "wooden_crate_01": ("objet", 1200, 0), "wooden_crate_02": ("objet", 1200, 0),
    "wicker_basket_01": ("objet", 3000, 0), "wooden_bucket_01": ("objet", 1200, 0), "wooden_lantern_01": ("objet", 2500, 0),
    # Intérieurs (« roche » = une variante par pièce, « objet » = tout d'un bloc).
    "wooden_table_02": ("objet", 400, 0), "round_wooden_table_01": ("objet", 1800, 0), "wooden_stool_01": ("objet", 1300, 0), "painted_wooden_bench": ("objet", 800, 0), "wooden_candlestick": ("objet", 700, 0),
    "brass_candleholders": ("roche", 2200, 0), "brass_goblets": ("roche", 700, 0), "jug_01": ("objet", 1000, 0), "wine_bottles_01": ("roche", 600, 0),
    "metal_jug": ("objet", 1000, 0), "wooden_bowl_01": ("objet", 800, 0), "brass_pot_01": ("objet", 1000, 0), "brass_pan_01": ("objet", 900, 0),
    "treasure_chest": ("objet", 7000, 0), "wooden_bookshelf_worn": ("objet", 3500, 0), "book_encyclopedia_set_01": ("roche", 220, 0),
    "cross_pein_hammer": ("objet", 600, 0), "bench_vice_01": ("objet", 1600, 0), "kite_shield": ("objet", 1800, 0), "antique_estoc": ("objet", 1400, 0),
    "wooden_handle_saber": ("objet", 1000, 0), "wooden_broom": ("objet", 1600, 0), "ornate_mirror_01": ("objet", 3500, 0), "GothicCabinet_01": ("objet", 6000, 0),
    "GothicCommode_01": ("objet", 3000, 0), "GothicBed_01": ("objet", 7000, 0), "ArmChair_01": ("objet", 3500, 0), "lantern_chandelier_01": ("objet", 3500, 0),
    "marble_bust_01": ("objet", 3500, 0), "lion_head": ("objet", 3500, 0), "bull_head": ("objet", 2500, 0), "wicker_basket_02": ("objet", 3000, 0),
    "ceramic_pot": ("objet", 1000, 0), "WoodenTable_03": ("objet", 1500, 0), "mantel_clock_01": ("objet", 3000, 0), "seadogs_compass": ("objet", 2000, 0),
    "wooden_cutting_board": ("objet", 500, 0), "CheeseBox_01": ("objet", 600, 0), "brass_vase_01": ("objet", 2500, 0), "wooden_spoon": ("objet", 400, 0),
    "sledgehammer_01": ("objet", 800, 0), "Lantern_01": ("objet", 3000, 0), "dartboard": ("objet", 1200, 0),
    "namaqualand_cliff_02": ("roche", 14000, 0), "coastal_cliff_01": ("roche", 26000, 0), "tree_stump_01": ("roche", 4000, 0),
}


def triangles(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def separer(o):
    """Un objet par matière."""
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    if len(o.data.materials) < 2:
        return [o]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="MATERIAL")
    bpy.ops.object.mode_set(mode="OBJECT")
    return list(bpy.context.selected_objects)


def ilots(m):
    """Numéro de morceau (feuille, brindille…) de chaque sommet."""
    n = len(m.vertices)
    e = np.empty(len(m.edges) * 2, np.int32)
    m.edges.foreach_get("vertices", e)
    a, b = e[0::2], e[1::2]
    nom = np.arange(n)
    while True:
        bas = np.minimum(nom[a], nom[b])
        neuf = nom.copy()
        np.minimum.at(neuf, a, bas)
        np.minimum.at(neuf, b, bas)
        neuf = neuf[neuf]
        if (neuf == nom).all():
            return np.unique(nom, return_inverse=True)[1]
        nom = neuf


def eclaircir(o, part, grandir=1.0):
    """Garde une part des morceaux (tirage fixe) et les agrandit autour de leur point d'attache."""
    m = o.data
    if part >= 0.999:
        return
    num = ilots(m)
    k = num.max() + 1
    co = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    garde = np.random.default_rng(7).random(k) < part
    # Attache = sommet du morceau le plus proche du centre de la plante.
    centre = co.mean(0) * np.array([1, 1, .75])
    d = ((co - centre) ** 2).sum(1)
    ordre = np.lexsort((d, num))
    premier = ordre[np.r_[True, num[ordre][1:] != num[ordre][:-1]]]
    att = co[premier][num]
    co = att + (co - att) * min(part ** -0.5, 3.6) * grandir
    m.vertices.foreach_set("co", co.ravel())
    import bmesh
    b = bmesh.new()
    b.from_mesh(m)
    b.verts.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[b.verts[i] for i in np.nonzero(~garde[num])[0]], context="VERTS")
    b.to_mesh(m)
    b.free()


def decimer(o, vise):
    t = triangles(o)
    if t <= vise:
        return
    bpy.context.view_layer.objects.active = o
    mod = o.modifiers.new("D", "DECIMATE")
    mod.ratio = vise / t
    bpy.ops.object.modifier_apply(modifier=mod.name)


def souder(o):
    import bmesh
    b = bmesh.new()
    b.from_mesh(o.data)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
    b.to_mesh(o.data)
    b.free()


def est_feuille(o):
    nom = o.data.materials[0].name if o.data.materials else ""
    return "leaves" in nom or "leaf" in nom


def reduire(o, vise, arbre):
    """Réduit une plante ou un arbre à `vise` triangles environ."""
    nom = o.name
    morceaux = separer(o)
    total = sum(map(triangles, morceaux))
    feuilles = [p for p in morceaux if est_feuille(p)]
    bois = [p for p in morceaux if p not in feuilles]
    if not feuilles:  # une seule matière : herbe, fougère
        for p in bois:
            t = triangles(p)
            if t > vise:
                k = ilots(p.data).max() + 1
                if k > 8:
                    decimer(p, max(vise * 1.6, t * .45))
                    eclaircir(p, vise / max(triangles(p), 1), .82)
                else:
                    decimer(p, vise)
    else:
        for p in bois:
            souder(p)
            fin = "branches" in p.data.materials[0].name or "twigs" in p.data.materials[0].name
            decimer(p, vise * (.14 if fin else .16))
        for p in feuilles:
            k = ilots(p.data).max() + 1
            t = triangles(p)
            par = max(2.0, min(t / k, 4.0 if arbre else 6.0))
            print("   feuilles", k, "x", round(t / k, 1))
            eclaircir(p, min(1, vise * .7 / par / k), .8)
            decimer(p, vise * .7)
    bpy.ops.object.select_all(action="DESELECT")
    for p in morceaux:
        p.select_set(True)
    bpy.context.view_layer.objects.active = morceaux[0]
    if len(morceaux) > 1:
        bpy.ops.object.join()
    r = bpy.context.view_layer.objects.active
    r.name = nom.replace("_LOD0", "")
    print("  ", r.name, total, "->", triangles(r))
    return r


def nommer(o):
    """Chaque matière prend le nom de sa texture (voir nature_textures.py) ; les doublons sont réunis."""
    noms = []
    for m in o.data.materials:
        images = [n.image.name for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "_diff" in n.image.name]
        noms.append(images[0].split("_diff")[0] if images else m.name)
    place = {n: noms.index(n) for n in noms}
    for p in o.data.polygons:
        p.material_index = place[noms[min(p.material_index, len(noms) - 1)]]
    for i, n in enumerate(noms):
        m = bpy.data.materials.get("T_" + n) or bpy.data.materials.new("T_" + n)
        o.data.materials[i] = m


def ouvrir(chemin):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=chemin)
    return sorted((o for o in bpy.data.objects if o.type == "MESH" and o.data.materials), key=lambda o: o.name)


def main():
    sources, sortie, *noms = sys.argv[sys.argv.index("--") + 1:]
    os.makedirs(sortie, exist_ok=True)
    for nom in noms:
        sorte, pres, loin = RECETTES[nom]
        for vise, suffixe in ((pres, ""), (loin, "_loin")):
            if not vise:
                continue
            print("##", nom + suffixe)
            objets = ouvrir(os.path.join(sources, nom, nom + ".gltf"))
            if sorte == "objet":  # couvercle, anse, porte… : un seul objet, chaque pièce à sa place
                bpy.ops.object.select_all(action="SELECT")
                bpy.context.view_layer.objects.active = objets[0]
                bpy.ops.object.make_single_user(object=True, obdata=True)
                bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                bpy.ops.object.join()
                objets = [objets[0]]
            for o in objets:
                if sorte in ("roche", "objet"):
                    souder(o)
                    t = triangles(o)
                    decimer(o, vise)
                    print("  ", o.name, t, "->", triangles(o))
                else:
                    o = reduire(o, vise, sorte == "arbre")
                # Chaque variante est posée à l'origine, le pied au sol.
                o.location = (0, 0, 0)
                bpy.ops.object.select_all(action="DESELECT")
                o.select_set(True)
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                nommer(o)
            bpy.ops.export_scene.gltf(filepath=os.path.join(sortie, nom + suffixe + ".glb"), export_format="GLB",
                export_image_format="NONE", export_apply=True)


main()
