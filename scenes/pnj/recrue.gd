extends "res://scenes/pnj/pnj.gd"
## Un habitant qu'on peut engager dans son équipage (voir scripts/equipage.gd).
## Il faut un bateau avec une place libre, et assez d'or. Une fois engagé,
## il quitte la terre ferme et apparaît à bord.

const Equipage = preload("res://scripts/equipage.gd")

@export var id_membre := "canonniere"
@export var prix := 80
## Condition pour pouvoir l'engager : drapeaux séparés par des virgules, ou « mission:<id> » (vide = aucune).
@export var condition := ""
## Ce qu'il dit tant que la condition n'est pas remplie.
@export var lignes_condition: PackedStringArray = []
## Ce qu'il dit pour se présenter.
@export var presentation: PackedStringArray = []

var proposition := false


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)
	_partir_si_engage()
	GameState.partie_chargee.connect(_partir_si_engage)


func _partir_si_engage() -> void:
	if GameState.a_dans_equipage(id_membre):
		queue_free()


func _preparer_dialogue(_pnj: Node3D) -> void:
	proposition = false
	choix = []
	if condition != "" and not GameState.condition_remplie(condition):
		lignes = lignes_condition
		return
	lignes = presentation.duplicate()
	var bateau = get_tree().get_first_node_in_group("barque_joueur")
	if not GameState.bateau_debloque or bateau == null:
		lignes.append("Mais tu n'as même pas de bateau ! Reviens quand tu en auras un.")
	elif bateau.places_libres() <= 0:
		lignes.append("Hélas, il n'y a plus de place à bord. Il te faudrait un plus grand navire…")
	elif GameState.pieces_or < prix:
		lignes.append("Je m'engage pour %d pièces d'or. Reviens quand tu les auras !" % prix)
	else:
		proposition = true
		if prix > 0:
			lignes.append("Je m'engage pour %d pièces d'or. Alors, capitaine ?" % prix)
			choix = ["Engager %s (%d or)" % [nom, prix], "Pas maintenant"]
		else:
			lignes.append("Je te dois bien ça. Je peux rejoindre ton équipage ?")
			choix = ["Bienvenue à bord !", "Pas maintenant"]


func _on_dialogue_termine(_pnj: Node3D) -> void:
	if not proposition or GameState.dernier_choix != 0 or GameState.pieces_or < prix:
		return
	proposition = false
	if prix > 0:
		GameState.ajouter_or(-prix)
	GameState.recruter(id_membre)
	var infos := Equipage.infos(id_membre)
	GameState.afficher_message("%s rejoint ton équipage : %s !" % [nom, infos.get("role", "")])
	Sons.jouer("pieces")
	if GameState.equipage.size() >= Equipage.MEMBRES.size():
		GameState.definir_quete("Ton équipage est au complet ! La mer est vaste : d'autres îles t'attendent… (à suivre)")
	GameState.sauvegarder(true)
	remove_from_group("interactif")
	var depart := create_tween()
	depart.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
	depart.tween_callback(queue_free)
