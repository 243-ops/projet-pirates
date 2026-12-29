extends RefCounted
## Tout ce qui s'extrait de la roche : où, avec quelle pioche, à quoi ça ressemble (modèles : ressources_modeles.gd `_gisement`).
## durete : niveau de pioche demandé (voir PIOCHES) ; coups : coups de pioche ; forme : « pepite », « cube », « cristal » ou « goutte ».
## prix : ce qu'un forgeron en donne à l'unité.

const MINERAIS := {
	"charbon": {"nom": "Charbon", "ou": "grottes, partout", "durete": 1, "coups": 3, "prix": 4, "forme": "cube", "teinte": Color(0.018, 0.018, 0.02), "bout": Color(0.05, 0.05, 0.055), "gangue": Color(0.2, 0.19, 0.18), "metal": 0.0, "rugueux": 0.3},
	"cuivre": {"nom": "Minerai de cuivre", "ou": "Grotte du Ressac, Gueule du Vent", "durete": 1, "coups": 3, "prix": 6, "forme": "pepite", "teinte": Color(0.62, 0.24, 0.1), "bout": Color(0.12, 0.42, 0.33), "gangue": Color(0.42, 0.4, 0.34), "metal": 0.9, "rugueux": 0.36},
	"etain": {"nom": "Minerai d'étain", "ou": "Grotte du Ressac, Ventre du Marais", "durete": 1, "coups": 3, "prix": 6, "forme": "cube", "teinte": Color(0.5, 0.5, 0.47), "bout": Color(0.2, 0.17, 0.13), "gangue": Color(0.4, 0.38, 0.36), "metal": 0.85, "rugueux": 0.42},
	"sel": {"nom": "Cristal de sel", "ou": "Gueule du Vent, Cale engloutie", "durete": 1, "coups": 3, "prix": 5, "forme": "cube", "teinte": Color(0.78, 0.74, 0.7), "bout": Color(0.86, 0.64, 0.56), "gangue": Color(0.5, 0.47, 0.44), "gemme": 0.25},
	"soufre": {"nom": "Soufre", "ou": "Forge du Dessous", "durete": 1, "coups": 3, "prix": 7, "forme": "cristal", "teinte": Color(0.82, 0.68, 0.06), "bout": Color(0.9, 0.82, 0.25), "gangue": Color(0.24, 0.21, 0.17), "gemme": 0.12},
	"ambre": {"nom": "Ambre", "ou": "Ventre du Marais, Racines creuses", "durete": 1, "coups": 4, "prix": 18, "forme": "goutte", "teinte": Color(0.72, 0.27, 0.03), "bout": Color(0.95, 0.55, 0.1), "gangue": Color(0.24, 0.2, 0.14), "gemme": 0.45},
	"fer": {"nom": "Minerai de fer", "ou": "grottes, Braisebec", "durete": 1, "coups": 4, "prix": 8, "forme": "cube", "teinte": Color(0.3, 0.29, 0.29), "bout": Color(0.33, 0.14, 0.06), "gangue": Color(0.33, 0.24, 0.2), "metal": 0.95, "rugueux": 0.34},
	"argent": {"nom": "Minerai d'argent", "ou": "Racines creuses, Cœur bleu, Mont Veilleur", "durete": 2, "coups": 4, "prix": 22, "forme": "pepite", "teinte": Color(0.72, 0.73, 0.76), "bout": Color(0.3, 0.3, 0.32), "gangue": Color(0.3, 0.3, 0.32), "metal": 1.0, "rugueux": 0.24},
	"or": {"nom": "Pépite d'or", "ou": "Forge du Dessous, Mont Veilleur", "durete": 2, "coups": 5, "prix": 40, "forme": "pepite", "teinte": Color(1.0, 0.66, 0.2), "bout": Color(0.8, 0.46, 0.1), "gangue": Color(0.62, 0.6, 0.56), "metal": 1.0, "rugueux": 0.26},
	"obsidienne": {"nom": "Obsidienne", "ou": "Forge du Dessous", "durete": 2, "coups": 4, "prix": 16, "forme": "cristal", "teinte": Color(0.012, 0.01, 0.016), "bout": Color(0.06, 0.035, 0.05), "gangue": Color(0.14, 0.12, 0.11), "gemme": 0.0},
	"emeraude": {"nom": "Émeraude", "ou": "Racines creuses", "durete": 2, "coups": 5, "prix": 70, "forme": "cristal", "teinte": Color(0.01, 0.32, 0.12), "bout": Color(0.05, 0.62, 0.28), "gangue": Color(0.32, 0.32, 0.27), "gemme": 0.5},
	"saphir": {"nom": "Saphir", "ou": "Cœur bleu", "durete": 3, "coups": 5, "prix": 80, "forme": "cristal", "teinte": Color(0.015, 0.06, 0.45), "bout": Color(0.08, 0.26, 0.85), "gangue": Color(0.4, 0.44, 0.5), "gemme": 0.5},
	"rubis": {"nom": "Rubis", "ou": "Forge du Dessous", "durete": 3, "coups": 5, "prix": 85, "forme": "cristal", "teinte": Color(0.4, 0.004, 0.02), "bout": Color(0.8, 0.03, 0.06), "gangue": Color(0.2, 0.17, 0.16), "gemme": 0.5},
	"diamant": {"nom": "Diamant", "ou": "Cœur bleu, Mont Veilleur", "durete": 3, "coups": 7, "prix": 160, "forme": "octaedre", "teinte": Color(0.5, 0.62, 0.7), "bout": Color(0.9, 0.96, 1.0), "gangue": Color(0.17, 0.18, 0.2), "gemme": 0.6},
	"mythril": {"nom": "Mythril", "ou": "Cœur bleu, Cale engloutie", "durete": 4, "coups": 8, "prix": 190, "forme": "pepite", "teinte": Color(0.62, 0.82, 0.9), "bout": Color(0.32, 0.62, 0.78), "gangue": Color(0.24, 0.29, 0.34), "metal": 1.0, "rugueux": 0.16, "lueur": 0.16},
	"orichalque": {"nom": "Orichalque", "ou": "Forge du Dessous, Mont Veilleur", "durete": 4, "coups": 8, "prix": 210, "forme": "pepite", "teinte": Color(1.0, 0.36, 0.16), "bout": Color(0.95, 0.62, 0.22), "gangue": Color(0.17, 0.13, 0.13), "metal": 1.0, "rugueux": 0.2, "lueur": 0.2},
}

