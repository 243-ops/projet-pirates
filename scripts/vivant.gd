extends SkeletonModifier3D
## Ce qui rend un personnage vivant, ajouté par-dessus l'animation en cours :
## - respiration, corps penché dans la course et dans les virages, cape qui se soulève ;
## - regard : la tête suit une cible (`regarder(noeud)`) ;
## - haut du corps séparé des jambes : `jouer_haut("Lance_Pouvoir")` tire en courant,
##   `tenir_haut("Charge")` garde une pose jusqu'à `lacher_haut()`.
## Au loin, tout s'arrête pour économiser la machine.

const HAUT := ["Abdomen", "Torso", "Chest", "Neck", "Head", "Shoulder.L", "UpperArm.L", "LowerArm.L", "Wrist.L",
	"Shoulder.R", "UpperArm.R", "LowerArm.R", "Wrist.R"]
const DISTANCE_MAX := 28.0

var animations: AnimationPlayer
## Vrai pour ceux qui se déplacent d'eux-mêmes (pas les marins, portés par le bateau).
var mobile := false
## Angle (rad) vers lequel tourner le buste pendant un geste du haut du corps.
var torsion := 0.0

var _os := {}
var _cible: Node3D
var _lacet := 0.0
var _tangage := 0.0
var _clip: Animation
var _pistes := {}
var _temps := 0.0
var _vitesse := 1.0
var _tenu := false
var _poids := 0.0
var _lache := false
var _torsion := 0.0
var _avant := Vector3.INF
var _cap := 0.0
var elan := 0.0
var _virage := 0.0
var _souffle := randf() * TAU
var _controle := randf() * 0.5
## Doigts de la main droite refermés sur ce qu'elle tient : os → rotation, lue dans « Idle_Sword ».
var _doigts := {}
var _tenue_en_main: Node3D


func _ready() -> void:
	var sq := get_skeleton()
	for nom in HAUT:
		_os[nom] = sq.find_bone(nom)


## Pouce rabattu sur les doigts (le modèle féminin le laissait écarté).
const POUCE := {
	"Thumb1.R": Quaternion(-0.138, -0.536, 0.291, 0.780), "Thumb2.R": Quaternion(0.121, 0.010, -0.079, 0.989),
	"Thumb3.R": Quaternion(-0.327, 0.083, -0.306, 0.890),
}


## La main droite se ferme sur l'objet tant qu'il est visible ; null = main libre.
func serrer_le_poing(objet: Node3D) -> void:
	_tenue_en_main = objet
	if objet == null or not _doigts.is_empty() or animations == null or not animations.has_animation("Idle_Sword"):
		return
	var a := animations.get_animation("Idle_Sword")
	var sq: Skeleton3D = get_parent()
	for t in a.get_track_count():
		var os := String(a.track_get_path(t)).get_slice(":", 1)
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and os.ends_with(".R") and os.substr(0, 4) in ["Inde", "Midd", "Ring", "Pink", "Thum"]:
			_doigts[sq.find_bone(os)] = a.rotation_track_interpolate(t, 0.0)
	for os in POUCE:
		if sq.find_bone(os) >= 0:
			_doigts[sq.find_bone(os)] = POUCE[os].normalized()


func regarder(noeud: Node3D) -> void:
	_cible = noeud


## Joue un mouvement une fois sur le haut du corps ; les jambes continuent.
func jouer_haut(nom: String, vitesse := 1.0) -> void:
	_lancer(nom, vitesse, false)


func tenir_haut(nom: String, vitesse := 1.0) -> void:
	if _tenu and _clip == animations.get_animation(nom):
		return
	_lancer(nom, vitesse, true)


func lacher_haut() -> void:
	if _tenu:
		_lache = true


func geste_en_cours() -> bool:
	return _clip != null and not _lache


func _lancer(nom: String, vitesse: float, tenu: bool) -> void:
	if animations == null or not animations.has_animation(nom):
		return
	_clip = animations.get_animation(nom)
	_temps = 0.0
	_vitesse = vitesse
	_tenu = tenu
	_lache = false
	_pistes = {}
	for t in _clip.get_track_count():
		var os := String(_clip.track_get_path(t)).get_slice(":", 1)
		if _os.has(os) and _clip.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			_pistes[os] = t


func _process(delta: float) -> void:
	_controle -= delta
	if _controle > 0.0:
		return
	_controle = 0.5
	var camera := get_viewport().get_camera_3d()
	active = camera == null or camera.global_position.distance_to(get_skeleton().global_position) < DISTANCE_MAX


