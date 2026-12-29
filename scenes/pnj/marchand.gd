extends "res://scenes/pnj/pnj.gd"
## Un marchand de tenues, d'armes, d'armures, de bijoux et de matériaux (voir scripts/objets.gd).
## - boutique = "forge" (armes et armures), "tailleur" (vêtements) ou "bijouterie" ;
## - materiaux_vendus : matériaux qu'il vend par trois, avec leur prix à l'unité.
## On lui parle : son comptoir s'ouvre (scenes/ui/panneau_boutique.gd).

const Objets = preload("res://scripts/objets.gd")
const Minerais = preload("res://scripts/minerais.gd")
const RAYONS := {"arme": "Armes", "tete": "Têtes", "torse": "Torses", "jambes": "Jambes", "pieds": "Pieds",
	"mains": "Mains", "cape": "Capes", "bijou": "Bijoux"}

@export_enum("forge", "tailleur", "bijouterie") var boutique := "tailleur"
@export var materiaux_vendus := {}
@export var accueil: PackedStringArray = ["Bienvenue ! Jette un œil."]


func interagir(joueur: Node3D) -> void:
	var scene := get_tree().current_scene
	if not scene.has_method("ouvrir_comptoir"):
		return
	va_parler.emit(self)
	interlocuteur = joueur
	modele.jouer("Parle_1")
	await scene.ouvrir_comptoir(self)
	interlocuteur = null
	modele.jouer(animation_repos)


func texte_invite() -> String:
	return "E : voir ce que vend %s" % nom


func phrase() -> String:
	return " ".join(accueil)


func rayons() -> Array:
	var resultat := []
	for emplacement in ["arme", "tete", "torse", "mains", "jambes", "pieds", "cape", "bijou"]:
		var ids: Array = Objets.tous().keys().filter(func(id):
			var o := Objets.infos(id)
			return o["vente"] == boutique and o["emplacement"] == emplacement and int(o["niveau"]) > 0)
		ids.sort_custom(func(a, b): return Objets.infos(a)["prix"] < Objets.infos(b)["prix"])
		if not ids.is_empty():
			resultat.append({"nom": RAYONS[emplacement], "articles": ids.map(_article)})
	if boutique == "forge":
		resultat.append({"nom": "Fonderie", "articles": Minerais.LINGOTS.keys().map(func(m):
			var l: Dictionary = Minerais.LINGOTS[m]
			return _commande("lingot:" + String(m), l["nom"], l["facon"], l["recette"], "Tu en as %d." % int(GameState.inventaire.get(m, 0)))) + _pioches()})
		resultat.append({"nom": "Chefs-d'œuvre", "articles": Minerais.CHEFS_D_OEUVRE.keys().map(_chef_d_oeuvre)})
		var butin: Array = Objets.materiaux().keys().filter(func(m): return _cours(m) > 0 and int(GameState.inventaire.get(m, 0)) > 0)
		if not butin.is_empty():
			resultat.append({"nom": "Vendre", "articles": butin.map(func(m):
				var n := int(GameState.inventaire[m])
				return {"id": "vendre:" + String(m), "nom": "%s (%d)" % [Objets.nom_materiau(m), n], "prix": 0, "etat": "a_toi", "action": "En vendre 1 · +%d or" % _cours(m),
					"detail": "Le forgeron t'en donne %d or pièce.\n\nTu en as %d. Garde ce qu'il te faut pour forger !" % [_cours(m), n]})})
	if not materiaux_vendus.is_empty():
		resultat.append({"nom": "Matériaux", "articles": materiaux_vendus.keys().map(func(m): return {
			"id": "materiau:" + String(m), "nom": "%s ×3" % Objets.nom_materiau(m), "prix": GameState.prix(int(materiaux_vendus[m]) * 3), "etat": "",
			"detail": "Pour coudre tes propres tenues (menu Personnage, onglet Couture).\n\nTu en as déjà %d." % int(GameState.inventaire.get(m, 0))})})
	return resultat


## Prix de rachat d'un minerai ou d'un lingot (0 = il n'en veut pas).
func _cours(m: String) -> int:
	return int(Minerais.MINERAIS.get(m, Minerais.LINGOTS.get(m, {})).get("prix", 0))


## Un travail de forge : façon en or + matériaux apportés par le joueur.
func _commande(id: String, titre: String, facon: int, recette: Dictionary, note: String) -> Dictionary:
	var texte := "Il faut apporter :\n" if not recette.is_empty() else ""
	for m in recette:
		var n := int(GameState.inventaire.get(m, 0))
		texte += "[color=%s]%s : %d / %d[/color]\n" % ["#7fd67f" if n >= int(recette[m]) else "#e87a6a", Objets.nom_materiau(m), n, recette[m]]
	return {"id": id, "nom": titre, "prix": GameState.prix(facon), "etat": "" if GameState.a_materiaux(recette) else "ferme", "detail": texte + "\n" + note}


