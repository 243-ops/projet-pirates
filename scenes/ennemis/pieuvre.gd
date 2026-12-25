extends Node3D
## La Dévoreuse de Quilles : quand un bateau traverse son repaire, cinq tentacules sortent
## de l'eau autour de lui. Une zone rouge montre où ils vont s'abattre : il faut manœuvrer,
## et tirer au canon sur les tentacules. Elle ne revient pas une fois vaincue.

const Mer = preload("res://scripts/mer.gd")
const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const NOM := "La Dévoreuse de Quilles"
const DRAPEAU := "pieuvre_vaincue"
const NOMBRE := 5
const VIE_TENTACULE := 60
const TERRITOIRE := 55.0

var tentacules: Array = []
var active := false
var recharge := 4.0


## Un tentacule : une cible pour les canons (groupe « navire »).
class Tentacule extends Node3D:
	var vie := VIE_TENTACULE
	var rayon_coque := 3.4
	var repaire: Node3D
	var anim: AnimationPlayer

	func est_ennemi() -> bool:
		return true

	func velocite() -> Vector3:
		return Vector3.ZERO

	func subir_degats(montant: int, _origine: Vector3) -> void:
		if vie <= 0:
			return
		vie -= montant
		Sensations.chiffre(get_parent(), global_position + Vector3.UP * 6.0, str(montant), Color.WHITE, true)
		repaire.touche(self)


func _process(delta: float) -> void:
	if GameState.drapeaux.get(DRAPEAU, false):
		if active:
			_replier()
		return
	var barque := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	var pilotee: bool = barque != null and barque.pilote != null
	var d := INF if barque == null else Vector2(barque.global_position.x - global_position.x, barque.global_position.z - global_position.z).length()
	if not active:
		if pilotee and d < TERRITOIRE:
			_surgir(barque)
		return
	if not pilotee or d > TERRITOIRE * 2.4:
		_replier()
		return
	recharge -= delta
	if recharge <= 0.0:
		recharge = 2.4 + 0.35 * tentacules.size()
		_frapper(barque)


func _surgir(barque: Node3D) -> void:
	active = true
	recharge = 4.0
	GameState.afficher_message("L'eau bouillonne… %s ! Tire sur ses tentacules !" % NOM)
	Sensations.secouer(0.9)
	Sons.jouer("explosion", barque.global_position, -4.0)
	for i in NOMBRE:
		var t := Tentacule.new()
		t.repaire = self
		add_child(t)
		var a := TAU * i / NOMBRE + 0.6
		t.global_position = barque.global_position + Vector3(cos(a), 0, sin(a)) * 21.0
		t.global_position.y = -13.0
		t.rotation.y = -a - PI / 2.0
		t.add_to_group("navire")
		var m: Node3D = load("res://assets/quaternius/pirate-kit/Characters_Tentacle.gltf").instantiate()
		m.scale = Vector3.ONE * 0.62
		t.add_child(m)
		t.anim = m.find_child("AnimationPlayer", true, false)
		_jouer(t, "Tentacle_Idle", true)
		tentacules.append(t)
		Effets.gerbe_eau(get_parent(), t.global_position)
		t.create_tween().tween_property(t, "position:y", 0.0, 1.4).set_delay(0.15 * i).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_barre()


func _jouer(t: Tentacule, nom: String, boucle := false) -> void:
	if t.anim and t.anim.has_animation(nom):
		if boucle:
			t.anim.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		t.anim.play(nom, 0.3)


## Le tentacule le plus proche s'abat là où le bateau va passer.
func _frapper(barque: Node3D) -> void:
	var proche: Tentacule = null
	for t in tentacules:
		if proche == null or t.global_position.distance_to(barque.global_position) < proche.global_position.distance_to(barque.global_position):
			proche = t
	if proche == null:
		return
	var lieu: Vector3 = barque.global_position + barque.velocite() * 0.7
	lieu.y = 0.9
	Sensations.zone(self, lieu, 6.0, 1.6)
	_jouer(proche, "Tentacle_Attack")
	await get_tree().create_timer(1.6, false).timeout
	if not active or not is_instance_valid(barque):
		return
	Effets.gerbe_eau(get_parent(), lieu)
	Effets.onde(get_parent(), lieu, Color(0.7, 0.9, 1.0), 7.0, 0.6)
	Sensations.secouer_depuis(self, lieu, 0.9, 50.0)
	Sons.jouer("plouf", lieu)
	if barque.pilote and Vector2(barque.global_position.x - lieu.x, barque.global_position.z - lieu.z).length() < 6.0 + barque.rayon_coque * 0.4:
		barque.subir_degats(22, lieu)
	if is_instance_valid(proche):
		_jouer(proche, "Tentacle_Idle", true)


func touche(t: Tentacule) -> void:
	if t.vie <= 0:
		tentacules.erase(t)
		t.remove_from_group("navire")
		_plonger(t)
	_barre()
	if tentacules.is_empty():
		_vaincue()


func _barre() -> void:
	var total := 0
	for t in tentacules:
		total += t.vie
	GameState.chef_change.emit(NOM if active and total > 0 else "", total, VIE_TENTACULE * NOMBRE)


func _plonger(t: Tentacule) -> void:
	Effets.gerbe_eau(get_parent(), t.global_position)
	var a := t.create_tween()
	a.tween_property(t, "position:y", -14.0, 1.3).set_ease(Tween.EASE_IN)
	a.tween_callback(t.queue_free)


func _replier() -> void:
	active = false
	for t in tentacules:
		t.remove_from_group("navire")
		_plonger(t)
	tentacules.clear()
	GameState.chef_change.emit("", 0, 1)


func _vaincue() -> void:
	active = false
	GameState.drapeaux[DRAPEAU] = true
	GameState.chef_change.emit("", 0, 1)
	GameState.afficher_message("%s retourne aux abysses ! Son trésor remonte : 350 or et des perles." % NOM)
	GameState.ajouter_or(350)
	GameState.ajouter_materiau("perle", 4)
	GameState.gagner_xp(120)
	Sensations.arret(self, 0.8, 0.3)
	GameState.sauvegarder(true)
