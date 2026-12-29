extends "res://scenes/pnj/marchand.gd"
## Balthazar Copeau, marchand de meubles (scripts/meubles.gd). Un meuble acheté est livré aussitôt dans toutes tes maisons.

const Meubles := preload("res://scripts/meubles.gd")


func texte_invite() -> String:
	return "E : voir les meubles"


func phrase() -> String:
	if not _a_une_maison():
		return "Achète si tu veux, mais il te faut d'abord un toit : Sidonie, la maison d'à côté !"
	return super()


func _a_une_maison() -> bool:
	return GameState.drapeaux.keys().any(func(d): return String(d).begins_with("logis_"))


func rayons() -> Array:
	var resultat := []
	for place in Meubles.PLACES:
		var articles := []
		for id in Meubles.MEUBLES:
			var m: Dictionary = Meubles.MEUBLES[id]
			if m["place"] != place:
				continue
			var texte: String = m["texte"]
			if m.has("repos"):
				texte += "\n\n[color=#7fd67f]Dormir : +%d de vie maximale jusqu'au prochain K.O.[/color]" % m["repos"]
			articles.append({"id": id, "nom": m["nom"], "prix": GameState.prix(m["prix"]), "detail": texte, "action": "Installer",
				"etat": ("porte" if Meubles.choisi(place) == id else "a_toi") if Meubles.possede(id) else ""})
		resultat.append({"nom": Meubles.PLACES[place][0], "articles": articles})
	return resultat


func apercu(article: Dictionary) -> Dictionary:
	return {"objet": Meubles.construire(article["id"])}


func acheter(article: Dictionary) -> String:
	GameState.drapeaux["meuble_" + String(article["id"])] = true
	utiliser(article)
	return "%s : livraison comprise, c'est déjà installé%s" % [article["nom"], " !" if _a_une_maison() else " … enfin, dès que tu auras une maison."]


func utiliser(article: Dictionary) -> String:
	GameState.drapeaux["place_" + String(Meubles.MEUBLES[article["id"]]["place"])] = article["id"]
	get_tree().call_group("logis", "actualiser")
	return "%s : installé chez toi." % article["nom"]
