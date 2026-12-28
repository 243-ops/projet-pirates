extends Node3D
## Affiche un personnage KayKit (fichier .glb) ou Quaternius modulaire (.gltf) et joue ses animations.
## Les noms d'animations KayKit sont traduits pour les modèles Quaternius (voir ALIAS).
## Quaternius : toutes les tenues partagent le même squelette, on peut donc changer
## le buste, les jambes, les pieds ou la tête séparément (voir porter()).
## Sert au joueur, aux ennemis et aux habitants.

signal animation_terminee(nom: String)

const EN_BOUCLE := [
	"Idle", "Unarmed_Idle", "2H_Melee_Idle", "Walking_A", "Walking_B", "Walking_C",
	"Running_A", "Running_B", "Jump_Idle", "Sit_Floor_Idle", "Sit_Chair_Idle",
	"Blocking", "Spellcasting", "Lie_Idle", "Run", "Walk", "Idle_Sword", "Idle_Neutral",
]
## Animation KayKit → animation Quaternius (Ultimate Modular Men/Women).
const ALIAS := {
	"Running_A": "Run", "Running_B": "Run", "Walking_A": "Walk", "Walking_B": "Walk", "Walking_C": "Walk",
	"Jump_Idle": "Saut_Chute", "Unarmed_Idle": "Idle", "2H_Melee_Idle": "Idle_Sword", "Blocking": "Garde_Haute",
	"Spellcast_Shoot": "Lance_Pouvoir", "Spellcasting": "Charge", "Hit_A": "HitRecieve", "Hit_B": "HitRecieve_2",
	"Death_A": "Death", "Death_B": "Death", "Cheer": "Victoire", "Dodge_Forward": "Roll", "Interact": "Interact",
	"Unarmed_Melee_Attack_Punch_A": "Punch_Left", "Unarmed_Melee_Attack_Punch_B": "Punch_Right",
	"Sit_Floor_Idle": "Assis_Sol", "Sit_Chair_Idle": "Assis", "Lie_Idle": "Death",
}
## Parties échangeables d'un modèle Quaternius (« Legs » s'appelle parfois « Pants »).
const PARTIES := ["Body", "Legs", "Feet", "Head"]

@export var scene_modele: PackedScene
@export var echelle := 0.85
## Accessoires tenus en main à garder visibles (ex. « 1H_Axe »).
@export var accessoires_visibles: PackedStringArray = []
## Parties du personnage à cacher (ex. « Mage_Hat »).
@export var parties_cachees: PackedStringArray = []
@export var teinte := Color.WHITE
## Tenue Quaternius « pack/Base[,Jambes,Pieds,Tête] » (ex. « hommes/Beach,Adventurer »).
## Remplace automatiquement les anciens modèles KayKit (voir KAYKIT_VERS_TENUES).
@export var tenue := ""

const DOSSIER_QUATERNIUS := "res://assets/quaternius/"
const DOSSIER_ARMES := "res://assets/quaternius/pirate-kit/"
## Ancien modèle KayKit → tenues possibles (choisie selon le chemin du nœud).
const KAYKIT_VERS_TENUES := {
	"Knight": ["hommes/Adventurer", "hommes/Farmer,Adventurer", "hommes/Casual_2,Farmer,Farmer"],
	"Mage": ["femmes/Medieval", "femmes/Casual", "femmes/Adventurer", "femmes/Formal,Medieval,Medieval"],
	"Rogue": ["hommes/Beach,Farmer,Farmer", "femmes/Adventurer", "hommes/Casual_2,Adventurer,Adventurer"],
	"Barbarian": ["hommes/Beach,Adventurer,Adventurer", "hommes/Farmer,Adventurer,Adventurer,Adventurer",
		"hommes/Adventurer,Beach,Farmer", "hommes/Beach,Farmer,Farmer,Adventurer"],
}
## Accessoire KayKit tenu en main → arme du pack pirate.
## Les personnages du Pirate Kit (squelettes, hommes-requins…) ont d'autres noms d'animations.
const ALIAS_PIRATE := {"Sword_Slash": "Sword", "HitRecieve": "HitReact", "HitRecieve_2": "HitReact", "Idle_Sword": "Idle",
	"Idle_Neutral": "Idle", "Idle_Gun_Pointing": "Idle", "Gun_Shoot": "Punch", "Punch_Right": "Punch", "Punch_Left": "Punch",
	"Kick_Right": "Punch", "Kick_Left": "Punch", "Roll": "Duck",
	"Hache_Haute": "Sword", "Sabre_1": "Sword", "Sabre_2": "Sword", "Sabre_3": "Sword", "Victoire": "Wave", "Lance_Pouvoir": "Punch"}
