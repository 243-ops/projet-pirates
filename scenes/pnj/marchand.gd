extends "res://scenes/pnj/pnj.gd"
## Un marchand de tenues, d'armes, d'armures, de bijoux et de matériaux (voir scripts/objets.gd).
## - boutique = "forge" (armes et armures), "tailleur" (vêtements) ou "bijouterie" ;
## - materiaux_vendus : matériaux qu'il vend par trois, avec leur prix à l'unité.
## On lui parle : son comptoir s'ouvre (scenes/ui/panneau_boutique.gd).

const Objets = preload("res://scripts/objets.gd")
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
	if not materiaux_vendus.is_empty():
		resultat.append({"nom": "Matériaux", "articles": materiaux_vendus.keys().map(func(m): return {
			"id": "materiau:" + String(m), "nom": "%s ×3" % Objets.nom_materiau(m), "prix": GameState.prix(int(materiaux_vendus[m]) * 3), "etat": "",
			"detail": "Pour coudre tes propres tenues (menu Personnage, onglet Couture).\n\nTu en as déjà %d." % int(GameState.inventaire.get(m, 0))})})
	return resultat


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
	if id.begins_with("materiau:"):
		return {}
	var tenue: Dictionary = GameState.equipes.duplicate()
	tenue[Objets.infos(id)["emplacement"]] = id
	return {"tenue": tenue}


func acheter(article: Dictionary) -> String:
	var id: String = article["id"]
	if id.begins_with("materiau:"):
		GameState.ajouter_materiau(id.trim_prefix("materiau:"), 3)
		return "Et trois %s, bien emballés !" % Objets.nom_materiau(id.trim_prefix("materiau:"))
	GameState.obtenir_objet(id)
	var porte: bool = GameState.equipes.get(Objets.infos(id)["emplacement"], "") == id
	return "%s : c'est à toi ! %s" % [Objets.infos(id)["nom"], "Ça te va comme un gant." if porte else "Appuie encore pour porter ta trouvaille."]


func utiliser(article: Dictionary) -> String:
	GameState.equiper(article["id"])
	return "Te voilà avec : %s." % article["nom"]