func _pioches() -> Array:
	var resultat := []
	for n in range(1, Minerais.PIOCHES.size()):
		var p: Dictionary = Minerais.PIOCHES[n]
		var noms: Array = Minerais.MINERAIS.values().filter(func(m): return m["durete"] == n).map(func(m): return String(m["nom"]).to_lower())
		var a := _commande("pioche:%d" % n, p["nom"], p["prix"], p["recette"], "Pour extraire : %s." % ", ".join(noms))
		if Minerais.pioche() >= n:
			a["etat"] = "porte"
			a["action"] = "Installé"
			a["detail"] = "C'est à toi.\n\nPour extraire : %s." % ", ".join(noms)
		resultat.append(a)
	return resultat


func _chef_d_oeuvre(id: String) -> Dictionary:
	if GameState.possede(id):
		return _article(id)
	var o := Objets.infos(id)
	return _commande(id, o["nom"], o["prix"], Minerais.CHEFS_D_OEUVRE[id], _comparer(o, Objets.infos(GameState.equipes.get(o["emplacement"], ""))))


func _article(id: String) -> Dictionary:
	var o := Objets.infos(id)
	var e: String = o["emplacement"]
	var etat := ""
	if GameState.possede(id):
		etat = "porte" if GameState.equipes.get(e, "") == id else "a_toi"
	return {"id": id, "nom": o["nom"], "prix": GameState.prix(o["prix"]), "etat": etat, "detail": _comparer(o, Objets.infos(GameState.equipes.get(e, "")))}


## Chaque statistique, avec l'écart en vert ou en rouge par rapport à ce qui est porté.
func _comparer(o: Dictionary, porte: Dictionary) -> String:
	var texte := "[color=#cfc7b0]%s[/color]\n\n" % Objets.texte_stats(o["stats"]).replace(", ", "\n")
	if porte.is_empty():
		return texte + "Tu ne portes rien à cet endroit."
	if porte["nom"] == o["nom"]:
		return texte + "C'est ce que tu portes."
	texte += "À la place de : %s\n" % porte["nom"]
	var noms := {"vie": "vie", "defense": "défense", "vitesse": "vitesse", "degats_pouvoir": "pouvoir", "garde": "garde", "degats_arme": "dégâts"}
	for s in noms:
		var ecart: float = float(o["stats"].get(s, 0.0)) - float(porte["stats"].get(s, 0.0))
		if absf(ecart) < 0.001:
			continue
		var pour_cent: bool = s in ["vitesse", "degats_pouvoir"]
		texte += "[color=%s]%+d%s %s[/color]\n" % ["#7fd67f" if ecart > 0.0 else "#e87a6a", roundi(ecart * (100.0 if pour_cent else 1.0)), " %" if pour_cent else "", noms[s]]
	return texte


func apercu(article: Dictionary) -> Dictionary:
	var id: String = article["id"]
	if id.begins_with("pioche:"):
		return {"objet": preload("res://scripts/armes.gd").forger("Pioche_" + id.trim_prefix("pioche:"))}
	if id.contains(":"):
		var vue := MeshInstance3D.new()
		vue.mesh = preload("res://scripts/ressources_modeles.gd").modele(id.get_slice(":", 1), 0)
		var plateau := Node3D.new()
		plateau.add_child(vue)
		return {"objet": plateau}
	var tenue: Dictionary = GameState.equipes.duplicate()
	tenue[Objets.infos(id)["emplacement"]] = id
	return {"tenue": tenue}


func acheter(article: Dictionary) -> String:
	var id: String = article["id"]
	if id.begins_with("materiau:"):
		GameState.ajouter_materiau(id.trim_prefix("materiau:"), 3)
		return "Et trois %s, bien emballés !" % Objets.nom_materiau(id.trim_prefix("materiau:"))
	if id.begins_with("lingot:"):
		var m := id.trim_prefix("lingot:")
		if GameState.retirer_materiaux(Minerais.LINGOTS[m]["recette"]):
			GameState.ajouter_materiau(m, 1)
		return "Et voilà, encore chaud ! Tu en as %d." % int(GameState.inventaire.get(m, 0))
	if id.begins_with("pioche:"):
		var n := int(id.trim_prefix("pioche:"))
		if GameState.retirer_materiaux(Minerais.PIOCHES[n]["recette"]):
			GameState.drapeaux["pioche"] = maxi(n, Minerais.pioche())
		return "%s : elle mordra la roche, celle-là !" % article["nom"]
	if Minerais.CHEFS_D_OEUVRE.has(id):
		if not GameState.retirer_materiaux(Minerais.CHEFS_D_OEUVRE[id]):
			return ""
	GameState.obtenir_objet(id)
	var porte: bool = GameState.equipes.get(Objets.infos(id)["emplacement"], "") == id
	return "%s : c'est à toi ! %s" % [Objets.infos(id)["nom"], "Ça te va comme un gant." if porte else "Appuie encore pour porter ta trouvaille."]


func utiliser(article: Dictionary) -> String:
	if String(article["id"]).begins_with("vendre:"):
		var m := String(article["id"]).trim_prefix("vendre:")
		if GameState.retirer_materiaux({m: 1}):
			GameState.ajouter_or(_cours(m))
			Sons.jouer("pieces")
		return "Marché conclu : %d or." % _cours(m)
	GameState.equiper(article["id"])
	return "Te voilà avec : %s." % article["nom"]
