extends Node3D
## Les lieux de chaque île : hameaux, camps, forts, épaves, habitants, coffres et stèles.
## Chaque lieu est placé par un angle (en degrés, 0 = côté où l'on accoste, vers le centre du
## monde) et une distance au centre de l'île. Dans un lieu, +Z regarde le centre de l'île.
## Un élément = [modèle ou genre, x, z, taille, rotation en degrés] :
## - modèle : « q: » Quaternius pirate, « k: » Kenney pirate, « n: » Kenney nature, « m: » MegaKit ;
##   taille > 0 = hauteur, < 0 = longueur au sol ;
## - genre : « feu », « lampe » (la taille est la hauteur), « etal », « lave », « champignon ».
## Tout est posé sur le sol par un rayon, une fois les collisions prêtes.

const ModeleImporte = preload("res://scripts/modele_importe.gd")
const Epreuve = preload("res://scenes/world/epreuve.gd")
const Effets = preload("res://scripts/effets.gd")
const Champignon = preload("res://scripts/champignon.gd")
const PNJ_SCENE = "res://scenes/pnj/pnj.tscn"
const COFFRE_SCENE = "res://scenes/items/coffre.tscn"
const DOSSIERS := {"q": ["res://assets/quaternius/pirate-kit/", ".gltf"], "k": ["res://assets/kenney/pirate-kit/", ".glb"],
	"n": ["res://assets/kenney/nature-kit/", ".glb"], "m": ["res://assets/quaternius/nature-megakit/", ".gltf"],
	"v": ["res://assets/quaternius/village-megakit/", ".gltf"]}
## Modèles que l'on traverse (petits ou plats).
const SANS_COLLISION := ["m:Mushroom_Common", "n:lily_large", "n:lily_small", "n:path_wood", "m:RockPath_Round_Wide", "q:Prop_Coins",
	"q:Prop_Skull", "n:mushroom_redGroup", "n:mushroom_tanGroup", "q:Prop_Bucket_Fishes", "q:Prop_CannonBall", "k:flag-pirate-high", "k:flag-pirate"]

