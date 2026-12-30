extends "res://scenes/ennemis/chef.gd"
## L'Amirale Séverine Battant, porteuse du Fruit du Tambour. Tout son combat est en mesure : ses ondes partent sur le temps,
## on les saute en cadence, et qui garde le rythme jusqu'au bout la prend à contretemps.
## Trois rencontres (scripts/amiraute.gd) : elle se retire des deux premières, la troisième se termine par un choix.

signal rencontre_finie(choix: int)

## Part de vie où elle baisse sa mailloche.
const SEUILS := {1: 0.6, 2: 0.35, 3: 0.1}
const TEMPS := 0.92          # secondes entre deux temps
const VITESSE_ONDE := 11.0
const PORTEE := 15.0
const PAROLES := {
	1: ["Halte. … Trois coups parés, deux pas de côté. Vous avez de l'oreille.",
		"On me dit que vous semez le désordre. Moi, je bats la mesure du monde, pour que personne ne tombe.",
		"Je devrais vous arrêter. Mais votre fiche ne dit pas ce que vous avez fait pour ces gens. Je n'aime pas qu'une fiche soit incomplète.",
		"Nous reprendrons ce morceau. En mesure, je vous prie."],
	2: ["Assez. … Lisez ceci. J'ai reçu cet ordre ce matin.",
		"« Vider l'île de ses habitants avant la prochaine lune. Rayer son nom. » Pas de raison. Et pas de signature.",
		"Juste ce sceau : un livre fermé. Le Grand Registre. Trente ans que j'obéis, et je ne sais pas qui tient la plume.",
		"Je vais poser la question. Tout haut. Si l'on se revoit… c'est que la réponse ne m'aura pas plu, ou qu'on me l'aura fait payer."],
	3: ["Voilà. Ma mailloche est par terre.",
		"J'ai posé la question. On m'a répondu par un ordre de plus : vous, ou mon grade. J'ai choisi le combat, parce que je ne savais pas choisir autre chose.",
		"Toute ma vie, j'ai battu la mesure d'une chanson que je n'avais pas lue. À vous de dire comment elle finit."],
}
const CHOIX := ["Garde ta mailloche, et va où tu veux.", "Il me manque un tambour à bord.", "Je brise tes tambours : plus d'Amirauté ici."]

var rencontre := 1
var fini := false
var _touche_par_l_onde := false
var _faiblesse := 0.0


func _ready() -> void:
	id = "battant"
	super._ready()
	distance_detection = 60.0
	distance_abandon = 90.0


func _process(delta: float) -> void:
	super._process(delta)
	_faiblesse = maxf(_faiblesse - delta, 0.0)


