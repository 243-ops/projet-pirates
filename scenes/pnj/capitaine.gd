extends "res://scenes/pnj/pnj.gd"
## Le capitaine du port : il confie la première barque une fois l'entraînement réussi.

var barque_presentee := false


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)
	add_to_group("sauvegarde")


func donnees_sauvegarde() -> Dictionary:
	return {"barque_presentee": barque_presentee}


func charger_sauvegarde(donnees: Dictionary) -> void:
	barque_presentee = donnees.get("barque_presentee", false)


func _preparer_dialogue(_pnj: Node3D) -> void:
	if not GameState.bateau_debloque:
		lignes = [
			"Halte, moussaillon ! Je suis %s, je surveille le port." % nom,
			"Une barque, toi ? Prouve d'abord ta valeur à Maître Gaspard, au terrain d'entraînement à l'est.",
		]
	elif not barque_presentee:
		lignes = [
			"Gaspard m'a parlé de toi ! Il paraît que tu as chassé des bandits.",
			"Alors cette barque est à toi. Elle est amarrée au bout du ponton.",
			"Monte à bord avec E. ZQSD pour naviguer, et E près d'une côte pour débarquer.",
			"Et n'oublie pas : un porteur de fruit coule comme une pierre. Ne tombe pas à l'eau !",
		]
	else:
		lignes = ["Bon vent, moussaillon ! La mer est vaste, et d'autres îles t'attendent."]


func _on_dialogue_termine(_pnj: Node3D) -> void:
	if GameState.bateau_debloque and not barque_presentee:
		barque_presentee = true
		GameState.definir_quete("Monte dans ta barque au bout du ponton (E) et prends la mer !")