const ARMES_KAYKIT := {"1H_Axe": "Weapon_Axe", "2H_Axe": "Weapon_DoubleAxe", "1H_Sword": "Weapon_Cutlass",
	"2H_Sword": "Weapon_Sword_2", "Dagger": "Weapon_Dagger", "1H_Crossbow": "Weapon_Pistol"}

var modele: Node3D
var animations: AnimationPlayer
var squelette: Skeleton3D
var animation_actuelle := ""
## Respiration, regard, gestes du haut du corps (scripts/vivant.gd) ; null pour les autres modèles.
var vivant: SkeletonModifier3D
## Vrai pour un modèle Quaternius modulaire (os « Hips »), faux pour KayKit.
var modulaire := false
## Vrai pour un personnage du Pirate Kit Quaternius.
var kit_pirate := false
var _lueur: Tween
var _matiere_lueur: StandardMaterial3D
static var _cache: Dictionary = {}


func _ready() -> void:
	if scene_modele and modele == null:
		charger(scene_modele)


func charger(scene: PackedScene) -> void:
	var parties_tenue: PackedStringArray = []
	var arme := ""
	if tenue != "" or scene.resource_path.begins_with("res://assets/personnages/"):
		var t := tenue
		if t == "":
			var possibles: Array = KAYKIT_VERS_TENUES.get(scene.resource_path.get_file().get_basename(), ["hommes/Farmer"])
			var h: int = str(get_path()).hash() if is_inside_tree() else randi()
			t = possibles[absi(h) % possibles.size()]
		var dossier := DOSSIER_QUATERNIUS + t.get_slice("/", 0) + "-modulaires/"
		parties_tenue = t.get_slice("/", 1).split(",")
		for i in parties_tenue.size():
			parties_tenue[i] = dossier + parties_tenue[i].strip_edges() + ".gltf"
		scene = load(parties_tenue[0])
		for a in accessoires_visibles:
			arme = ARMES_KAYKIT.get(a, arme)
	scene_modele = scene
	modele = scene.instantiate()
	preload("res://scripts/matieres.gd").personnage(modele)
	modele.scale = Vector3.ONE * echelle
	modele.rotation.y = PI  # les modèles regardent vers +Z, Godot avance vers -Z
	add_child(modele)
	animations = modele.find_child("AnimationPlayer", true, false)
	squelette = modele.find_child("Skeleton3D", true, false)
	kit_pirate = scene.resource_path.contains("pirate-kit/Characters_")
	modulaire = squelette != null and squelette.find_bone("Hips") >= 0
	if modulaire:
		# Les modèles Quaternius sont déjà à taille humaine (1,85 m).
		modele.scale = Vector3.ONE * echelle / 0.85
	if animations and modulaire and not kit_pirate:
		preload("res://scripts/animations_pirate.gd").ajouter(animations, squelette)
		vivant = preload("res://scripts/vivant.gd").new()
		vivant.name = "Vivant"
		vivant.animations = animations
		squelette.add_child(vivant)
	else:
		vivant = null
	if animations:
		for nom in EN_BOUCLE:
			if animations.has_animation(nom):
				animations.get_animation(nom).loop_mode = Animation.LOOP_LINEAR
		animations.animation_finished.connect(func(nom): animation_terminee.emit(String(nom)))
	_trier_accessoires()
	for i in range(1, parties_tenue.size()):
		if parties_tenue[i].get_file() != ".gltf":
			porter(["Body", "Legs", "Feet", "Head"][i], load(parties_tenue[i]))
	if modulaire:
		_completer_jambes()
	if arme != "":
		tenir(load(DOSSIER_ARMES + arme + ".gltf"), 1.0 if arme == "Weapon_DoubleAxe" else 0.8)
	if teinte != Color.WHITE:
		teindre(teinte)
	jouer("Idle")


func _traduire(nom: String) -> String:
	if animations and not animations.has_animation(nom):
		nom = ALIAS.get(nom, nom)
		if kit_pirate:
			# Un mouvement inconnu du Pirate Kit (pose tenue, assis…) devient l'attente.
			nom = ALIAS_PIRATE.get(nom, nom if animations.has_animation(nom) else "Idle")
		if animations.has_animation(nom):
			return nom
		if nom.contains("Melee_Attack") or nom.contains("Slice") or nom.contains("Chop") or nom.contains("Stab"):
			return "Sword" if kit_pirate else "Sword_Slash"
	return nom


