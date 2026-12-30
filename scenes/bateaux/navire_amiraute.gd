extends "res://scenes/bateaux/navire_bandit.gd"
## Un navire de l'Amirauté d'Airain. Il laisse passer un inconnu, salue un faux pavillon de loin,
## et prend en chasse un pirate déclaré. C'est scripts/amiraute.gd qui l'envoie et tient l'alerte.

const Renommee = preload("res://scripts/renommee.gd")
## Classe → modèle, coque, part de la vitesse du joueur, dégâts, délai de tir, repérage, or, rayon de patrouille.
const CLASSES := {
	"patrouille": {"type": "garde_cote", "vie": 110, "allure": 0.62, "degats": 8, "delai": 3.6, "vue": 62.0, "or": 70, "rayon": 48.0, "coque": 4.0},
	"chasseur": {"type": "chasseur", "vie": 170, "allure": 0.86, "degats": 10, "delai": 3.0, "vue": 85.0, "or": 120, "rayon": 40.0, "coque": 5.0},
	"vaisseau": {"type": "vaisseau", "vie": 420, "allure": 0.6, "degats": 16, "delai": 2.3, "vue": 95.0, "or": 320, "rayon": 40.0, "coque": 7.0},
}
const NOMS := {
	"patrouille": ["Le Règlement", "La Consigne", "Le Tampon Sec", "L'Article Neuf", "La Ponctuelle"],
	"chasseur": ["L'Inflexible", "La Sentence", "Le Rappel à l'Ordre", "L'Aiguillon", "La Contrainte"],
	"vaisseau": ["Le Marteau d'Airain", "La Raison du Plus Fort", "Le Dernier Mot"],
}
## De si près, un faux pavillon ne trompe plus personne.
const DISTANCE_CONTROLE := 26.0

var classe := "patrouille"
var amiraute: Node
var _provoque := false
var _hele := false


func _ready() -> void:
	var c: Dictionary = CLASSES[classe]
	var rang := Renommee.rang()
	type_navire = c["type"]
	nom_navire = NOMS[classe].pick_random()
	vie_max = int(c["vie"] * (1.0 + 0.09 * rang))
	degats = int(c["degats"] * (1.0 + 0.06 * rang))
	delai_tir = c["delai"]
	distance_reperage = c["vue"]
	distance_abandon = c["vue"] * 1.7
	recompense_or = c["or"]
	rayon_patrouille = c["rayon"]
	rayon_coque = c["coque"]
	drapeau_coule = ""
	recharge = 4.0
	super._ready()
	add_to_group("navire_amiraute")
	for e in get_children():
		if e is Label3D:
			e.modulate = Color(0.92, 0.78, 0.5)


func est_ennemi() -> bool:
	return etat == Etat.CHASSE or (_provoque and etat != Etat.NAUFRAGE)


func _chercher_barque() -> Node3D:
	var b := super._chercher_barque()
	if b == null:
		return null
	var distance := global_position.distance_to(b.global_position)
	if amiraute.faux_pavillon and not _provoque:
		if distance > DISTANCE_CONTROLE:
			return null
		amiraute.demasquer(self)
	if not _provoque and Renommee.rang() == 0 and amiraute.niveau_alerte() == 0:
		return null
	if not _hele:
		_hele = true
		recharge = maxf(recharge, 3.5)
		vitesse_chasse = maxf(6.0, b._vitesse_max() * float(CLASSES[classe]["allure"]))
		GameState.afficher_message("%s : « Au nom de l'Amirauté, mettez en panne ! »" % nom_navire)
		Sons.jouer("conque", global_position)
	return b


## L'Amirauté sait à peu près où chercher : la patrouille se déplace vers ce point.
func chercher_vers(p: Vector3) -> void:
	if etat == Etat.PATROUILLE:
		centre_patrouille = centre_patrouille.move_toward(p, 40.0)


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	if etat == Etat.NAUFRAGE:
		return
	_provoque = true
	amiraute.signaler(9.0)
	super.subir_degats(degats_recus, origine)


func _couler() -> void:
	super._couler()
	GameState.ajouter_compteur("amiraute_coules")
	amiraute.signaler(18.0)
