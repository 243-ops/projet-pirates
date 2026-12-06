extends Node3D
## Scène principale : le monde (îles, océan), le joueur, les missions et l'interface.
## L'interface (scenes/ui/hud.tscn) écoute GameState toute seule.
## Au lancement, la partie sauvegardée est rechargée s'il y en a une.


func _ready() -> void:
	_demarrer.call_deferred()


func _demarrer() -> void:
	if GameState.charger():
		GameState.afficher_message("Partie reprise. Bon retour, pirate !")
	else:
		GameState.afficher_message("Bienvenue, pirate ! Un fruit étrange brille au sommet de la colline…")