func jouer(nom: String, vitesse := 1.0, fondu := 0.2) -> void:
	nom = _traduire(nom)
	if animations == null or not animations.has_animation(nom):
		return
	if nom == animation_actuelle and animations.is_playing():
		animations.speed_scale = vitesse
		return
	animations.play(nom, fondu)
	animations.speed_scale = vitesse
	animation_actuelle = nom


## Joue une animation une seule fois, même si c'est déjà celle en cours.
func jouer_action(nom: String, vitesse := 1.0, fondu := 0.1) -> void:
	nom = _traduire(nom)
	if animations == null or not animations.has_animation(nom):
		return
	animations.play(nom, fondu)
	animations.speed_scale = vitesse
	animations.seek(0.0, true)
	animation_actuelle = nom


## Remplace tout le personnage par un autre modèle.
func changer_apparence(scene: PackedScene) -> void:
	if modele:
		remove_child(modele)
		modele.queue_free()
	animation_actuelle = ""
	tenue = ""
	charger(scene)


## Remplace tout le personnage par une tenue Quaternius « hommes/King,Farmer… » (voir `tenue`).
func changer_tenue(nouvelle: String) -> void:
	if modele:
		remove_child(modele)
		modele.queue_free()
	animation_actuelle = ""
	tenue = nouvelle
	accessoires_visibles = PackedStringArray()
	teinte = Color.WHITE
	charger(scene_modele)


## Le personnage devient blanc un instant (coup reçu).
func eclairer(couleur := Color(1, 1, 1), duree := 0.16) -> void:
	if modele == null:
		return
	if _matiere_lueur == null:
		_matiere_lueur = StandardMaterial3D.new()
		_matiere_lueur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_matiere_lueur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var parties := modele.find_children("*", "MeshInstance3D", true, false)
	for m in parties:
		m.material_overlay = _matiere_lueur
	if _lueur:
		_lueur.kill()
	_matiere_lueur.albedo_color = Color(couleur, 0.75)
	_lueur = create_tween()
	_lueur.tween_property(_matiere_lueur, "albedo_color:a", 0.0, duree)
	_lueur.tween_callback(func():
		for m in parties:
			if is_instance_valid(m):
				m.material_overlay = null)


func teindre(couleur: Color) -> void:
	teinte = couleur
	if modulaire:
		_teindre_buste(couleur)
		return
	for maillage in _parties_du_corps():
		var matiere: Material = maillage.mesh.surface_get_material(0)
		if matiere is StandardMaterial3D:
			var copie: StandardMaterial3D = matiere.duplicate()
			copie.albedo_color = couleur
			maillage.material_override = copie


## Pose un chapeau de pirate sur la tête du personnage.
func ajouter_chapeau(couleur := Color(0.1, 0.07, 0.05)) -> void:
	if squelette == null:
		return
	var nom_os := "Head" if modulaire else "head"
	var os_tete := squelette.find_bone(nom_os)
	if os_tete < 0:
		return
	var k := 0.36 if modulaire else 1.0
	var haut_tete := 2.15
	for maillage in _parties_du_corps():
		if maillage.name.ends_with("_Head"):
			var boite: AABB = maillage.get_aabb()
			haut_tete = boite.position.y + boite.size.y
	retirer_chapeau()
	var attache := BoneAttachment3D.new()
	attache.name = "Chapeau"
	attache.bone_name = nom_os
	squelette.add_child(attache)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	var bord := MeshInstance3D.new()
	var maillage_bord := CylinderMesh.new()
	maillage_bord.top_radius = 0.7
	maillage_bord.bottom_radius = 0.72
	maillage_bord.height = 0.06
	bord.mesh = maillage_bord
	bord.material_override = matiere
	bord.position.y = haut_tete - squelette.get_bone_global_rest(os_tete).origin.y - 0.2 * k
	bord.scale = Vector3.ONE * k
	attache.add_child(bord)
	var calotte := MeshInstance3D.new()
	var maillage_calotte := CylinderMesh.new()
	maillage_calotte.top_radius = 0.36
	maillage_calotte.bottom_radius = 0.44
	maillage_calotte.height = 0.4
	calotte.mesh = maillage_calotte
	calotte.material_override = matiere
	calotte.position.y = 0.2
	bord.add_child(calotte)


func retirer_chapeau() -> void:
	if squelette and squelette.has_node("Chapeau"):
		var ancien := squelette.get_node("Chapeau")
		squelette.remove_child(ancien)
		ancien.queue_free()


