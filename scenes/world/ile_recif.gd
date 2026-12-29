extends "res://scripts/ile.gd"
## Le Récif des Mouettes : une petite île au nord-est, tenue par des bandits.
## Il faut les vaincre tous pour pouvoir ouvrir leur coffre.

@export var drapeau_bandits := "recif_bandits_vaincus"

var restants := 0

@onready var coffre = $Coffre


func _ready() -> void:
	super()
	for bandit in $Bandits.get_children():
		bandit.vaincu.connect(_on_bandit_vaincu)
	restants = $Bandits.get_child_count()
	coffre.verrou = func() -> String:
		if restants > 0:
			return "Les bandits gardent ce coffre ! Il en reste %d." % restants
		return ""
	coffre.ouvert.connect(_on_coffre_ouvert)
	_appliquer_sauvegarde()
	GameState.partie_chargee.connect(_appliquer_sauvegarde)


func _appliquer_sauvegarde() -> void:
	if GameState.drapeaux.get(drapeau_bandits, false):
		restants = 0
		for bandit in $Bandits.get_children():
			bandit.queue_free()


func _process(_delta: float) -> void:
	if GameState.drapeaux.get("recif_decouvert", false):
		set_process(false)
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and distance_a_la_cote(joueur.global_position) < 20.0:
		GameState.drapeaux["recif_decouvert"] = true
		GameState.afficher_message("Voici le %s ! On aperçoit un camp de bandits…" % nom_ile)
		if not GameState.drapeaux.get(coffre.drapeau, false):
			GameState.definir_quete("%s : débarque (E), chasse les bandits et trouve leur trésor." % nom_ile,
				global_position)


func _on_bandit_vaincu(_bandit: Node3D) -> void:
	restants -= 1
	if restants > 0:
		GameState.afficher_message("Bandit vaincu ! Encore %d." % restants)
		return
	GameState.drapeaux[drapeau_bandits] = true
	GameState.afficher_message("Le camp est libéré ! Le coffre des bandits est à toi.")
	GameState.definir_quete("Ouvre le coffre des bandits, près de leur tente (E). Un prisonnier t'appelle aussi…",
		coffre.global_position)
	GameState.sauvegarder(true)


func _on_coffre_ouvert() -> void:
	var capitaine := get_tree().get_first_node_in_group("capitaine_port") as Node3D
	GameState.definir_quete("Trésor trouvé ! Le capitaine Mérou vend un plus gros navire, au port… (400 or)",
		capitaine.global_position if capitaine else null)