## Lingots : fondus par les forgerons (rayon « Fonderie »), jamais ramassés. Pour un lingot : recette + façon (or).
const LINGOTS := {
	"acier": {"nom": "Lingot d'acier", "ou": "fonderie des forgerons", "recette": {"fer": 2, "charbon": 1}, "facon": 5, "prix": 26, "teinte": Color(0.5, 0.5, 0.52)},
	"bronze": {"nom": "Lingot de bronze", "ou": "fonderie des forgerons", "recette": {"cuivre": 2, "etain": 1}, "facon": 3, "prix": 24, "teinte": Color(0.6, 0.36, 0.16)},
}

## Pioches, du niveau 1 au niveau 4 : ce qu'il faut pour l'avoir.
const PIOCHES := [
	{},
	{"nom": "Pioche de fer brut", "prix": 40, "recette": {}, "metal": "fer"},
	{"nom": "Pioche de bronze", "prix": 60, "recette": {"bronze": 3, "cuir": 1}, "metal": "laiton"},
	{"nom": "Pioche d'acier", "prix": 150, "recette": {"acier": 5, "argent": 2}, "metal": "acier"},
	{"nom": "Pioche à pointe de diamant", "prix": 400, "recette": {"acier": 6, "diamant": 2, "or": 3}, "metal": "diamant"},
]

## Chefs-d'œuvre : forgés sur commande avec les métaux rares (rayon « Chefs-d'œuvre »). id de scripts/objets.gd → recette.
const CHEFS_D_OEUVRE := {
	"arme_6_mythril": {"mythril": 4, "acier": 3, "saphir": 1},
	"arme_7_orichalque": {"orichalque": 5, "obsidienne": 3, "rubis": 1},
	"tete_6_mythril": {"mythril": 2, "acier": 2, "cuir": 1},
	"torse_6_mythril": {"mythril": 5, "acier": 4, "diamant": 1},
	"mains_6_mythril": {"mythril": 2, "argent": 2},
	"jambes_6_mythril": {"mythril": 3, "acier": 2, "cuir": 2},
	"pieds_6_mythril": {"mythril": 2, "argent": 2, "cuir": 1},
	"tete_7_orichalque": {"orichalque": 3, "or": 2},
	"torse_7_orichalque": {"orichalque": 6, "acier": 4, "diamant": 2},
	"mains_7_orichalque": {"orichalque": 2, "or": 2, "rubis": 1},
	"jambes_7_orichalque": {"orichalque": 4, "or": 2, "cuir": 2},
	"pieds_7_orichalque": {"orichalque": 2, "or": 2, "cuir": 1},
}


static func pioche() -> int:
	return int(GameState.drapeaux.get("pioche", 0))


static func connait(id: String) -> bool:
	return MINERAIS.has(id)
