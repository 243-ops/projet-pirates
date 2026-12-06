extends "res://scenes/pnj/pnj.gd"
## La marchande du village : sa soupe de poisson rend toute la vie, contre quelques pièces.

@export var prix_soupe := 15

var client: Node3D = null
var vente_en_cours := false


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_servir)


func interagir(joueur: Node3D) -> void:
	client = joueur
	super(joueur)


func _preparer_dialogue(_pnj: Node3D) -> void:
	vente_en_cours = false
	choix = []
	var blesse: bool = client != null and client.vie < client.VIE_MAX
	if blesse and GameState.pieces_or >= prix_soupe:
		vente_en_cours = true
		lignes = [
			"Oh là, tu as l'air mal en point, moussaillon !",
			"Ma soupe de poisson remet n'importe qui sur pied. %d pièces d'or, je te la sers ?" % prix_soupe,
		]
		choix = ["Oui, une soupe ! (%d or)" % prix_soupe, "Non merci"]
	elif blesse:
		lignes = [
			"Tu es blessé… Ma soupe de poisson coûte %d pièces d'or, et tu n'as pas assez." % prix_soupe,
			"Maître Gaspard paie bien ceux qui réussissent son entraînement, tu sais.",
		]
	else:
		lignes = [
			"Bienvenue à mon étal ! Poissons frais, cordages, et la meilleure soupe de l'île.",
			"Reviens me voir si tu te blesses : ma soupe de poisson te remettra d'aplomb pour %d pièces." % prix_soupe,
		]


func _servir(_pnj: Node3D) -> void:
	if not vente_en_cours or client == null or GameState.dernier_choix != 0:
		return
	vente_en_cours = false
	GameState.ajouter_or(-prix_soupe)
	client.soigner()
	GameState.afficher_message("Tu bois la soupe de poisson : vie au maximum ! (−%d or)" % prix_soupe)