const LIEUX := {
	"mycelia": [
		{"angle": 55.0, "r": 28.0, "rayon": 10.0, "elements": [
			["champignon", -5.0, -2.5, 6.0, 25.0], ["champignon", 5.0, -2.5, 5.2, -25.0], ["champignon", 0.5, -6.5, 7.0, 0.0],
			["feu", 0, 1.5, 0.7, 0], ["n:log", -2.2, 1.8, -1.8, 90], ["n:log", 2.2, 1.8, -1.8, 90], ["n:log", 0, 4.0, -1.8, 0],
			["etal", -5.5, 3.5, 2.6, 60], ["n:pot_large", -3.6, 0.2, 0.7, 0], ["n:pot_small", -3.0, -0.4, 0.4, 0], ["q:Prop_Barrel", 3.4, -4.6, 1.1, 0],
			["n:mushroom_redGroup", 6.8, 1.0, 0.9, 0], ["n:mushroom_tanGroup", -7.6, 0.5, 0.9, 40], ["lampe", 3.5, 4.8, 2.6, 0], ["lampe", -3.0, 6.0, 2.6, 0]],
		 "pnj": [{"nom": "Oriane la cueilleuse", "tenue": "femmes/Medieval", "x": 1.4, "z": -0.8, "mission": "morilles_bleues"},
			{"nom": "Tobie", "tenue": "hommes/Farmer", "x": -4.4, "z": 5.0, "rot": 40, "lignes": ["On vit dans les vieux chapeaux creux. L'hiver, ça sent un peu la soupe.", "Ne respire pas trop près de Dame Amanite : ses spores restent par terre, et elles piquent."]}]},
	],
	"escale": [
		{"angle": 0.0, "r": 31.0, "rayon": 6.5, "elements": [
			["etal", -3.6, 0, 2.7, 20], ["etal", 3.6, 0, 2.7, -20], ["lampe", 0, -3.0, 3.2, 0], ["k:crate-bottles", -5.8, 1.5, 0.9, 10], ["q:Prop_Barrel", 5.8, 1.6, 1.1, 0], ["q:Prop_Bucket_Fishes", 1.4, 1.4, 0.6, 0]],
		 "pnj": [{"nom": "Isaure la drapière", "tenue": "femmes/Formal", "x": -3.6, "z": -1.3, "rot": 200, "boutique": "tailleur", "accueil": ["Des étoffes de trois mers, et pas un accroc !"]},
			{"nom": "Gontran l'affûteur", "tenue": "hommes/Worker", "x": 3.6, "z": -1.3, "rot": 160, "boutique": "forge", "accueil": ["Lame émoussée, pirate enterré. Regarde-moi ça."]},
			{"nom": "Nacre la bijoutière", "tenue": "femmes/Suit", "x": 0.0, "z": -4.2, "rot": 180, "boutique": "bijouterie", "accueil": ["Perles du large, or des trois mers. Approche, ça ne mord pas."]},
			{"nom": "Une voyageuse", "tenue": "femmes/Adventurer", "x": 0, "z": 4.0, "marche": [[0, 0], [9, 2], [3, 9]], "lignes": ["J'ai vu une stèle au bord du quai, avec des cristaux éteints. Les anciens y gravaient leurs secrets."]}]},
		{"angle": 180.0, "r": 31.0, "rayon": 6.5, "elements": [
			["k:boat-row-large", 0, 0, -4.5, 20], ["k:boat-row-small", -4.0, 1.0, -3.2, -30], ["q:Prop_Anchor", 3.6, -1.5, -2.2, 30], ["lampe", 2.6, 3.0, 3.2, 0], ["q:Prop_Bucket_Fishes", 1.5, 2.6, 0.6, 0], ["k:tool-paddle", -1.8, 2.0, 1.7, 70]],
		 "pnj": [{"nom": "Maël le calfat", "tenue": "hommes/Casual_2", "x": 1.9, "z": 1.2, "rot": 140, "lignes": ["Une coque, ça se soigne avant de prendre l'eau. Après, c'est du bois flotté.", "Dans la Mer de Givre, la glace serre les navires comme une noix."]},
			{"nom": "Un matelot", "tenue": "hommes/Beach", "x": -3.0, "z": 4.0, "marche": [[0, 0], [8, 3], [-4, 8]], "lignes": ["Trois mers en deux mois. J'ai les jambes qui tanguent encore."]}]},
	],
	"marais": [
		{"angle": 60.0, "r": 27.0, "rayon": 9.0, "elements": [
			["k:structure-platform", -3.0, -3.0, 2.2, 0], ["q:Environment_House2", 2.6, -4.0, 5.0, 0], ["n:canoe", 5.6, 2.4, -3.4, 35], ["n:canoe_paddle", 4.0, 3.4, -1.4, 80],
			["feu", -1.0, 1.4, 0.7, 0], ["lampe", -4.5, 3.0, 3.0, 0], ["lampe", 1.8, 4.8, 3.0, 0], ["lampe", 6.0, -1.5, 3.0, 0], ["lampe", -6.0, -0.5, 3.0, 0],
			["n:pot_large", 0.0, -1.8, 0.8, 0], ["n:log_stack", -5.0, 0.8, 0.9, 70], ["n:lily_large", 7.5, 4.0, 0.2, 0]],
		 "pnj": [{"nom": "Firmin l'allumeur", "tenue": "hommes/Casual_Hoodie", "x": -2.4, "z": 2.6, "rot": 150, "mission": "fioles_huile"}]},
		{"angle": 210.0, "r": 27.0, "rayon": 7.5, "elements": [
			["q:Environment_LargeBones", 0, 0, 4.5, 20], ["q:Environment_Dock_Broken", -4.0, -4.0, -5.0, 15], ["q:Environment_Skulls", 3.2, 2.0, 1.0, 0], ["m:DeadTree_3", 4.6, -3.0, 6.0, 0], ["lampe", -3.0, 3.4, 2.6, 0]],
		 "coffre": [0.0, 3.0, 220]},
	],
	"braisebec": [
		{"angle": 48.0, "r": 36.5, "rayon": 8.5, "elements": [
			["k:castle-gate", 0, 3.2, 4.0, 0], ["k:castle-wall", -3.4, 3.2, 4.0, 0], ["k:castle-wall", 3.4, 3.2, 4.0, 0], ["k:castle-wall", -5.7, 3.2, 4.0, 0], ["k:castle-wall", 5.7, 3.2, 4.0, 0], ["k:tower-complete-small", -7.6, 0.6, 7.0, 0],
			["q:Environment_Sawmill", 3.2, -2.2, -4.0, 180], ["feu", -1.6, -0.6, 0.9, 0], ["k:cannon-mobile", 6.0, 0.6, 1.2, 90], ["q:Prop_CannonBall", 5.0, 1.6, 0.4, 0],
			["k:flag-pirate-high", 6.2, 3.0, 5.5, 0], ["q:Weapon_DoubleAxe", -3.4, -2.0, 1.4, 30], ["n:log_stack", 0.2, -3.6, 0.9, 0], ["lampe", -2.2, 5.0, 2.8, 0], ["lampe", 2.2, 5.0, 2.8, 0]],
		 "pnj": [{"nom": "Brunehaut l'enclume", "tenue": "femmes/Worker", "x": 0.6, "z": -1.2, "rot": 160, "mission": "lingots_braise"},
			{"nom": "Aldric", "tenue": "hommes/Punk", "x": -3.6, "z": 0.8, "rot": 200, "boutique": "forge", "accueil": ["Trempé dans la lave, refroidi dans la mer. Ça coupe tout."]}]},
		{"angle": 200.0, "r": 36.5, "rayon": 7.0, "elements": [
			["lave", 0, 0, 3.0, 0], ["lave", 4.2, 1.8, 1.6, 0], ["lave", -3.6, 2.2, 1.4, 0], ["q:Environment_Skulls", -2.4, -3.6, 1.2, 0], ["n:statue_columnDamaged", 4.4, -2.6, 3.0, 0], ["n:statue_column", -4.8, -1.8, 3.6, 0]],
		 "coffre": [0.0, -3.6, 300]},
	],
	"givre": [
		{"angle": 50.0, "r": 28.0, "rayon": 8.5, "elements": [
			["n:tent_detailedOpen", -4.0, -2.8, 2.6, 30], ["n:tent_detailedClosed", 0.4, -4.6, 2.6, 0], ["n:tent_smallOpen", 4.6, -2.4, 1.9, -40], ["feu", 0, 1.0, 0.8, 0],
			["n:log", -2.2, 1.4, -1.8, 90], ["n:log", 1.4, 3.0, -1.8, 20], ["n:log_stackLarge", 5.0, 1.8, 1.1, 90], ["k:structure-fence", -5.6, 1.8, 1.2, 80], ["q:Prop_Barrel", 2.8, -4.4, 1.1, 0], ["lampe", 3.4, 4.8, 2.8, 0], ["lampe", -4.6, 4.4, 2.8, 0]],
		 "pnj": [{"nom": "Siv la trappeuse", "tenue": "femmes/Soldier", "x": 1.8, "z": 0.2, "rot": 210, "mission": "vivres_glace"},
			{"nom": "Vieux Torv", "tenue": "hommes/King,Farmer,Farmer,King", "x": -1.8, "z": 0.0, "rot": 140, "lignes": ["Mordgel était un roi, avant. Il a demandé à l'hiver de ne jamais finir. L'hiver a dit oui.", "Quand il lève sa hache, ne reste pas dans l'axe : la glace sort en ligne droite."]}]},
		{"angle": 205.0, "r": 31.0, "rayon": 10.0, "elements": [
			["k:ship-wreck", 0, 0, -13.0, 35], ["q:Prop_Anchor", 6.0, 3.0, -2.2, 50], ["k:crate", 4.6, 5.0, 1.0, 20], ["q:Prop_Barrel", 5.8, 5.4, 1.1, 0], ["lampe", 3.0, 7.0, 2.6, 0]],
		 "coffre": [2.6, 5.6, 320]},
	],
	"coques": [
		{"angle": 60.0, "r": 24.0, "rayon": 8.0, "elements": [
			["n:tent_smallOpen", -3.6, -2.8, 1.9, 30], ["n:tent_smallClosed", 3.4, -3.0, 1.9, -30], ["feu", 0, 0.8, 0.7, 0], ["k:boat-row-large", 5.2, 1.6, -4.0, 70], ["k:crate", -4.8, 1.0, 1.0, 10], ["k:crate-bottles", -4.6, 2.4, 0.9, 40],
			["q:Prop_Anchor", 0.4, -4.8, -2.2, 0], ["lampe", 2.6, 4.2, 2.8, 0], ["lampe", -3.0, 4.6, 2.8, 0]],
		 "pnj": [{"nom": "Octave le récupérateur", "tenue": "hommes/Worker,Adventurer,Adventurer,Farmer", "x": -1.6, "z": 0.4, "rot": 150, "mission": "medaillons_marins"}]},
		{"angle": 205.0, "r": 24.0, "rayon": 8.0, "elements": [
			["q:Environment_LargeBones", 0, -1.0, 5.0, 0], ["q:Environment_Skulls", -4.2, 2.4, 1.2, 0], ["q:Environment_Dock_Broken", 4.6, -4.0, -5.5, -20], ["q:Prop_Cannon", -3.6, -3.6, 1.1, 60], ["k:flag-pirate", 3.8, 2.0, 4.0, 0], ["lampe", 0, 5.0, 2.6, 0]],
		 "coffre": [0.0, 2.6, 260]},
	],
	"recif": [
		{"angle": 130.0, "r": 25.0, "rayon": 5.5, "elements": [
			["k:boat-row-small", 0, 0, -3.2, 30], ["q:Prop_Anchor", 2.8, 1.0, -2.2, 0], ["q:Environment_Skulls", -2.6, 1.8, 0.8, 0]]},
	],
}