func _process_modification_with_delta(delta: float) -> void:
	var sq := get_skeleton()
	if sq == null or _os.is_empty():
		return
	_mesurer(sq, delta)
	_haut_du_corps(sq, delta)
	# Respiration : le buste monte à peine, les épaules suivent.
	_souffle += delta * (1.7 + elan * 0.25)
	var s := sin(_souffle) * (1.0 + minf(elan * 0.06, 0.6))
	_tourner(sq, "Chest", Vector3(-0.022 * s, 0, 0))
	_tourner(sq, "Shoulder.L", Vector3(0, 0, 0.03 * s))
	_tourner(sq, "Shoulder.R", Vector3(0, 0, -0.03 * s))
	if mobile and elan > 0.3:
		var avant := clampf(elan / 10.0, 0.0, 1.0) * 0.11
		for os in ["Abdomen", "Torso"]:
			_tourner(sq, os, Vector3(avant * 0.5, 0, _virage * 0.5))
		_tourner(sq, "Head", Vector3(-avant * 0.7, 0, -_virage * 0.6))
	_regard(sq, delta)
	_cape(sq)
	if is_instance_valid(_tenue_en_main) and _tenue_en_main.visible:
		for i in _doigts:
			sq.set_bone_pose_rotation(i, _doigts[i])


## Vitesse et virage mesurés sur le personnage lui-même.
func _mesurer(sq: Skeleton3D, delta: float) -> void:
	var ici := sq.global_position
	var cap := sq.global_rotation.y
	if _avant == Vector3.INF or delta <= 0.0 or ici.distance_to(_avant) > 3.0:
		_avant = ici
		_cap = cap
		return
	var v := Vector2(ici.x - _avant.x, ici.z - _avant.z).length() / delta if mobile else 0.0
	var tour := angle_difference(_cap, cap) / delta
	elan = lerpf(elan, minf(v, 14.0), 1.0 - exp(-8.0 * delta))
	_virage = lerpf(_virage, clampf(-tour * elan * 0.008, -0.26, 0.26), 1.0 - exp(-7.0 * delta))
	_avant = ici
	_cap = cap


func _haut_du_corps(sq: Skeleton3D, delta: float) -> void:
	if _clip:
		_temps += delta * _vitesse
		if _tenu:
			_temps = fposmod(_temps, _clip.length)
		elif _temps >= _clip.length - 0.12:
			_lache = true
		_poids = move_toward(_poids, 0.0 if _lache else 1.0, delta * (7.0 if _lache else 22.0))
		for os in _pistes:
			var i: int = _os[os]
			var q := _clip.rotation_track_interpolate(_pistes[os], minf(_temps, _clip.length))
			sq.set_bone_pose_rotation(i, sq.get_bone_pose_rotation(i).slerp(q, _poids))
		if _lache and _poids <= 0.0:
			_clip = null
			_tenu = false
	_torsion = lerpf(_torsion, clampf(torsion, -1.3, 1.3) if _clip and not _lache else 0.0, 1.0 - exp(-18.0 * delta))
	if absf(_torsion) > 0.01:
		for os in ["Abdomen", "Torso", "Chest"]:
			_tourner(sq, os, Vector3(0, _torsion / 3.0, 0))


func _autour(sq: Skeleton3D, i: int, angles: Vector3) -> Quaternion:
	var pere := sq.get_bone_parent(i)
	var g := sq.get_bone_global_pose(pere).basis.get_rotation_quaternion()
	return g.inverse() * Quaternion.from_euler(angles) * g


## Tourne un os autour des axes du personnage (pas ceux de l'os).
func _tourner(sq: Skeleton3D, os: String, angles: Vector3) -> void:
	var i: int = _os.get(os, -1)
	if i < 0:
		return
	sq.set_bone_pose_rotation(i, _autour(sq, i, angles) * sq.get_bone_pose_rotation(i))


func _regard(sq: Skeleton3D, delta: float) -> void:
	var lacet := 0.0
	var tangage := 0.0
	if is_instance_valid(_cible) and _cible.is_inside_tree():
		var tete := sq.global_transform * sq.get_bone_global_pose(_os["Head"]).origin
		var vers := sq.global_basis.inverse() * (_cible.global_position + Vector3.UP * 1.55 - tete)
		var a := atan2(vers.x, vers.z)
		# Trop de côté ou derrière : on ne se tord pas le cou.
		if absf(a) < 1.7:
			lacet = clampf(a, -1.05, 1.05)
			tangage = clampf(-atan2(vers.y, Vector2(vers.x, vers.z).length()), -0.5, 0.5)
	var k := 1.0 - exp(-5.0 * delta)
	_lacet = lerpf(_lacet, lacet, k)
	_tangage = lerpf(_tangage, tangage, k)
	if absf(_lacet) + absf(_tangage) < 0.01:
		return
	_tourner(sq, "Chest", Vector3(0, _lacet * 0.15, 0))
	_tourner(sq, "Neck", Vector3(_tangage * 0.4, _lacet * 0.3, 0))
	_tourner(sq, "Head", Vector3(_tangage * 0.6, _lacet * 0.55, 0))


func _cape(sq: Skeleton3D) -> void:
	var attache := sq.get_node_or_null("Habit_Chest")
	if attache == null:
		return
	for m in attache.get_children():
		if m.has_meta("cape"):
			m.set_instance_shader_parameter(&"elan", clampf(elan / 10.0, 0.0, 1.0))
			m.set_instance_shader_parameter(&"virage", _virage)