## Elle arrive d'un bond, dans un roulement.
func arriver() -> void:
	var sol := global_position
	set_physics_process(false)
	global_position = sol + Vector3.UP * 26.0
	Sensations.zone(get_parent(), sol, 3.2, 1.5)
	for i in 5:
		Sons.jouer("tambour_sec", sol, -2.0)
		await get_tree().create_timer(0.24, false).timeout
	var a := create_tween()
	a.tween_property(self, "global_position", sol, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await a.finished
	set_physics_process(true)
	Sons.jouer("tambour", sol, 4.0)
	Effets.onde(get_parent(), sol + Vector3.UP * 0.3, couleur, 9.0, 0.6)
	Effets.poussiere(get_parent(), sol, 26, 1.1)
	Sensations.secouer_depuis(self, sol, 0.9)
	en_chasse = true


## Une fois sur deux, elle joue ; sinon elle frappe comme les autres chefs.
func _attaquer(joueur: Node3D) -> void:
	if tour % 2 == 1:
		_attaque += 1
		tour += 1
		recharge = delai_attaque
		await _morceau(joueur, _attaque)
	else:
		await super._attaquer(joueur)


func _signature(joueur: Node3D, numero: int) -> void:
	await _morceau(joueur, numero)


## Les temps du morceau (en temps entiers) : plus la rencontre avance, plus il y a de contretemps.
func partition() -> Array:
	match rencontre:
		1: return [1.0, 1.0, 1.0]
		2: return [1.0, 1.0, 1.5, 1.0]
	return [1.0, 1.5, 1.0, 1.0, 1.5] if phase == 1 else [1.0, 1.0, 1.5, 1.0, 1.0, 1.5]


func _morceau(joueur: Node3D, numero: int) -> void:
	var temps := partition()
	var allure := TEMPS * (0.92 if phase == 2 else 1.0)
	temps_action = 1.0
	velocity = Vector3.ZERO
	_touche_par_l_onde = false
	modele.jouer("Hache_Arme", 1.0, 0.2)
	# Deux coups secs donnent le tempo avant la première onde.
	for i in 2:
		Sons.jouer("tambour_sec", global_position)
		Sensations.chiffre(get_parent(), global_position + Vector3.UP * 3.4, str(2 - i), couleur, true)
		temps_action = allure + 0.6
		if not await _attendre(allure, numero):
			return
	for t: float in temps:
		temps_action = allure * 1.5 + 0.8
		modele.jouer_action("Hache_Haute", 1.7, 0.05)
		Sons.jouer("tambour", global_position, 2.0)
		Sensations.secouer_depuis(self, global_position, 0.25)
		_onde_sonore(joueur)
		if not await _attendre(allure * t, numero):
			return
	temps_action = 0.9
	if not await _attendre(0.75, numero):
		return
	if not _touche_par_l_onde and is_instance_valid(joueur) and _a_plat(joueur.global_position - global_position) < PORTEE:
		_faiblesse = 3.0
		temps_action = 2.6
		recharge = 1.2
		modele.jouer_action("Hit_A", 0.6)
		Sensations.chiffre(get_parent(), global_position + Vector3.UP * 3.2, "À contretemps !", Color(1.0, 0.9, 0.5), true)
		GameState.afficher_message("Tu as gardé la mesure : l'Amirale perd la sienne. Frappe !")


## Un anneau qui court au ras du sol : il faut être en l'air quand il passe.
func _onde_sonore(joueur: Node3D) -> void:
	var centre := global_position
	var anneau := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = 0.94
	tore.outer_radius = 1.0
	tore.rings = 64
	tore.ring_segments = 6
	anneau.mesh = tore
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(couleur, 0.85)
	anneau.material_override = m
	get_parent().add_child(anneau)
	anneau.global_position = centre + Vector3.UP * 0.35
	var r := 0.8
	var passe := false
	while r < PORTEE and is_inside_tree() and not fini:
		anneau.scale = Vector3(r, 2.2, r)
		m.albedo_color.a = 0.85 * (1.0 - smoothstep(PORTEE * 0.6, PORTEE, r))
		await get_tree().physics_frame
		if not is_inside_tree():
			break
		r += VITESSE_ONDE * get_physics_process_delta_time()
		if passe or not is_instance_valid(joueur) or not joueur.is_inside_tree():
			continue
		if _a_plat(joueur.global_position - centre) < r:
			passe = true
			if joueur.is_on_floor() and absf(joueur.global_position.y - centre.y) < 2.2:
				_touche_par_l_onde = true
				joueur.subir_degats(int(degats * 0.8), centre)
	anneau.queue_free()


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	if fini:
		return
	if _faiblesse > 0.0:
		degats_recus = int(degats_recus * 1.6)
	var plancher := int(vie_max * float(SEUILS[rencontre]))
	super.subir_degats(mini(degats_recus, maxi(vie - plancher, 0)), origine)
	if vie <= plancher:
		_ceder.call_deferred()


## Elle baisse son arme : on parle.
func _ceder() -> void:
	if fini:
		return
	fini = true
	mort = true
	_interrompre()
	remove_from_group("ennemi")
	velocity = Vector3.ZERO
	GameState.chef_change.emit("", 0, 1)
	annonce = false
	modele.jouer("Idle")
	Sons.jouer("tambour_sec", global_position)
	Sensations.arret(self, 0.6, 0.3)
	await get_tree().create_timer(1.1).timeout
	while GameState.en_dialogue:
		await get_tree().create_timer(0.3).timeout
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		_tourner_vers(joueur.global_position - global_position, 1.0)
	GameState.demarrer_dialogue(self, nom, PackedStringArray(PAROLES[rencontre]), PackedStringArray(CHOIX if rencontre == 3 else []))


func fin_dialogue() -> void:
	var choix := GameState.dernier_choix
	# Partir sans répondre, c'est la laisser aller.
	if rencontre == 3 and choix < 0:
		choix = 0
	rencontre_finie.emit(choix)
	if rencontre == 3 and choix == 2:
		Sons.jouer("bois_brise", global_position)
		Effets.explosion(get_parent(), global_position + Vector3.UP, couleur, 2.0)
	partir()


func partir() -> void:
	set_physics_process(false)
	Sons.jouer("tambour", global_position)
	Effets.onde(get_parent(), global_position + Vector3.UP * 0.3, couleur, 7.0, 0.5)
	Effets.poussiere(get_parent(), global_position, 20, 1.0)
	var a := create_tween()
	a.tween_property(self, "global_position", global_position + Vector3(6, 30, 6), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	a.tween_callback(queue_free)