func _trier_accessoires() -> void:
	if kit_pirate:
		return
	if modulaire:
		for maillage in modele.find_children("*", "MeshInstance3D", true, false):
			var nom := String(maillage.name)
			if _partie_de(nom) != "":
				maillage.visible = not parties_cachees.has(nom)
			elif maillage.get_parent() == squelette:
				maillage.visible = accessoires_visibles.has(nom)
		return
	var prefixe := String(modele.name) + "_"
	for maillage in modele.find_children("*", "MeshInstance3D", true, false):
		var nom := String(maillage.name)
		if nom.begins_with(prefixe):
			maillage.visible = not parties_cachees.has(nom)
		else:
			maillage.visible = accessoires_visibles.has(nom)


func _parties_du_corps() -> Array:
	if modulaire:
		return squelette.get_children().filter(func(n): return n is MeshInstance3D and _partie_de(String(n.name)) != "")
	var resultat := []
	var prefixe := String(modele.name) + "_"
	for maillage in modele.find_children("*", "MeshInstance3D", true, false):
		if String(maillage.name).begins_with(prefixe):
			resultat.append(maillage)
	return resultat


## « Farmer_Pants » → « Legs », « King_Body » → « Body », sinon "".
static func _partie_de(nom: String) -> String:
	var fin := nom.get_slice("_", nom.get_slice_count("_") - 1)
	if fin == "Pants":
		return "Legs"
	return fin if fin in PARTIES else ""


## Quaternius : remplace une partie (« Body », « Legs », « Feet », « Head ») par celle
## d'une autre tenue du même pack (même squelette).
func porter(partie: String, scene: PackedScene) -> void:
	if not modulaire or scene == null:
		return
	for ancien in squelette.get_children():
		if ancien is MeshInstance3D and ancien.name != &"Nu_Legs" and _partie_de(String(ancien.name)) == partie:
			if ancien.scene_file_path == "" and ancien.has_meta("source") and ancien.get_meta("source") == scene.resource_path:
				return
			squelette.remove_child(ancien)
			ancien.queue_free()
	var source: Node = scene.instantiate()
	preload("res://scripts/matieres.gd").personnage(source)
	for m in source.find_children("*", "MeshInstance3D", true, false):
		if _partie_de(String(m.name)) == partie:
			m.get_parent().remove_child(m)
			m.owner = null
			m.set_meta("source", scene.resource_path)
			squelette.add_child(m)
			m.skeleton = NodePath("..")
	source.free()
	if partie in ["Legs", "Feet"]:
		_completer_jambes()
	if teinte != Color.WHITE and partie == "Body":
		_teindre_buste(teinte)


## Teinte les vêtements du buste (pas la peau) : la couleur multiplie celle du tissu.
func _teindre_buste(couleur: Color) -> void:
	for maillage in _parties_du_corps():
		if _partie_de(String(maillage.name)) != "Body":
			continue
		for i in maillage.mesh.get_surface_count():
			var matiere := maillage.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null or matiere.resource_name.to_lower().contains("skin"):
				continue
			var copie: StandardMaterial3D = matiere.duplicate()
			copie.albedo_color = matiere.albedo_color * couleur.lightened(0.25)
			maillage.set_surface_override_material(i, copie)


## Comment chaque arme se tient : « prise » = hauteur du poing sur le manche (unités du modèle),
## « incline » = degrés vers le prolongement du bras, « tourne » = lame retournée (garde du côté des doigts).
const PRISES := {
	"Weapon_Cutlass": {"tourne": true, "prise": 0.02}, "Weapon_Dagger": {"prise": 0.0},
	"Weapon_Sword_1": {"prise": 0.0}, "Weapon_Sword_2": {"prise": 0.0},
	"Weapon_Axe": {"prise": -0.1}, "Weapon_DoubleAxe": {"prise": -0.1},
	"Weapon_Pistol": {"prise": -0.08, "incline": 0.0},
}
## Creux de la main droite, dans les axes du poignet (Y = doigts, -X = pouce, -Z = paume).
const PAUME := Vector3(0.0, 0.112, -0.022)


## Quaternius : met un objet (arme) dans la main droite ; null pour l'enlever.
func tenir(scene: PackedScene, longueur := 0.8) -> void:
	if not modulaire or squelette == null:
		return
	if scene == null:
		_lacher()
		return
	tenir_objet(scene.instantiate(), longueur, PRISES.get(scene.resource_path.get_file().get_basename(), {}))


func _lacher() -> void:
	if squelette.has_node("MainDroite"):
		var ancien := squelette.get_node("MainDroite")
		squelette.remove_child(ancien)
		ancien.queue_free()
	if vivant:
		vivant.serrer_le_poing(null)


