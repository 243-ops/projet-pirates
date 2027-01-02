extends RefCounted
## Tous les royaumes : id → fichier de données (relief, lieux, routes, missions…). Un nouveau royaume = un nouveau fichier, une ligne
## ici, une fiche dans iles.gd (thème « royaume »), puis sa couronne (scripts/couronnes/) et son règne (scripts/regnes/).

const DONNEES := {
	"valcendre": preload("res://scripts/valcendre.gd"),
	"orvelane": preload("res://scripts/orvelane.gd"),
}


## Le royaume où se passe une mission (« » si aucun).
static func de_la_mission(mission: String) -> String:
	for id: String in DONNEES:
		if DONNEES[id].MISSIONS.has(mission):
			return id
	return ""


## Une constante facultative du fichier de données.
static func option(donnees: GDScript, nom: String, sinon: Variant = null) -> Variant:
	return donnees.get_script_constant_map().get(nom, sinon)
