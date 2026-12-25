extends "res://scenes/ennemis/bandit.gd"
## Le chef d'une île : beaucoup de vie, trois attaques annoncées au sol et une deuxième phase.
## - fente : il fonce tout droit (couloir rouge) ;
## - onde : il frappe le sol, saute ou sors du cercle ;
## - salve : des tirs en éventail.
## Une fois battu, il ne revient pas (drapeau « chef_<id> »).

## id de l'île → nom, apparence, couleur de ses attaques.
const CHEFS := {
	"mycelia": {"nom": "Dame Amanite", "modele": "Characters_Anne", "couleur": Color(0.85, 0.4, 1.0)},
	"marais": {"nom": "Le Veilleur Noyé", "modele": "Characters_Mako", "couleur": Color(0.45, 0.95, 0.6)},
	"braisebec": {"nom": "Henrik Cœur-de-Forge", "modele": "Characters_Henry", "couleur": Color(1.0, 0.45, 0.12)},
	"givre": {"nom": "Mordgel", "modele": "Characters_Sharky", "couleur": Color(0.5, 0.85, 1.0)},
	"coques": {"nom": "L'Amiral Vert-de-Gris", "modele": "Characters_Captain_Barbarossa", "couleur": Color(0.35, 0.95, 0.75)},
}

var id := "mycelia"
var nom := ""
var couleur := Color.WHITE
var phase := 1
var tour := 0
## Vrai quand sa barre de vie est affichée en haut de l'écran.
var annonce := false


func _ready() -> void:
	var fiche: Dictionary = CHEFS[id]
	nom = fiche["nom"]
	couleur = fiche["couleur"]
	apparence = load("res://assets/quaternius/pirate-kit/%s.gltf" % fiche["modele"])
	stable = true
	distance_attaque = 9.0
	distance_detection = 20.0
	delai_attaque = 1.5
	corps.scale = Vector3.ONE * 1.55
	super._ready()
	$BarreDeVie.hide()
	var lueur := OmniLight3D.new()
	lueur.light_color = couleur
	lueur.light_energy = 1.2
	lueur.omni_range = 6.0
	lueur.position.y = 2.0
	add_child(lueur)


func _process(_delta: float) -> void:
	if mort:
		return
	if en_chasse:
		GameState.chef_change.emit(nom, vie, vie_max)
	elif annonce:
		GameState.chef_change.emit("", 0, 1)
	annonce = en_chasse


func _exit_tree() -> void:
	if annonce:
		GameState.chef_change.emit("", 0, 1)


func _attaquer(joueur: Node3D) -> void:
	_attaque += 1
	var numero := _attaque
	tour += 1
	recharge = delai_attaque * (0.65 if phase == 2 else 1.0)
	var distance := _a_plat(joueur.global_position - global_position)
	if distance < 4.0 and tour % 3 != 0:
		await _onde(joueur, numero)
	elif tour % 2 == 0:
		await _salve(joueur, numero)
	else:
		await _fente(joueur, numero)


func _fente(joueur: Node3D, numero: int) -> void:
	var duree := 0.55 if phase == 2 else 0.8
	temps_action = duree + 0.75
	var vers: Vector3 = joueur.global_position - global_position
	vers.y = 0.0
	vers = vers.normalized()
	_tourner_vers(vers, 1.0)
	Sensations.zone(get_parent(), global_position, 1.2, duree, atan2(-vers.x, -vers.z), 10.5)
	modele.jouer("Idle_Sword")
	if not await _attendre(duree, numero):
		return
	modele.jouer_action("Sword_Slash", 1.3)
	Sons.jouer("vent", global_position)
	Effets.poussiere(get_parent(), global_position, 10, 0.7)
	velocity = vers * 22.0
	var touche := false
	for i in 24:
		await get_tree().physics_frame
		if mort or numero != _attaque:
			return
		velocity.x = vers.x * 22.0
		velocity.z = vers.z * 22.0
		if not touche and is_instance_valid(joueur) and joueur.global_position.distance_to(global_position) < 1.9:
			touche = true
			joueur.subir_degats(int(degats * 1.4), global_position)
	Effets.taillade(corps, couleur, 1.0, 1.6)


func _onde(joueur: Node3D, numero: int) -> void:
	var duree := 0.8 if phase == 2 else 1.1
	var rayon := 5.5
	temps_action = duree + 0.5
	var centre := global_position
	Sensations.zone(get_parent(), centre, rayon, duree)
	modele.jouer_action("Jump", 0.8)
	if not await _attendre(duree, numero):
		return
	modele.jouer_action("Sword_Slash", 1.6)
	Effets.onde(get_parent(), centre + Vector3.UP * 0.3, couleur, rayon, 0.35)
	Effets.poussiere(get_parent(), centre, 24, 1.0)
	Effets.eclair(get_parent(), centre, couleur, 4.0, 12.0, 0.3)
	Sensations.secouer_depuis(self, centre, 0.8)
	Sons.jouer("explosion", centre, -4.0)
	# On peut sauter par-dessus l'onde.
	if is_instance_valid(joueur) and _a_plat(joueur.global_position - centre) < rayon and joueur.is_on_floor():
		joueur.subir_degats(int(degats * 1.6), centre)


func _salve(joueur: Node3D, numero: int) -> void:
	var nombre := 7 if phase == 2 else 4
	temps_action = 0.9 + 0.12 * nombre
	modele.jouer("Idle_Gun_Pointing")
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 3.4, "!", couleur, true)
	if not await _attendre(0.7, numero):
		return
	for i in nombre:
		if not is_instance_valid(joueur):
			return
		var depart := global_position + Vector3.UP * 1.7
		var vers: Vector3 = (joueur.global_position + Vector3.UP - depart).normalized()
		vers = vers.rotated(Vector3.UP, (i - (nombre - 1) * 0.5) * 0.17)
		Balle.tirer(get_parent(), depart + vers * 1.3, vers, 14.0, self, int(degats * 0.8), couleur)
		modele.jouer_action("Punch_Right", 1.8)
		Sons.jouer("tir", global_position, -8.0)
		if not await _attendre(0.12, numero):
			return


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	super.subir_degats(degats_recus, origine)
	if phase == 1 and not mort and vie * 2 < vie_max:
		phase = 2
		vitesse *= 1.3
		modele.eclairer(couleur, 1.0)
		Effets.onde(get_parent(), global_position + Vector3.UP, couleur, 7.0, 0.7)
		Sensations.secouer_depuis(self, global_position, 0.9)
		GameState.afficher_message("%s entre dans une colère noire !" % nom)


func _mourir() -> void:
	if mort:
		return
	super._mourir()
	GameState.chef_change.emit("", 0, 1)
	GameState.drapeaux["chef_" + id] = true
	GameState.afficher_message("%s est vaincu ! L'île respire enfin." % nom)
	GameState.gagner_xp(80)
	for materiau in ["perle", "soie", "fil_or"]:
		GameState.ajouter_materiau(materiau, 2)
	Effets.explosion(get_parent(), global_position + Vector3.UP, couleur, 3.0)
	Sensations.arret(self, 0.9, 0.25)
	GameState.sauvegarder(true)