## Stèles : île → règle apprise, angle et distance.
const STELES := {
	"depart": ["charge", 180.0, 47.0], "recif": ["chercheuse", 215.0, 22.0], "ilot": ["couronne", 170.0, 5.5],
	"mycelia": ["nappe", 140.0, 29.0], "escale": ["retour", 90.0, 32.0], "marais": ["piege", 135.0, 28.0],
	"braisebec": ["pluie", 125.0, 36.5], "givre": ["eclats", 128.0, 29.0], "coques": ["orbite", 130.0, 24.0],
}

const MISSIONS := {
	"morilles_bleues": {"titre": "Morilles bleues", "nombre": 5, "or": 180, "modele": "n:mushroom_tanTall", "objet": "morille bleue", "taille": 0.7,
		"description": "Une morille au pied bleuté. Quelqu'un la cuisine sûrement.",
		"proposition": ["Oh, un visage neuf ! Tu tombes bien.", "Il me faut %d morilles bleues pour l'antidote du hameau, mais les bandits rôdent.", "Rapporte-les-moi, et tu ne le regretteras pas."],
		"en_cours": ["Il en faut %d. Cherche autour de la colline, elles aiment l'ombre du grand chapeau."], "reussite": ["Quel parfum ! L'antidote sera prêt ce soir."],
		"apres": ["Grâce à toi, plus personne ne tousse ici.", "La stèle, sur la plage, réagit aux pouvoirs lents et larges… enfin, c'est ce que disait ma grand-mère."]},
	"fioles_huile": {"titre": "L'huile des lanternes", "nombre": 4, "or": 220, "modele": "q:Prop_Bottle_1", "objet": "fiole d'huile", "taille": 0.6,
		"description": "Une fiole d'huile de lampe, encore pleine.",
		"proposition": ["Chut… Tu entends ? C'est lui. Le Veilleur.", "Tant que mes lanternes brûlent, il n'approche pas. Mais j'ai perdu %d fioles d'huile dans la vase.", "Tu irais les chercher ? Moi, je garde le feu."],
		"en_cours": ["Encore de l'huile… il m'en faut %d. Vite, la mèche fume."], "reussite": ["De la lumière pour tout l'hiver ! Tiens, c'est mérité."],
		"apres": ["Ses lanternes à lui te suivent. Fais-les passer derrière un arbre, elles s'y écrasent."]},
	"lingots_braise": {"titre": "Lingots de braise", "nombre": 4, "or": 260, "modele": "q:Prop_GoldBag", "objet": "sac de minerai", "taille": 0.6,
		"description": "Un sac de minerai encore tiède.",
		"proposition": ["Henrik était mon maître. Le volcan lui a pris le cœur, et il en a mis un autre à la place.", "J'ai fui avec le minerai, mais j'ai lâché %d sacs dans la pente.", "Ramène-les et je te paie au prix du métal."],
		"en_cours": ["%d sacs, tout autour du cône. Ne traîne pas près de la lave."], "reussite": ["Tout y est. Avec ça, je rallume ma propre forge."],
		"apres": ["Quand Henrik frappe le sol, regarde en l'air : ce qui monte redescend."]},
	"vivres_glace": {"titre": "Vivres sous la neige", "nombre": 4, "or": 260, "modele": "k:crate", "objet": "caisse de vivres", "taille": 0.8,
		"description": "Une caisse de vivres prise dans le givre.",
		"proposition": ["Notre navire est pris dans la glace depuis deux lunes.", "La tempête a dispersé %d caisses de vivres. Sans elles, on ne passera pas la semaine.", "Tu nous aides ?"],
		"en_cours": ["Il manque des caisses : %d en tout, éparpillées dans la neige."], "reussite": ["Du lard ! Des biscuits ! Tu nous sauves la vie."],
		"apres": ["Au printemps, on repart. S'il y a un printemps."]},
	"medaillons_marins": {"titre": "Les médaillons des marins", "nombre": 5, "or": 320, "modele": "q:UI_Gold", "objet": "médaillon de marin", "taille": 0.45,
		"description": "Un médaillon gravé d'un prénom, à moitié effacé.",
		"proposition": ["Je ne pille pas les morts, moi. Je rends leurs affaires aux familles.", "Il reste %d médaillons quelque part entre les coques.", "Trouve-les, et ces marins-là rentreront un peu chez eux."],
		"en_cours": ["%d médaillons. Ils brillent faiblement, la nuit."], "reussite": ["Merci. Vraiment. Je connais cinq portes où l'on attendait ça."],
		"apres": ["L'Amiral, lui, ne veut pas rentrer. Il rejoue sa dernière bordée, encore et encore."]},
}