## Comme tenir(), avec un objet déjà construit (ex. bâton fait en code) : le manche suit +Y, le bout qui
## frappe est en haut, l'origine est l'endroit où on le serre (sauf « prise », voir PRISES).
func tenir_objet(objet: Node3D, longueur := 0.8, reglage := {}) -> void:
	if not modulaire or squelette == null:
		return
	_lacher()
	var attache := BoneAttachment3D.new()
	attache.name = "MainDroite"
	attache.bone_name = "Wrist.R"
	squelette.add_child(attache)
	attache.add_child(objet)
	var boite := AABB()
	var premier := true
	for mi in objet.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		boite = b if premier else boite.merge(b)
		premier = false
	var taille: float = max(boite.size.x, max(boite.size.y, boite.size.z))
	var k := longueur / taille / modele.scale.x if taille > 0.0 else 1.0
	# Le manche traverse la paume : il sort du côté du pouce, un peu vers l'avant du bras.
	var b := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
	if reglage.get("tourne", false):
		b = b * Basis(Vector3.UP, PI)
	b = Basis(Vector3(0, 0, 1), -deg_to_rad(reglage.get("incline", 32.0))) * b
	objet.transform = Transform3D(b.scaled(Vector3.ONE * k), PAUME - b.y * float(reglage.get("prise", 0.0)) * k)
	if vivant:
		vivant.serrer_le_poing(attache)


# --- Mollets ----------------------------------------------------------------------

## Tenue du même pack dont le pantalon montre des jambes nues : sert à combler un pantalon trop court.
const JAMBES_NUES := {"hommes": "Casual_Hoodie", "femmes": "Formal"}
static var _bords := {}
static var _mollets := {}


## Bas et haut d'une partie du corps au repos (m).
static func _etendue(m: MeshInstance3D) -> Vector2:
	var cle := m.mesh.get_rid()
	if not _bords.has(cle):
		var r := Vector2(INF, -INF)
		for i in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				r = Vector2(minf(r.x, v.y), maxf(r.y, v.y))
		_bords[cle] = r
	return _bords[cle]


## Si le pantalon s'arrête au-dessus des chaussures, on ajoute la peau des mollets entre les deux.
func _completer_jambes() -> void:
	var bas := INF
	var haut := -INF
	var ancien: Node = null
	for m in _parties_du_corps():
		if m.name == &"Nu_Legs":
			ancien = m
		elif _partie_de(String(m.name)) == "Legs":
			bas = minf(bas, _etendue(m).x)
		elif _partie_de(String(m.name)) == "Feet":
			haut = maxf(haut, _etendue(m).y)
	if ancien:
		squelette.remove_child(ancien)
		ancien.queue_free()
	if bas == INF or haut == -INF or bas < haut - 0.005:
		return
	var pack := "femmes" if String(scene_modele.resource_path).contains("femmes-") else "hommes"
	var cle := "%s/%.2f" % [pack, bas]
	if not _mollets.has(cle):
		_mollets[cle] = _couper_mollets(pack, bas + 0.05)
	var mi := MeshInstance3D.new()
	mi.name = "Nu_Legs"
	mi.mesh = _mollets[cle][0]
	mi.skin = _mollets[cle][1]
	squelette.add_child(mi)
	mi.skeleton = NodePath("..")


## La peau des jambes nues, coupée au-dessus de « limite » (m).
static func _couper_mollets(pack: String, limite: float) -> Array:
	var source: Node = load(DOSSIER_QUATERNIUS + pack + "-modulaires/" + JAMBES_NUES[pack] + ".gltf").instantiate()
	preload("res://scripts/matieres.gd").personnage(source)
	var maille := ArrayMesh.new()
	var peau: Skin
	for m in source.find_children("*", "MeshInstance3D", true, false):
		if _partie_de(String(m.name)) != "Legs":
			continue
		peau = m.skin
		for i in m.mesh.get_surface_count():
			var matiere: Material = m.mesh.surface_get_material(i)
			if matiere == null or not matiere.resource_name.begins_with("Skin"):
				continue
			var t: Array = m.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			var garde := PackedInt32Array()
			var index: PackedInt32Array = t[Mesh.ARRAY_INDEX]
			for k in range(0, index.size(), 3):
				if minf(points[index[k]].y, minf(points[index[k + 1]].y, points[index[k + 2]].y)) < limite:
					garde.append_array([index[k], index[k + 1], index[k + 2]])
			if garde.is_empty():
				continue
			t[Mesh.ARRAY_INDEX] = garde
			maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
			maille.surface_set_material(maille.get_surface_count() - 1, matiere)
	source.free()
	return [maille, peau]
