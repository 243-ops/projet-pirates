extends "res://scenes/pnj/pnj.gd"
## Le barbier : contre quelques pièces, on change de coiffure, de couleur de cheveux ou de signe
## particulier (scenes/ui/creation_personnage.gd en mode « barbier »). Le fauteuil est le nœud « Fauteuil » voisin.

const PRIX := 40

@export var fauteuil: NodePath = ^"../Decor/Fauteuil"


func _ready() -> void:
	super()
	va_parler.connect(func(_p):
		lignes = PackedStringArray(["Zacharie Rase-Mottes, pour te servir. J'ai coiffé des amiraux… et ce qu'il en restait.",
			"Installe-toi. Coupe, teinture, cicatrice de spectacle : %d pièces, et on ne paie que si ça plaît." % GameState.prix(PRIX)])
		choix = PackedStringArray(["M'asseoir dans le fauteuil", "Une autre fois"]))
	dialogue_termine.connect(func(_p):
		if GameState.dernier_choix == 0:
			coiffer())


func coiffer() -> void:
	var scene := get_tree().current_scene
	if not scene.has_method("ouvrir_barbier"):
		return
	var siege: Node3D = get_node(fauteuil)
	var place := global_position
	var angle := angle_de_repos
	# Il passe derrière le fauteuil.
	global_position = siege.global_position + siege.global_basis * Vector3(0.5, 0, -0.74)
	angle_de_repos = siege.global_rotation.y + PI + 0.45
	corps.global_rotation.y = angle_de_repos
	modele.jouer("Coiffe")
	await scene.ouvrir_barbier(siege, GameState.prix(PRIX))
	global_position = place
	angle_de_repos = angle
	modele.jouer(animation_repos)