@export var id := "mycelia"


## Direction (dans l'île) d'un angle donné ; 0 = vers le centre du monde.
static func _direction(ile: String, angle: float) -> Vector2:
	var p: Vector2 = preload("res://scripts/iles.gd").ILES[ile]["position"]
	var base := Vector2(0, 1) if p.length() < 1.0 else -p.normalized()
	return base.rotated(deg_to_rad(angle))


## Zones à laisser libres : Vector3(x, z, rayon) dans le repère de l'île.
static func zones(ile: String) -> Array[Vector3]:
	var resultat: Array[Vector3] = []
	for lieu in LIEUX.get(ile, []):
		var p: Vector2 = _direction(ile, lieu["angle"]) * lieu["r"]
		resultat.append(Vector3(p.x, p.y, lieu["rayon"]))
	if STELES.has(ile):
		var s: Array = STELES[ile]
		var p := _direction(ile, s[1]) * float(s[2])
		resultat.append(Vector3(p.x, p.y, 9.0))
	return resultat


func _ready() -> void:
	if STELES.has(id):
		var s: Array = STELES[id]
		var p := _direction(id, s[1]) * float(s[2])
		var stele := Epreuve.new()
		stele.name = "Stele"
		stele.id_regle = s[0]
		stele.rayon_cristaux = 2.8 if id == "ilot" else 7.5
		stele.position = Vector3(p.x, 0, p.y)
		stele.rotation.y = atan2(-p.x, -p.y)
		add_child(stele)
	for i in 3:
		await get_tree().physics_frame
	# On mesure tous les sols avant de poser quoi que ce soit.
	var a_poser := []
	for lieu in LIEUX.get(id, []):
		var c := _direction(id, lieu["angle"]) * float(lieu["r"])
		var repere := Transform3D(Basis(Vector3.UP, atan2(-c.x, -c.y)), Vector3(c.x, 0, c.y))
		for e in lieu["elements"]:
			a_poser.append([e, _au_sol(repere * Vector3(e[1], 0, e[2])), repere])
		for p in lieu.get("pnj", []):
			a_poser.append([p, _au_sol(repere * Vector3(p["x"], 0, p["z"])), repere])
		if lieu.has("coffre"):
			var k: Array = lieu["coffre"]
			var ou := _au_sol(repere * Vector3(k[0], 0, k[1]))
			# Pas les pieds dans l'eau : on remonte vers le milieu de l'île.
			for i in 8:
				if ou.y > 0.6:
					break
				ou = _au_sol(Vector3(ou.x, 0, ou.z) * 0.96)
			a_poser.append([k, ou, repere])
	for quoi in a_poser:
		var lacet: float = quoi[2].basis.get_euler().y
		if quoi[0] is Dictionary:
			_habitant(quoi[0], quoi[1], lacet, quoi[2])
		elif quoi[0].size() == 3:
			var coffre: Node3D = load(COFFRE_SCENE).instantiate()
			coffre.recompense_or = quoi[0][2]
			coffre.drapeau = "coffre_lieu_" + id
			coffre.position = quoi[1]
			coffre.rotation.y = lacet
			add_child(coffre)
		else:
			_element(quoi[0], quoi[1], lacet)


