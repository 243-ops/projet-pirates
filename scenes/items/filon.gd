extends StaticBody3D
## Un filon à la pioche (scripts/minerais.gd) : E, et le pirate pioche jusqu'à ce que la roche cède.
## Il s'arrête s'il s'éloigne ou s'il est touché ; les coups déjà donnés restent acquis. Le filon se reforme plus tard.
## +Y = vers l'extérieur de la paroi.

const Objets = preload("res://scripts/objets.gd")
const Minerais = preload("res://scripts/minerais.gd")
const Modeles = preload("res://scripts/ressources_modeles.gd")
const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Habillage = preload("res://scripts/habillage.gd")
const Armes = preload("res://scripts/armes.gd")
const DELAI_REPOUSSE := 420.0
const DUREE_COUP := 0.7
const IMPACT := 0.4

@export var materiau := "cuivre"
@export var distance_interaction := 2.7

var coups_restants := 0
var vue := MeshInstance3D.new()
var _forme := CollisionShape3D.new()
var _occupe := false


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("filon")
	add_to_group("modele_solide")
	coups_restants = Minerais.MINERAIS[materiau]["coups"]
	var tirage := RandomNumberGenerator.new()
	tirage.seed = hash(position.snappedf(0.1))
	vue.mesh = Modeles.modele("filon_" + materiau, tirage.randi() % Modeles.VARIANTES)
	vue.visibility_range_end = 70.0
	add_child(vue)
	var boule := SphereShape3D.new()
	boule.radius = 0.42
	_forme.shape = boule
	_forme.position.y = 0.1
	add_child(_forme)
	add_child(Modeles.eclat(0.5))


func texte_invite() -> String:
	var m: Dictionary = Minerais.MINERAIS[materiau]
	if Minerais.pioche() < int(m["durete"]):
		return "E : %s (il faut : %s)" % [m["nom"], String(Minerais.PIOCHES[m["durete"]]["nom"]).to_lower()]
	return "E : extraire : %s" % m["nom"]


func interagir(joueur: Node3D) -> void:
	if _occupe:
		return
	var m: Dictionary = Minerais.MINERAIS[materiau]
	if Minerais.pioche() < int(m["durete"]):
		GameState.afficher_message("La roche est trop dure. Il te faut : %s, chez un forgeron." % String(Minerais.PIOCHES[m["durete"]]["nom"]).to_lower()
			if Minerais.pioche() > 0 else "Il te faut une pioche : les forgerons en vendent.")
		return
	_occupe = true
	remove_from_group("interactif")
	var modele: Node3D = joueur.modele
	modele.tenir_objet(Armes.forger("Pioche_%d" % Minerais.pioche()), 0.95)
	var vie: int = joueur.vie
	while coups_restants > 0 and _peut_piocher(joueur, vie):
		vie = joueur.vie
		_se_tourner(joueur)
		joueur.temps_action = DUREE_COUP
		modele.jouer_action("Pioche", 1.0, 0.12)
		await get_tree().create_timer(IMPACT, false).timeout
		if not is_inside_tree() or not _peut_piocher(joueur, vie):
			break
		_frapper(joueur, m)
		await get_tree().create_timer(DUREE_COUP - IMPACT, false).timeout
		if not is_inside_tree():
			break
	if is_instance_valid(joueur):
		Habillage.rendre_arme(modele, Objets)
	_occupe = false
	if coups_restants > 0 and is_inside_tree():
		add_to_group("interactif")


func _peut_piocher(joueur: Node3D, vie: int) -> bool:
	return is_instance_valid(joueur) and is_inside_tree() and not joueur.mort and not joueur.en_bateau and joueur.vie >= vie \
		and joueur.global_position.distance_to(global_position) < distance_interaction + 0.5


func _se_tourner(joueur: Node3D) -> void:
	var vers := global_position - joueur.global_position
	if Vector2(vers.x, vers.z).length() > 0.05:
		joueur.corps.rotation.y = atan2(-vers.x, -vers.z)


func _frapper(joueur: Node3D, m: Dictionary) -> void:
	# Une meilleure pioche que nécessaire travaille deux fois plus vite.
	coups_restants = maxi(coups_restants - (2 if Minerais.pioche() > int(m["durete"]) else 1), 0)
	var lieu := global_position + global_basis.y.normalized() * 0.35 + (joueur.global_position + Vector3.UP - global_position).normalized() * 0.2
	Sons.jouer("pierre_brisee" if coups_restants == 0 else "impact", global_position, -4.0, 0.2)
	Effets.bouffee(get_parent(), lieu, (m["gangue"] as Color).lightened(0.2), 9, 0.07, 0.6, 3.2, Vector3(0, -9.8, 0))
	Effets.bouffee(get_parent(), lieu, Color(1.0, 0.75, 0.35) * 1.6, 6, 0.03, 0.25, 4.5, Vector3(0, -6, 0), true)
	Sensations.secouer(0.22 if coups_restants > 0 else 0.4)
	vue.position = Vector3(randf_range(-0.02, 0.02), -0.02, randf_range(-0.02, 0.02))
	create_tween().tween_property(vue, "position", Vector3.ZERO, 0.12)
	if coups_restants == 0:
		_ceder(m)


func _ceder(m: Dictionary) -> void:
	var n := 2 + randi() % 2 if int(m["durete"]) <= 1 else (1 + randi() % 2 if int(m["durete"]) < 4 else 1)
	if randf() < 0.1 * (GameState.niveau_competence("recolte") - 1):
		n += 1
	GameState.ajouter_materiau(materiau, n)
	GameState.gagner_competence("recolte", 3 * int(m["durete"]))
	GameState.gagner_xp(4 * int(m["durete"]))
	GameState.afficher_message("+%d %s" % [n, m["nom"]])
	Effets.eclat(get_parent(), global_position + global_basis.y.normalized() * 0.3, (m["bout"] as Color).lightened(0.2), 16, 3.0)
	visible = false
	_forme.set_deferred("disabled", true)
	await get_tree().create_timer(DELAI_REPOUSSE).timeout
	if is_inside_tree():
		coups_restants = m["coups"]
		visible = true
		_forme.disabled = false
		add_to_group("interactif")
