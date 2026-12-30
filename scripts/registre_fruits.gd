extends RefCounted
## Le registre des fruits du monde : qui porte quoi. Un fruit pris n'est plus tiré pour personne d'autre ;
## un fruit abandonné revient dans le monde. À plusieurs joueurs, c'est l'hôte du monde qui tient ce registre
## (`GameState.drapeaux["porteurs"]`, sauvegardé avec la partie) : lui seul appelle `tirer()`.

const Fruits = preload("res://scripts/fruits.gd")
## Le porteur par défaut : le joueur de cette machine.
const MOI := "joueur"
## Fruits des personnages du jeu : jamais tirés pour un joueur.
const RESERVES := {
	"Fruit de l'Orage": "Nérée",
	"Fruit de la Braise": "Kaël",
	# Gardés pour les officiers de l'Amirauté d'Airain.
	"Fruit du Bronze": "Amirauté", "Fruit de la Banquise": "Amirauté", "Fruit du Gouffre": "Amirauté",
	"Fruit de l'Éclipse": "Amirauté", "Fruit du Tambour": "Amirauté", "Fruit du Météore": "Amirauté",
}


## Une amirale vaincue perd son fruit : il retourne dans le monde.
static func reserve(fruit: String) -> bool:
	if fruit == "Fruit du Tambour" and GameState.drapeaux.get("battant_vaincue", false):
		return false
	return RESERVES.has(fruit)


## {fruit: porteur}
static func porteurs() -> Dictionary:
	if not GameState.drapeaux.get("porteurs") is Dictionary:
		GameState.drapeaux["porteurs"] = {}
	var p: Dictionary = GameState.drapeaux["porteurs"]
	# Une partie commencée avant le registre : le fruit déjà mangé y entre tout seul.
	if GameState.has_fruit and GameState.nom_fruit != "" and not p.values().has(MOI):
		p[GameState.nom_fruit] = MOI
	return p


static func libres() -> Array:
	var pris := porteurs()
	return Fruits.tous().keys().filter(func(f): return not reserve(f) and not pris.has(f))


static func est_libre(fruit: String) -> bool:
	return Fruits.tous().has(fruit) and not reserve(fruit) and not porteurs().has(fruit)


## Tire un fruit libre et le réserve aussitôt : deux tirages ne donnent jamais le même. "" s'il n'en reste plus.
static func tirer(porteur := MOI) -> String:
	var choix := libres()
	if choix.is_empty():
		return ""
	var hasard := RandomNumberGenerator.new()
	hasard.randomize()
	var fruit: String = choix[hasard.randi() % choix.size()]
	prendre(fruit, porteur)
	return fruit


## Un porteur n'a qu'un fruit : l'ancien retourne dans le monde.
static func prendre(fruit: String, porteur := MOI) -> void:
	var p := porteurs()
	rendre(porteur)
	p[fruit] = porteur


static func rendre(porteur: String) -> void:
	var p: Dictionary = GameState.drapeaux.get("porteurs", {}) if GameState.drapeaux.get("porteurs") is Dictionary else {}
	for f in p.keys():
		if p[f] == porteur:
			p.erase(f)