## Le sol (en repère de l'île) sous un point.
func _au_sol(p: Vector3) -> Vector3:
	var g := to_global(p)
	var requete := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 14.0, g + Vector3.DOWN * 10.0)
	var ignores: Array[RID] = []
	for n in get_tree().get_nodes_in_group("ennemi"):
		if n is CollisionObject3D:
			ignores.append(n.get_rid())
	requete.exclude = ignores
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	return to_local(touche["position"]) if not touche.is_empty() else p


func _element(e: Array, lieu: Vector3, lacet: float) -> void:
	var tourne: float = lacet + deg_to_rad(e[4])
	match e[0]:
		"feu": _feu(lieu, e[3])
		"lampe": _lampe(lieu, e[3])
		"lave": _lave(lieu, e[3])
		"etal": _etal(lieu, e[3], tourne)
		"champignon": _maison_champignon(lieu, e[3], tourne)
		_: _modele(e[0], lieu, e[3], tourne, not SANS_COLLISION.has(e[0]))


static func _chemin(court: String) -> String:
	var d: Array = DOSSIERS[court.get_slice(":", 0)]
	return d[0] + court.get_slice(":", 1) + d[1]


func _modele(court: String, lieu: Vector3, taille: float, tourne: float, collision: bool) -> void:
	var n := Node3D.new()
	n.set_script(ModeleImporte)
	n.par_hauteur = taille > 0.0
	n.longueur = absf(taille)
	n.collision = collision
	n.collision_exacte = true
	n.patine = Color(0.75, 0.68, 0.65) if id == "braisebec" else Color(0.64, 0.7, 0.7)
	n.gris = 0.7
	n.position = lieu
	n.rotation.y = tourne
	n.scene = load(_chemin(court))
	add_child(n)


