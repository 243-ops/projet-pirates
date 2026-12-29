extends "res://scenes/pnj/marchand.gd"
## Sidonie Clédor, agent immobilier : vend les maisons de scripts/logements.gd.

const Logements := preload("res://scripts/logements.gd")
const Batisseur := preload("res://scripts/batisseur.gd")


func texte_invite() -> String:
	return "E : voir les maisons à vendre"


func rayons() -> Array:
	var articles := []
	for id in Logements.LOGEMENTS:
		var l: Dictionary = Logements.LOGEMENTS[id]
		var a_toi: bool = GameState.drapeaux.get("logis_" + id, false)
		articles.append({"id": id, "nom": l["nom"], "prix": GameState.prix(l["prix"]), "etat": "a_toi" if a_toi else "",
			"detail": "[color=#cfc7b0]%s[/color]\n\n%s\n\nCheminée comprise, meubles en plus : va voir Balthazar, juste à côté. Dormir chez soi soigne et repose." % [l["ou"], l["texte"]],
			"action": "Fixer le cap"})
	return [{"nom": "Maisons", "articles": articles}]


func apercu(article: Dictionary) -> Dictionary:
	var n := Node3D.new()
	var m: Array = {"bleue": [8.0, 7.0, 3.6, true, Color(0.8, 0.88, 1.0)], "verte": [8.0, 7.0, 3.6, false, Color(0.85, 1.0, 0.82)], "orvel": [10.0, 8.0, 3.8, false, Color.WHITE]}[article["id"]]
	Batisseur.construire(n, m[0], m[1], m[2], m[3], m[4], true)
	return {"objet": n}


func acheter(article: Dictionary) -> String:
	GameState.drapeaux["logis_" + String(article["id"])] = true
	get_tree().call_group("logis", "actualiser")
	return "Voici les clés ! %s est à toi. %s" % [article["nom"], _guider(article["id"])]


func utiliser(article: Dictionary) -> String:
	return _guider(article["id"])


## La boussole mène à la maison.
func _guider(id: String) -> String:
	for l in get_tree().get_nodes_in_group("logis"):
		if l.id_logement == id:
			GameState.definir_objectif(l.global_position)
			return "Ta boussole t'y conduit."
	return Logements.LOGEMENTS[id]["ou"] + "."
