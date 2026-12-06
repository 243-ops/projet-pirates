extends Node3D
## Mission d'entraînement de Maître Gaspard.
## 1. Briser les tonneaux et les rochers (placés sur les repères « Cibles »).
## 2. Repousser les bandits (qui apparaissent sur les repères « Bandits »).
## 3. Revenir voir l'instructeur : pièces d'or, et le premier bateau est débloqué.
## Pour changer le terrain : déplacer ou ajouter des repères dans l'éditeur.
## Un repère dont le nom commence par « Rocher » fait apparaître un rocher.

const SCENE_TONNEAU = preload("res://scenes/items/tonneau.tscn")
const SCENE_ROCHER = preload("res://scenes/items/rocher.tscn")
const SCENE_BANDIT = preload("res://scenes/ennemis/bandit.tscn")

enum Etape { ACCUEIL, CIBLES, BANDITS, RECOMPENSE, FINIE }

@export var recompense_or := 100

var etape := Etape.ACCUEIL
var restants := 0
var total := 0

@onready var instructeur = $Instructeur


func _ready() -> void:
	instructeur.va_parler.connect(_preparer_dialogue)
	instructeur.dialogue_termine.connect(_on_dialogue_termine)
	GameState.fruit_obtained.connect(func(_nom): _definir_quete_accueil())
	add_to_group("sauvegarde")
	GameState.partie_chargee.connect(func():
		if etape == Etape.ACCUEIL and GameState.has_fruit:
			_definir_quete_accueil())


func donnees_sauvegarde() -> Dictionary:
	# Une mission interrompue reprend au début (les cibles et bandits ne sont pas enregistrés).
	var e := etape
	if e == Etape.CIBLES or e == Etape.BANDITS:
		e = Etape.ACCUEIL
	return {"etape": e}


func charger_sauvegarde(donnees: Dictionary) -> void:
	etape = int(donnees.get("etape", Etape.ACCUEIL)) as Etape


func _definir_quete_accueil() -> void:
	if etape == Etape.ACCUEIL:
		GameState.definir_quete("Va voir Maître Gaspard au terrain d'entraînement (à l'est de la plage).",
			instructeur.global_position)


func _preparer_dialogue(_pnj: Node3D) -> void:
	var nom: String = instructeur.nom
	match etape:
		Etape.ACCUEIL:
			if GameState.has_fruit:
				instructeur.lignes = [
					"Holà, moussaillon ! Je suis %s, j'entraîne les jeunes pirates de l'île." % nom,
					"Tu as mangé un fruit ? Alors montre-moi ce que vaut ton pouvoir !",
					"Brise les 4 tonneaux et les 2 rochers du terrain.",
					"Les rochers sont coriaces : grossis ton pouvoir (touche 2) ou rends-le plus rapide (touche 3).",
				]
			else:
				instructeur.lignes = [
					"Holà, moussaillon ! Je suis %s, j'entraîne les jeunes pirates de l'île." % nom,
					"Mais tu n'as aucun pouvoir… On dit qu'un fruit étrange pousse au sommet de la colline.",
					"Mange-le, puis reviens me voir !",
				]
		Etape.CIBLES:
			instructeur.lignes = ["Encore %d cible%s à briser. Courage !" % [restants, "s" if restants > 1 else ""]]
		Etape.BANDITS:
			instructeur.lignes = ["Ce n'est pas le moment de bavarder : les bandits sont là ! Vise bien !"]
		Etape.RECOMPENSE:
			instructeur.lignes = [
				"Tu as chassé ces bandits ! Je n'avais pas vu ça depuis des années.",
				"Voici %d pièces d'or. Tu les as bien méritées." % recompense_or,
				"Et ce n'est pas tout : le capitaine du port a une barque pour toi. Va le voir au ponton, au sud !",
			]
		Etape.FINIE:
			instructeur.lignes = ["Ton avenir est en mer, moussaillon ! Mais reviens t'entraîner quand tu veux."]


func _on_dialogue_termine(_pnj: Node3D) -> void:
	match etape:
		Etape.ACCUEIL:
			if GameState.has_fruit:
				_lancer_cibles()
		Etape.RECOMPENSE:
			etape = Etape.FINIE
			GameState.ajouter_or(recompense_or)
			GameState.debloquer_bateau()
			GameState.afficher_message("+%d pièces d'or !" % recompense_or)
			var capitaine := get_tree().get_first_node_in_group("capitaine_port") as Node3D
			GameState.definir_quete("Mission accomplie ! Va voir le capitaine du port, au ponton (au sud).",
				capitaine.global_position if capitaine else null)
			GameState.sauvegarder(true)


# --- Étape 1 : les cibles ---------------------------------------------------

func _lancer_cibles() -> void:
	etape = Etape.CIBLES
	var reperes := $Cibles.get_children()
	total = reperes.size()
	restants = total
	for repere: Node3D in reperes:
		var scene: PackedScene = SCENE_ROCHER if String(repere.name).begins_with("Rocher") else SCENE_TONNEAU
		var cible = scene.instantiate()
		add_child(cible)
		cible.global_transform = repere.global_transform
		cible.detruite.connect(_on_cible_detruite)
	_quete_cibles()


func _quete_cibles() -> void:
	GameState.definir_quete("Entraînement : brise les tonneaux et les rochers (%d / %d)." % [total - restants, total],
		global_position)


func _on_cible_detruite(_cible: Node3D) -> void:
	restants -= 1
	_quete_cibles()
	if restants > 0:
		return
	GameState.afficher_message("Gaspard : « Bien joué ! … Attention, des bandits arrivent par la plage ! »")
	await get_tree().create_timer(2.0).timeout
	_lancer_bandits()


# --- Étape 2 : les bandits --------------------------------------------------

func _lancer_bandits() -> void:
	etape = Etape.BANDITS
	var reperes := $Bandits.get_children()
	total = reperes.size()
	restants = total
	for repere: Node3D in reperes:
		var bandit = SCENE_BANDIT.instantiate()
		add_child(bandit)
		bandit.global_transform = repere.global_transform
		bandit.vaincu.connect(_on_bandit_vaincu)
	_quete_bandits()


func _quete_bandits() -> void:
	GameState.definir_quete("Entraînement : repousse les bandits (%d / %d)." % [total - restants, total],
		global_position)


func _on_bandit_vaincu(_bandit: Node3D) -> void:
	restants -= 1
	_quete_bandits()
	if restants > 0:
		return
	etape = Etape.RECOMPENSE
	GameState.afficher_message("Les bandits sont en fuite ! Retourne voir Maître Gaspard.")
	GameState.definir_quete("Retourne voir Maître Gaspard pour ta récompense.", instructeur.global_position)