func _lumiere(lieu: Vector3, couleur: Color, energie: float, portee: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = couleur
	l.light_energy = energie
	l.omni_range = portee
	l.position = lieu
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)


func _maille(forme: Mesh, matiere: Material, t: Transform3D, solide := false) -> void:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.transform = t
	add_child(m)
	if solide:
		m.create_convex_collision()


func _couleur(c: Color, lumiere := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if lumiere > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lumiere
	return m


func _feu(lieu: Vector3, taille: float) -> void:
	_modele("n:campfire_stones", lieu, -2.0 * taille, 0.0, false)
	_modele("n:campfire_logs", lieu, -1.5 * taille, 0.4, false)
	_lumiere(lieu + Vector3.UP * 1.1, Color(1.0, 0.55, 0.2), 2.4, 11.0)
	var f := CPUParticles3D.new()
	f.amount = 22
	f.lifetime = 0.8
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.75
	quad.material = Effets.matiere_particule(true)
	f.mesh = quad
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.22
	f.direction = Vector3.UP
	f.spread = 12.0
	f.gravity = Vector3(0, 1.6, 0)
	f.initial_velocity_min = 0.5
	f.initial_velocity_max = 1.3
	var taille_vie := Curve.new()
	taille_vie.add_point(Vector2(0, 1))
	taille_vie.add_point(Vector2(1, 0))
	f.scale_amount_curve = taille_vie
	var teintes := Gradient.new()
	teintes.set_color(0, Color(1.0, 0.75, 0.3, 0.9))
	teintes.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	f.color_ramp = teintes
	f.position = lieu + Vector3.UP * 0.3
	f.visibility_range_end = 90.0
	add_child(f)


func _lampe(lieu: Vector3, h: float) -> void:
	var bois: Material = load("res://assets/materiaux/bois.tres")
	var poteau := CylinderMesh.new()
	poteau.top_radius = 0.06
	poteau.bottom_radius = 0.1
	poteau.height = h
	_maille(poteau, bois, Transform3D(Basis(), lieu + Vector3.UP * h * 0.5))
	var bras := BoxMesh.new()
	bras.size = Vector3(0.8, 0.07, 0.07)
	_maille(bras, bois, Transform3D(Basis(), lieu + Vector3(0.3, h - 0.1, 0)))
	var verre := CylinderMesh.new()
	verre.top_radius = 0.14
	verre.bottom_radius = 0.17
	verre.height = 0.34
	verre.radial_segments = 6
	_maille(verre, _couleur(Color(1.0, 0.72, 0.35), 3.0), Transform3D(Basis(), lieu + Vector3(0.62, h - 0.42, 0)))
	_lumiere(lieu + Vector3(0.62, h - 0.42, 0), Color(1.0, 0.68, 0.35), 1.2, 8.0)


func _lave(lieu: Vector3, rayon: float) -> void:
	var disque := CylinderMesh.new()
	disque.top_radius = rayon
	disque.bottom_radius = rayon * 1.05
	disque.height = 0.16
	disque.radial_segments = 14
	var m := _couleur(Color(1.0, 0.33, 0.06), 2.2)
	m.emission_texture = preload("res://assets/textures/ecume.png")
	_maille(disque, m, Transform3D(Basis(), lieu + Vector3.UP * 0.05))
	for i in int(rayon * 5.0):
		var a := TAU * i / (rayon * 5.0)
		_modele("m:Rock_Medium_%d" % (1 + i % 3), lieu + Vector3(cos(a), 0, sin(a)) * rayon * 1.05 + Vector3.DOWN * 0.1, 0.5 + 0.25 * (i % 3), a * 5.0, false)
	_lumiere(lieu + Vector3.UP * 1.2, Color(1.0, 0.4, 0.12), 1.6, rayon * 4.0)
	# On se brûle si l'on y marche.
	var zone := Area3D.new()
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = rayon * 0.95
	cylindre.height = 1.0
	forme.shape = cylindre
	zone.add_child(forme)
	zone.position = lieu + Vector3.UP * 0.4
	add_child(zone)
	var minuteur := Timer.new()
	minuteur.wait_time = 0.8
	minuteur.autostart = true
	zone.add_child(minuteur)
	minuteur.timeout.connect(func():
		for corps in zone.get_overlapping_bodies():
			if corps.is_in_group("joueur"):
				corps.subir_degats(8, zone.global_position))


## Un étal : comptoir, quatre poteaux, toile rayée et marchandises.
func _etal(lieu: Vector3, h: float, tourne: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, tourne), lieu)
	var bois: Material = load("res://assets/materiaux/bois.tres")
	var teinte := Color.from_hsv(fposmod(lieu.x * 0.13 + lieu.z * 0.07, 1.0), 0.6, 0.75)
	var comptoir := BoxMesh.new()
	comptoir.size = Vector3(2.6, 0.95, 0.8)
	_maille(comptoir, bois, t * Transform3D(Basis(), Vector3(0, 0.47, 0.5)), true)
	var poteau := BoxMesh.new()
	poteau.size = Vector3(0.1, h, 0.1)
	for x in [-1.35, 1.35]:
		for z in [-0.9, 0.95]:
			_maille(poteau, bois, t * Transform3D(Basis(), Vector3(x, h * 0.5, z)))
	var bande := BoxMesh.new()
	bande.size = Vector3(0.5, 0.05, 2.5)
	for i in 6:
		_maille(bande, _couleur(teinte if i % 2 == 0 else Color(0.93, 0.89, 0.8)),
			t * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(-1.25 + 0.5 * i, h, 0.05)))
	var article := SphereMesh.new()
	article.radius = 0.12
	article.height = 0.22
	article.radial_segments = 8
	article.rings = 4
	for i in 12:
		_maille(article, _couleur(Color.from_hsv(fposmod(0.02 + 0.09 * (i / 4), 1.0), 0.75, 0.85)),
			t * Transform3D(Basis(), Vector3(-1.05 + 0.19 * i, 1.04, 0.38 + 0.22 * (i % 2))))


## Une maison creusée dans un champignon géant : pied, porte ronde, fenêtres allumées, chapeau.
func _maison_champignon(lieu: Vector3, h: float, tourne: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, tourne), lieu)
	var r := h * 0.27
	var pied := CylinderMesh.new()
	pied.top_radius = r * 0.8
	pied.bottom_radius = r * 1.1
	pied.height = h * 0.65
	pied.radial_segments = 24
	var crepi := _couleur(Color(1.9, 1.75, 1.5))
	crepi.albedo_texture = preload("res://assets/polyhaven/textures/sable_couleur.jpg")
	crepi.uv1_triplanar = true
	crepi.uv1_scale = Vector3.ONE * 0.4
	crepi.roughness = 0.95
	_maille(pied, crepi, t * Transform3D(Basis(), Vector3(0, h * 0.3, 0)), true)
	var graine := absi(int(h * 31.0 + tourne * 57.0))
	var chapeau := Champignon.creer(h * 1.02, r * 2.25, "dome", ["pourpre", "rouille", "violet"][graine % 3], graine, false)
	chapeau.transform = t
	add_child(chapeau)
	var bois: Material = load("res://assets/materiaux/bois.tres")
	var porte := CapsuleMesh.new()
	porte.radius = 0.5
	porte.height = 2.1
	_maille(porte, bois, t * Transform3D(Basis.from_scale(Vector3(1, 1, 0.3)), Vector3(0, 0.95, r * 1.0)))
	var vitre := SphereMesh.new()
	vitre.radius = 0.24
	vitre.height = 0.48
	for x in [-0.62, 0.62]:
		_maille(vitre, _couleur(Color(1.0, 0.75, 0.35), 2.0), t * Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(sin(x) * r * 0.95, h * 0.36, cos(x) * r * 0.95)))
	_lumiere(t * Vector3(0, h * 0.4, r * 1.7), Color(1.0, 0.75, 0.4), 1.0, 6.0)


func _habitant(p: Dictionary, lieu: Vector3, lacet: float, repere: Transform3D) -> void:
	var pnj: Node3D = load(PNJ_SCENE).instantiate()
	if p.has("mission"):
		var m := _mission(p["mission"])
		pnj.set_script(load("res://scenes/pnj/donneur_mission.gd"))
		pnj.id_mission = p["mission"]
		pnj.titre_mission = m["titre"]
		pnj.compteur = p["mission"]
		pnj.nombre = m["nombre"]
		pnj.recompense = m["or"]
		pnj.lignes_proposition = PackedStringArray(m["proposition"])
		pnj.lignes_en_cours = PackedStringArray(m["en_cours"])
		pnj.lignes_reussite = PackedStringArray(m["reussite"])
		pnj.lignes_apres = PackedStringArray(m["apres"])
		pnj.condition = m.get("condition", "")
		pnj.lignes_condition = PackedStringArray(m.get("condition_lignes", []))
		_objets(p["mission"], m)
	elif p.has("boutique"):
		pnj.set_script(load("res://scenes/pnj/marchand.gd"))
		pnj.boutique = p["boutique"]
		pnj.accueil = PackedStringArray(p["accueil"])
	elif p.has("marche"):
		pnj.set_script(load("res://scenes/pnj/promeneur.gd"))
		var points := PackedVector3Array()
		for m in p["marche"]:
			points.append(repere.basis * Vector3(m[0], 0, m[1]))
		pnj.points = points
	pnj.name = "PNJ_" + String(p["nom"]).validate_node_name()
	pnj.nom = p["nom"]
	pnj.tenue = p["tenue"]
	pnj.lignes = PackedStringArray(p.get("lignes", []))
	pnj.position = lieu
	# Un personnage regarde vers -Z : on le tourne vers le centre de l'île.
	pnj.rotation.y = lacet + PI + deg_to_rad(p.get("rot", 180.0) - 180.0)
	add_child(pnj)


func _mission(cle: String) -> Dictionary:
	return MISSIONS[cle]


## Les objets d'une mission, éparpillés sur l'île à l'écart des lieux.
func _objets(mission: String, m: Dictionary) -> void:
	var rayon: float = preload("res://scripts/iles.gd").ILES[id]["rayon"]
	var libres := zones(id)
	# Sur une île sculptée : jamais sur un pic, une falaise ou dans une mare.
	var sol := get_parent().get_node_or_null("Plage")
	if sol and not sol.has_method("accessible"):
		sol = null
	var pas := 0
	for i in m["nombre"]:
		var p := Vector2.ZERO
		while true:
			pas += 1
			p = Vector2.from_angle(pas * 2.4) * rayon * (0.68 + 0.12 * (pas % 2))
			if pas < 60 and sol and not sol.accessible(p.x, p.y):
				continue
			if pas > 60 or libres.all(func(z): return Vector2(z.x, z.y).distance_to(p) > z.z):
				break
		_objet(mission, m, i, Vector3(p.x, 1.0, p.y))


func _objet(mission: String, m: Dictionary, i: int, lieu: Vector3) -> void:
	var o := Node3D.new()
	o.set_script(preload("res://scenes/items/objet_mission.gd"))
	o.name = "Objet_%s_%d" % [mission, i]
	o.compteur = mission
	o.apparence = 3
	o.modele = load(_chemin(m["modele"]))
	o.hauteur_modele = m["taille"]
	o.nom_objet = m["objet"]
	o.description = m["description"]
	o.position = lieu
	add_child(o)
