extends RefCounted
## Mouvements écrits en code pour les personnages du jeu (assets/corps) (saut, nage, sabre, assis,
## métiers…), ajoutés une seule fois à la bibliothèque du modèle : `modele.jouer("Nage_Crawl")`.
##
## Une pose est un dictionnaire de rotations en degrés autour des axes du corps au repos
## (debout, bras le long du corps, +X = sa gauche, +Y = haut, +Z = devant) :
##   h bassin · v dos · c cou et tête · eg/ed bras gauche/droit · ag/ad avant-bras · mg/md main
##   b = déplacement du corps (m) · pg/pd = déplacement des pieds (m) · tg/td = rotation des pieds
##   jg/jd cuisses · gg/gd genoux : seulement en l'air, sinon les jambes suivent les pieds posés.
## Repères : bras vers l'avant = x négatif ; coude plié = x négatif ; genou plié = x positif ;
## bras écarté = z positif à gauche, négatif à droite ; dos penché en avant = x positif.

const CHEMIN := "%s:%s"
const EPINE := ["Abdomen", "Torso", "Chest"]
const OS_DU_CORPS := {"h": "Body", "eg": "UpperArm.L", "ed": "UpperArm.R", "ag": "LowerArm.L", "ad": "LowerArm.R",
	"mg": "Wrist.L", "md": "Wrist.R", "jg": "UpperLeg.L", "jd": "UpperLeg.R", "gg": "LowerLeg.L", "gd": "LowerLeg.R",
	"tg": "Foot.L", "td": "Foot.R"}
## Mouvements en boucle.
const BOUCLES := ["Saut_Chute", "Nage_Crawl", "Nage_Surplace", "Garde_Haute", "Charge", "Assis", "Assis_Sol", "Bras_Croises",
	"Mains_Hanches", "Parle_1", "Parle_2", "Marteau", "Pioche", "Coiffe", "Boit", "Hache_Arme", "Sabre_Arme",
	"Vol_File", "Vol_Plane", "Vol_Surplace", "Faconne", "Faconne_Etire", "Faconne_Ecrase", "Faconne_Serre", "Faconne_Ouvre"]


## Ajoute tous les mouvements au lecteur (partagés par tous les personnages du même pack).
static func ajouter(lecteur: AnimationPlayer, sq: Skeleton3D) -> void:
	if lecteur.has_animation("Saut_Monte") or not lecteur.has_animation("Idle") or not lecteur.has_animation("Idle_Sword"):
		return
	var biblio := lecteur.get_animation_library("")
	var corps := _Corps.new()
	corps.preparer(sq, lecteur.get_animation("Idle"), lecteur.get_animation("Idle_Sword"))
	var clips := _clips()
	for nom in clips:
		var a := corps.fabriquer(clips[nom])
		a.loop_mode = Animation.LOOP_LINEAR if nom in BOUCLES else Animation.LOOP_NONE
		biblio.add_animation(nom, a)


## nom → { cles : [[temps, pose], …], arme : doigts fermés sur l'arme }.
static func _clips() -> Dictionary:
	var c := {}
	# --- En l'air ---
	c["Saut_Monte"] = {"cles": [
		[0.0, {"b": [0, -0.16, 0], "v": [16, 0, 0], "eg": [35, 0, 14], "ed": [35, 0, -14], "ag": [-25, 0, 0], "ad": [-25, 0, 0]}],
		[0.12, {"v": [-5, 0, 0], "eg": [-115, 0, 22], "ed": [-60, 0, -35], "ag": [-20, 0, 0], "ad": [-45, 0, 0], "jg": [-62, 0, 4], "gg": [80, 0, 0], "jd": [14, 0, 0], "gd": [14, 0, 0], "tg": [25, 0, 0], "td": [40, 0, 0]}],
		[0.45, {"v": [2, 0, 0], "eg": [-95, 0, 48], "ed": [-45, 0, -58], "ag": [-25, 0, 0], "ad": [-40, 0, 0], "jg": [-48, 0, 5], "gg": [68, 0, 0], "jd": [10, 0, -3], "gd": [30, 0, 0], "tg": [20, 0, 0], "td": [35, 0, 0]}]]}
	c["Saut_Chute"] = _boucle(0.7, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"v": [10, 4.0 * s, 0], "c": [8, 0, 0], "eg": [-20, 0, 98 + 12 * s], "ed": [-20, 0, -98 + 12 * s], "ag": [-25, 0, 0], "ad": [-25, 0, 0],
			"jg": [-34 + 8 * s, 0, 6], "gg": [48, 0, 0], "jd": [2 + 8 * s, 0, -6], "gd": [36, 0, 0], "tg": [18, 0, 0], "td": [24, 0, 0]})
	c["Atterrir"] = {"cles": [
		[0.0, {"b": [0, -0.2, 0], "v": [14, 0, 0], "eg": [-15, 0, 60], "ed": [-15, 0, -60], "pd": [-0.05, 0, -0.12], "pg": [0.05, 0, 0.1]}],
		[0.1, {"b": [0, -0.34, 0], "v": [30, 0, 0], "c": [-12, 0, 0], "eg": [20, 0, 38], "ed": [15, 0, -38], "ag": [-30, 0, 0], "ad": [-30, 0, 0], "pd": [-0.05, 0, -0.12], "pg": [0.05, 0, 0.1]}],
		[0.36, {}]]}
	# --- Dans l'eau (le corps est couché par player.gd) ---
	c["Nage_Crawl"] = _boucle(1.25, 24, false, func(t: float) -> Dictionary:
		var p := {"v": [-6, 20.0 * sin(t * TAU), 0], "c": [-38, 24.0 * sin(t * TAU), 0]}
		for cote in ["d", "g"]:
			var u: float = fposmod(t + (0.0 if cote == "d" else 0.5), 1.0)
			var s := -1.0 if cote == "d" else 1.0
			# Traction sous l'eau (0 → 0,55), retour au-dessus (0,55 → 1), coude plié.
			var a := lerpf(-178.0, 6.0, smoothstep(0.0, 0.55, u)) if u < 0.55 else lerpf(6.0, 182.0, smoothstep(0.55, 1.0, u))
			var pli := 30.0 * sin(clampf(u / 0.55, 0.0, 1.0) * PI) if u < 0.55 else 62.0 * sin((u - 0.55) / 0.45 * PI)
			p["e" + cote] = [a, 0, s * (8.0 + (16.0 if u > 0.55 else 0.0) * sin((u - 0.55) / 0.45 * PI))]
			p["a" + cote] = [-pli, 0, 0]
			var b := sin(t * TAU * 3.0 + (0.0 if cote == "d" else PI))
			p["j" + cote] = [4.0 + 15.0 * b, 0, 0]
			p["g" + cote] = [13.0 + 11.0 * cos(t * TAU * 3.0 + (0.0 if cote == "d" else PI)), 0, 0]
			p["t" + cote] = [52, 0, 0]
		return p)
	c["Nage_Surplace"] = _boucle(1.5, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		var k := cos(t * TAU)
		return {"b": [0, 0.035 * sin(t * TAU * 2.0), 0], "v": [8, 0, 0], "c": [-8, 0, 0],
			"eg": [-42 + 14 * s, 0, 58 + 14 * k], "ed": [-42 + 14 * s, 0, -58 - 14 * k], "ag": [-38 - 10 * k, 0, 0], "ad": [-38 - 10 * k, 0, 0],
			"mg": [0, 25 * s, 0], "md": [0, -25 * s, 0],
			"jg": [-42 + 20 * s, 0, 14], "gg": [62 + 24 * k, 0, 0], "jd": [-42 - 20 * s, 0, -14], "gd": [62 - 24 * k, 0, 0], "tg": [35, 0, 0], "td": [35, 0, 0]})
	# --- En vol (le corps est couché par vol.gd) ---
	c["Vol_File"] = _boucle(1.1, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		# Un poing devant, l'autre bras le long du corps, jambes serrées qui battent à peine.
		return {"v": [-10, 5 + 2.0 * s, 0], "c": [-44, 0, 0], "ed": [-164 + 2.0 * s, 0, -10], "ad": [-8, 0, 0], "eg": [16, 0, 13 + 2.0 * s], "ag": [-10, 0, 0],
			"jg": [6 + 4.0 * s, 0, 2], "gg": [8, 0, 0], "jd": [2 - 4.0 * s, 0, -2], "gd": [24 + 4.0 * s, 0, 0], "tg": [52, 0, 0], "td": [52, 0, 0]})
	c["Vol_Plane"] = _boucle(1.8, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"v": [-8, 0, 3.0 * s], "c": [-26, 0, -3.0 * s], "eg": [-8, 0, 84 + 6.0 * s], "ed": [-8, 0, -84 + 6.0 * s], "ag": [-12, 0, 0], "ad": [-12, 0, 0],
			"mg": [0, 0, 12.0 * s], "md": [0, 0, 12.0 * s],
			"jg": [8 + 3.0 * s, 0, 5], "gg": [14, 0, 0], "jd": [4 - 3.0 * s, 0, -5], "gd": [26, 0, 0], "tg": [44, 0, 0], "td": [44, 0, 0]})
	c["Vol_Surplace"] = _boucle(2.2, 14, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"b": [0, 0.04 * s, 0], "v": [-4 + 2.0 * s, 0, 0], "c": [4, 0, 0], "eg": [-14, 0, 40 + 7.0 * s], "ed": [-14, 0, -40 - 7.0 * s],
			"ag": [-34, 0, 0], "ad": [-34, 0, 0], "jg": [-26 + 5.0 * s, 0, 5], "gg": [52 + 4.0 * s, 0, 0], "jd": [2 + 3.0 * s, 0, -4], "gd": [16, 0, 0],
			"tg": [36, 0, 0], "td": [42, 0, 0]})
	# --- Combat ---
	var garde := {"b": [0, -0.13, 0], "pd": [-0.08, 0, -0.24], "pg": [0.06, 0, 0.2], "v": [8, -18, 0], "c": [-4, 16, 0],
		"ed": [-68, 28, -6], "ad": [-62, 0, 0], "eg": [-52, -18, 14], "ag": [-88, 0, 0]}
	c["Garde_Haute"] = _boucle(1.6, 12, true, func(t: float) -> Dictionary:
		var p := garde.duplicate()
		p["b"] = [0, -0.13 - 0.012 * sin(t * TAU), 0]
		p["v"] = [8 + 1.5 * sin(t * TAU), -18, 0]
		return p)
	var fente := {"pd": [-0.03, 0, 0.36], "pg": [0.08, 0, -0.26], "b": [0, -0.16, 0.12]}
	c["Sabre_1"] = {"arme": true, "cles": [
		[0.0, _avec(fente, {"v": [2, -42, 0], "c": [0, 34, 0], "ed": [-62, -42, -48], "ad": [-58, 0, 0], "eg": [-42, 0, 20], "ag": [-60, 0, 0]})],
		[0.1, _avec(fente, {"v": [10, 6, 0], "c": [0, -4, 0], "ed": [-84, 0, -20], "ad": [-10, 0, 0], "eg": [10, 0, 34], "ag": [-55, 0, 0]})],
		[0.18, _avec(fente, {"v": [13, 48, 0], "c": [0, -36, 0], "ed": [-70, 62, 0], "ad": [-18, 0, 0], "eg": [36, 0, 38], "ag": [-45, 0, 0]})],
		[0.3, _avec(fente, {"v": [13, 52, 0], "c": [0, -38, 0], "ed": [-64, 72, 0], "ad": [-30, 0, 0], "eg": [36, 0, 36], "ag": [-45, 0, 0]})],
		[0.55, {}]]}
	var fente2 := {"pd": [-0.08, 0, -0.22], "pg": [0.04, 0, 0.36], "b": [0, -0.17, 0.12]}
	c["Sabre_2"] = {"arme": true, "cles": [
		[0.0, _avec(fente2, {"v": [10, 50, 0], "c": [0, -36, 0], "ed": [-68, 70, 0], "ad": [-48, 0, 0], "eg": [30, 0, 30], "ag": [-45, 0, 0]})],
		[0.1, _avec(fente2, {"v": [6, 0, 0], "ed": [-86, 0, -12], "ad": [-8, 0, 0], "eg": [0, 0, 40], "ag": [-60, 0, 0]})],
		[0.18, _avec(fente2, {"v": [0, -42, 0], "c": [0, 34, 0], "ed": [-96, -42, -34], "ad": [-12, 0, 0], "eg": [-46, 0, 26], "ag": [-55, 0, 0]})],
		[0.3, _avec(fente2, {"v": [-2, -46, 0], "c": [0, 36, 0], "ed": [-104, -48, -36], "ad": [-22, 0, 0], "eg": [-46, 0, 26], "ag": [-55, 0, 0]})],
		[0.55, {}]]}
	# Le tour complet est fait par le corps (player.gd) : ici, le bras tendu et la garde basse.
	var ample := {"b": [0, -0.24, 0], "pd": [-0.24, 0, -0.05], "pg": [0.24, 0, 0.05]}
	c["Sabre_3"] = {"arme": true, "cles": [
		[0.0, _avec(ample, {"v": [6, -40, 0], "c": [0, 26, 0], "ed": [-70, -45, -40], "ad": [-50, 0, 0], "eg": [-50, 0, 30], "ag": [-70, 0, 0]})],
		[0.14, _avec(ample, {"v": [12, 14, 0], "ed": [-84, 0, -66], "ad": [0, 0, 0], "eg": [-15, 0, 84], "ag": [-14, 0, 0]})],
		[0.4, _avec(ample, {"v": [14, 26, 0], "ed": [-84, 12, -52], "ad": [0, 0, 0], "eg": [-5, 0, 88], "ag": [-10, 0, 0]})],
		[0.75, {}]]}
	# Coup vertical, à deux temps : brutes et chefs.
	c["Hache_Haute"] = {"arme": true, "cles": [
		[0.0, _avec(fente, {"v": [-14, -10, 0], "c": [-6, 0, 0], "ed": [-168, 0, -10], "ad": [-62, 0, 0], "eg": [-160, 0, 8], "ag": [-66, 0, 0]})],
		[0.14, _avec(fente, {"b": [0, -0.22, 0.16], "v": [30, 0, 0], "c": [-20, 0, 0], "ed": [-92, 10, 0], "ad": [-8, 0, 0], "eg": [-88, -12, 0], "ag": [-14, 0, 0]})],
		[0.22, _avec(fente, {"b": [0, -0.3, 0.18], "v": [46, 0, 0], "c": [-30, 0, 0], "ed": [-58, 14, 0], "ad": [-6, 0, 0], "eg": [-54, -16, 0], "ag": [-12, 0, 0]})],
		[0.5, _avec(fente, {"b": [0, -0.28, 0.18], "v": [42, 0, 0], "c": [-28, 0, 0], "ed": [-56, 14, 0], "ad": [-8, 0, 0], "eg": [-52, -16, 0], "ag": [-14, 0, 0]})],
		[0.9, {}]]}
	# Coups annoncés : la pose tenue juste avant de frapper, l'arme qui tremble.
	c["Hache_Arme"] = _boucle(0.5, 6, true, func(t: float) -> Dictionary:
		return _avec(fente, {"v": [-14, -10, 0], "c": [-6, 0, 0], "ed": [-168 + 3.0 * sin(t * TAU), 0, -10], "ad": [-62, 0, 0], "eg": [-160 + 3.0 * sin(t * TAU), 0, 8], "ag": [-66, 0, 0]}))
	c["Sabre_Arme"] = _boucle(0.5, 6, true, func(t: float) -> Dictionary:
		return _avec(fente, {"v": [2, -42, 0], "c": [0, 34, 0], "ed": [-92 + 3.0 * sin(t * TAU), -42, -52], "ad": [-58, 0, 0], "eg": [-52, 0, 16], "ag": [-50, 0, 0]}))
	c["Lance_Pouvoir"] = {"cles": [
		[0.0, {"v": [4, -30, 0], "c": [0, 24, 0], "ed": [32, 0, -22], "ad": [-105, 0, 0], "eg": [-70, 0, 8], "ag": [-20, 0, 0]}],
		[0.07, {"b": [0, -0.08, 0.06], "v": [8, 26, 0], "c": [0, -20, 0], "ed": [-92, -14, 0], "ad": [0, 0, 0], "md": [-65, 0, 0], "eg": [28, 0, 26], "ag": [-70, 0, 0]}],
		[0.3, {"b": [0, -0.07, 0.05], "v": [4, 22, 0], "c": [0, -18, 0], "ed": [-98, -12, 0], "ad": [-6, 0, 0], "md": [-60, 0, 0], "eg": [22, 0, 24], "ag": [-65, 0, 0]}],
		[0.55, {}]]}
	c["Charge"] = _boucle(0.6, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU * 3.0)
		return {"b": [0, -0.1, 0], "pd": [-0.08, 0, -0.14], "pg": [0.08, 0, 0.1], "v": [10 + s, 0, 0], "c": [-6, 0, 0],
			"ed": [-66 + 1.5 * s, 6, -12], "ad": [-26, 0, 0], "md": [-40, 0, 0], "eg": [-66 - 1.5 * s, -6, 12], "ag": [-26, 0, 0], "mg": [-40, 0, 0]})
	# Le pouvoir flotte au-dessus de la paume gauche ; chaque geste a sa pose.
	for g: Array in [["Faconne", -42, 20, -62, 25], ["Faconne_Etire", -84, 10, -10, 20], ["Faconne_Ecrase", -18, 26, -58, 45],
			["Faconne_Serre", -48, -8, -92, 10], ["Faconne_Ouvre", -46, 52, -34, 30]]:
		c[g[0]] = _boucle(1.2, 8, false, func(t: float) -> Dictionary:
			var s := sin(t * TAU)
			return {"v": [2 + s, -6, 0], "c": [-2, 0, 0], "eg": [g[1] + 1.5 * s, 0, g[2]], "ag": [g[3], 0, 0], "mg": [g[4], 0, 0],
				"ed": [8, 0, -10], "ad": [-22, 0, 0]})
	c["Deferlante"] = {"cles": [
		[0.0, {"b": [0, -0.26, 0], "v": [34, 0, 0], "c": [18, 0, 0], "ed": [-52, 42, 0], "ad": [-108, 0, 0], "eg": [-52, -42, 0], "ag": [-108, 0, 0]}],
		[0.14, {"b": [0, -0.28, 0], "v": [36, 0, 0], "c": [18, 0, 0], "ed": [-52, 44, 0], "ad": [-110, 0, 0], "eg": [-52, -44, 0], "ag": [-110, 0, 0]}],
		[0.28, {"b": [0, -0.06, 0], "pd": [-0.14, 0, 0], "pg": [0.14, 0, 0], "v": [-20, 0, 0], "c": [-20, 0, 0], "ed": [-10, 0, -118], "ad": [-14, 0, 0], "eg": [-10, 0, 118], "ag": [-14, 0, 0]}],
		[0.65, {"b": [0, -0.05, 0], "pd": [-0.14, 0, 0], "pg": [0.14, 0, 0], "v": [-16, 0, 0], "c": [-16, 0, 0], "ed": [-10, 0, -108], "ad": [-20, 0, 0], "eg": [-10, 0, 108], "ag": [-20, 0, 0]}],
		[1.0, {}]]}
	c["Victoire"] = {"cles": [
		[0.0, {"b": [0, -0.2, 0], "v": [22, 0, 0], "ed": [20, 0, -20], "ad": [-90, 0, 0], "eg": [20, 0, 20], "ag": [-60, 0, 0]}],
		[0.2, {"b": [0, 0.02, 0], "v": [-10, 12, 0], "c": [-14, 0, 0], "ed": [-172, 0, -8], "ad": [-12, 0, 0], "eg": [12, 0, 32], "ag": [-95, 0, 0]}],
		[0.4, {"b": [0, -0.06, 0], "v": [-4, 10, 0], "c": [-12, 0, 0], "ed": [-150, 0, -14], "ad": [-60, 0, 0], "eg": [12, 0, 32], "ag": [-95, 0, 0]}],
		[0.6, {"b": [0, 0.02, 0], "v": [-10, 12, 0], "c": [-14, 0, 0], "ed": [-174, 0, -8], "ad": [-8, 0, 0], "eg": [12, 0, 32], "ag": [-95, 0, 0]}],
		[1.0, {"v": [-6, 8, 0], "c": [-8, 0, 0], "ed": [-168, 0, -10], "ad": [-14, 0, 0], "eg": [12, 0, 32], "ag": [-95, 0, 0]}],
		[1.35, {}]]}
	# --- Vie de tous les jours ---
	c["Assis"] = _boucle(4.0, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"b": [0, -0.42, -0.08], "pd": [-0.05, 0, 0.28], "pg": [0.05, 0, 0.34], "v": [7 + 1.5 * s, 0, 0], "c": [-2, 5 * s, 0],
			"ed": [-34, 0, -8], "ad": [-46, 10, 0], "eg": [-34, 0, 8], "ag": [-46, -10, 0]})
	c["Assis_Sol"] = _boucle(4.0, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"b": [0, -0.8, -0.12], "pd": [-0.1, 0, 0.42], "pg": [0.1, 0, 0.36], "v": [20 + 1.5 * s, 0, 0], "c": [-10, 6 * s, 0],
			"ed": [-62, 4, -10], "ad": [-32, 14, 0], "eg": [-62, -4, 10], "ag": [-32, -14, 0]})
	c["Bras_Croises"] = _boucle(5.0, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"v": [-3 + s, 3 * s, 0], "c": [2, 10 * sin(t * TAU + 1.0), 0], "b": [0.02 * s, 0, 0],
			"ed": [-36, 8, -4], "ad": [-74, 72, 0], "eg": [-44, -8, 4], "ag": [-70, -70, 0]})
	c["Mains_Hanches"] = _boucle(5.0, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		return {"v": [-4 + s, 0, 0], "c": [0, 14 * sin(t * TAU + 0.6), 0], "b": [0.025 * s, 0, 0],
			"ed": [14, 0, -46], "ad": [-28, 0, 92], "eg": [14, 0, 46], "ag": [-28, 0, -92]})
	c["Parle_1"] = _boucle(2.6, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		var k := sin(t * TAU * 2.0)
		return {"v": [2, 6 * s, 0], "c": [4 * k, 5 * s, 0], "ed": [-34 - 14 * maxf(k, 0.0), 0, -14], "ad": [-78 - 16 * k, -18 * s, 0], "md": [0, 0, -20 * k],
			"eg": [8, 0, 10], "ag": [-26, 0, 0]})
	c["Parle_2"] = _boucle(3.0, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		var k := sin(t * TAU * 2.0 + 0.7)
		return {"v": [4 + 2 * k, 4 * s, 0], "c": [3 * k, 0, 4 * s], "ed": [-30 - 8 * k, 0, -20 - 6 * s], "ad": [-68, -26 - 10 * k, 0], "eg": [-30 - 8 * k, 0, 20 + 6 * s],
			"ag": [-68, 26 + 10 * k, 0]})
	c["Marteau"] = {"arme": true, "cles": [
		[0.0, {"v": [6, -12, 0], "c": [16, 0, 0], "ed": [-128, 0, -16], "ad": [-62, 0, 0], "eg": [-48, 0, 6], "ag": [-34, 0, 0], "b": [0, -0.04, 0]}],
		[0.35, {"v": [2, -14, 0], "c": [16, 0, 0], "ed": [-142, 0, -16], "ad": [-74, 0, 0], "eg": [-48, 0, 6], "ag": [-34, 0, 0], "b": [0, -0.03, 0]}],
		[0.47, {"v": [18, 4, 0], "c": [12, 0, 0], "ed": [-52, 8, -6], "ad": [-34, 0, 0], "eg": [-46, 0, 6], "ag": [-36, 0, 0], "b": [0, -0.09, 0]}],
		[0.6, {"v": [16, 2, 0], "c": [12, 0, 0], "ed": [-64, 6, -8], "ad": [-44, 0, 0], "eg": [-46, 0, 6], "ag": [-36, 0, 0], "b": [0, -0.08, 0]}],
		[1.1, {"v": [6, -12, 0], "c": [16, 0, 0], "ed": [-128, 0, -16], "ad": [-62, 0, 0], "eg": [-48, 0, 6], "ag": [-34, 0, 0], "b": [0, -0.04, 0]}]]}
	# Un coup de pioche : elle monte derrière la tête, puis s'abat devant soi.
	var pied := {"pd": [-0.06, 0, 0.26], "pg": [0.08, 0, -0.18]}
	c["Pioche"] = {"arme": true, "cles": [
		[0.0, _avec(pied, {"b": [0, -0.08, 0], "v": [14, 0, 0], "ed": [-80, 4, -4], "ad": [-24, 0, 0], "eg": [-74, -10, 4], "ag": [-36, 0, 0]})],
		[0.26, _avec(pied, {"b": [0, -0.03, -0.03], "v": [-16, -12, 0], "c": [-4, 6, 0], "ed": [-164, 0, -8], "ad": [-66, 0, 0], "eg": [-150, -4, 8], "ag": [-74, 0, 0]})],
		[0.40, _avec(pied, {"b": [0, -0.16, 0.08], "v": [26, 4, 0], "c": [-14, 0, 0], "ed": [-86, 8, 0], "ad": [-8, 0, 0], "eg": [-80, -12, 0], "ag": [-18, 0, 0]})],
		[0.50, _avec(pied, {"b": [0, -0.15, 0.07], "v": [22, 3, 0], "c": [-12, 0, 0], "ed": [-92, 8, 0], "ad": [-14, 0, 0], "eg": [-86, -12, 0], "ag": [-24, 0, 0]})],
		[0.70, _avec(pied, {"b": [0, -0.08, 0], "v": [14, 0, 0], "ed": [-80, 4, -4], "ad": [-24, 0, 0], "eg": [-74, -10, 4], "ag": [-36, 0, 0]})]]}
	c["Coiffe"] = _boucle(3.2, 12, false, func(t: float) -> Dictionary:
		var s := sin(t * TAU)
		var k := sin(t * TAU * 4.0)
		return {"v": [8, 8 * s, 0], "c": [14, 6 * s, 6 * s], "ed": [-64 + 6 * s, 8, -16], "ad": [-52 + 7 * k, 16, 0], "md": [0, 14 * k, 0],
			"eg": [-60 - 6 * s, -10, 14], "ag": [-58, -14, 0]})
	var verre := {"v": [2, 0, 0], "ed": [-30, 6, -10], "ad": [-66, 8, 0], "eg": [6, 0, 8], "ag": [-22, 0, 0]}
	c["Boit"] = {"arme": true, "cles": [
		[0.0, verre], [1.6, _avec(verre, {"c": [4, 10, 0]})],
		[2.2, _avec(verre, {"v": [-6, 0, 0], "c": [-18, 0, 0], "ed": [-62, 22, -14], "ad": [-112, 14, 0]})],
		[3.0, _avec(verre, {"v": [-9, 0, 0], "c": [-26, 0, 0], "ed": [-68, 22, -16], "ad": [-116, 14, 0]})],
		[3.7, verre], [5.0, _avec(verre, {"c": [2, -12, 0]})], [6.0, verre]]}
	# --- Quand le joueur reste sans rien faire ---
	c["Etire"] = {"cles": [
		[0.0, {}], [0.7, {"b": [0, 0.02, 0], "v": [-14, 0, 0], "c": [-16, 0, 0], "ed": [-172, 0, -16], "ad": [-34, 0, 0], "eg": [-172, 0, 16], "ag": [-34, 0, 0]}],
		[1.5, {"b": [0.03, 0.02, 0], "v": [-10, 0, -14], "c": [-10, 0, -8], "ed": [-174, 0, -10], "ad": [-24, 0, 0], "eg": [-174, 0, 10], "ag": [-24, 0, 0]}],
		[2.1, {"v": [-6, 0, 12], "c": [-8, 0, 8], "ed": [-168, 0, -14], "ad": [-40, 0, 0], "eg": [-168, 0, 14], "ag": [-40, 0, 0]}], [2.9, {}]]}
	var guet := {"v": [4, 0, 0], "ed": [-96, 8, -50], "ad": [-118, 52, 0], "md": [0, 0, 20], "eg": [10, 0, 34], "ag": [-24, 0, -84]}
	c["Guette"] = {"cles": [
		[0.0, {}], [0.5, guet], [1.1, _avec(guet, {"v": [4, -24, 0], "c": [0, -28, 0]})], [1.9, _avec(guet, {"v": [4, -24, 0], "c": [0, -30, 0]})],
		[2.7, _avec(guet, {"v": [4, 26, 0], "c": [0, 30, 0]})], [3.4, _avec(guet, {"v": [4, 26, 0], "c": [0, 32, 0]})], [4.0, {}]]}
	return c


## Mouvement en boucle décrit par une fonction du temps (0 à 1).
static func _boucle(duree: float, points: int, arme: bool, pose: Callable) -> Dictionary:
	var cles := []
	for k in points + 1:
		cles.append([duree * k / points, pose.call(float(k) / points)])
	return {"cles": cles, "arme": arme}


static func _avec(base: Dictionary, plus: Dictionary) -> Dictionary:
	return base.merged(plus, true)


## Calcule les rotations de chaque os à partir des poses, pour un squelette donné.
class _Corps:
	var noms: PackedStringArray = []
	var parents: PackedInt32Array = []
	var locales: Array[Transform3D] = []
	var globales: Array[Transform3D] = []
	var doigts := {}
	var prefixe := ""

	func preparer(sq: Skeleton3D, repos: Animation, armee: Animation) -> void:
		prefixe = String(repos.track_get_path(0)).get_slice(":", 0)
		for i in sq.get_bone_count():
			noms.append(sq.get_bone_name(i))
			parents.append(sq.get_bone_parent(i))
			var t := sq.get_bone_rest(i)
			locales.append(_lire(repos, noms[i], t))
			if noms[i].contains(".R") and noms[i].substr(0, 4) in ["Inde", "Midd", "Ring", "Pink", "Thum"] and armee:
				doigts[i] = _lire(armee, noms[i], t).basis.get_rotation_quaternion()
			# Les parents viennent toujours avant leurs enfants.
			globales.append(locales[i] if parents[i] < 0 else globales[parents[i]] * locales[i])

	func _lire(a: Animation, os: String, t: Transform3D) -> Transform3D:
		var chemin := NodePath(CHEMIN % [prefixe, os])
		var r := a.find_track(chemin, Animation.TYPE_ROTATION_3D)
		if r >= 0:
			t.basis = Basis(a.rotation_track_interpolate(r, 0.0))
		var p := a.find_track(chemin, Animation.TYPE_POSITION_3D)
		if p >= 0:
			t.origin = a.position_track_interpolate(p, 0.0)
		return t

	func fabriquer(clip: Dictionary) -> Animation:
		var cles: Array = clip["cles"]
		var a := Animation.new()
		a.length = cles[-1][0]
		var rot := {}
		var pos := {}
		for i in noms.size():
			if noms[i].begins_with("PT") or noms[i] == "Root":
				continue
			var chemin := NodePath(CHEMIN % [prefixe, noms[i]])
			rot[i] = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(rot[i], chemin)
			if noms[i] in ["Body", "Foot.L", "Foot.R"]:
				pos[i] = a.add_track(Animation.TYPE_POSITION_3D)
				a.track_set_path(pos[i], chemin)
			var doigt: bool = doigts.has(i)
			a.track_set_interpolation_type(rot[i], Animation.INTERPOLATION_NEAREST if doigt else Animation.INTERPOLATION_CUBIC)
		var avant := {}
		for cle in cles:
			var l := _pose(cle[1])
			for i in rot:
				var q: Quaternion = l[i].basis.get_rotation_quaternion()
				if clip.get("arme", false) and doigts.has(i):
					q = doigts[i]
				# Toujours le chemin le plus court d'une clé à l'autre.
				if avant.has(i) and q.dot(avant[i]) < 0.0:
					q = -q
				avant[i] = q
				a.rotation_track_insert_key(rot[i], cle[0], q)
				if pos.has(i):
					a.position_track_insert_key(pos[i], cle[0], l[i].origin)
		return a

	static func _q(d) -> Quaternion:
		return Quaternion.from_euler(Vector3(d[0], d[1], d[2]) * PI / 180.0)

	func _pose(p: Dictionary) -> Array[Transform3D]:
		# Rotation propre à chaque os, dans les axes du corps.
		var d := {}
		for cle in p:
			if OS_DU_CORPS.has(cle):
				d[OS_DU_CORPS[cle]] = _q(p[cle])
		if p.has("v"):
			for os in EPINE:
				d[os] = _q([p["v"][0] / 3.0, p["v"][1] / 3.0, p["v"][2] / 3.0])
		if p.has("c"):
			d["Neck"] = _q([p["c"][0] * 0.4, p["c"][1] * 0.4, p["c"][2] * 0.4])
			d["Head"] = _q([p["c"][0] * 0.6, p["c"][1] * 0.6, p["c"][2] * 0.6])
		var g: Array[Transform3D] = []
		var suite: Array[Quaternion] = []
		for i in noms.size():
			var pere := parents[i]
			var q: Quaternion = d.get(noms[i], Quaternion.IDENTITY)
			if pere < 0:
				suite.append(q)
				g.append(globales[i])
				continue
			var acc: Quaternion = suite[pere] * q
			suite.append(acc)
			var o: Vector3 = g[pere].origin + suite[pere] * (globales[i].origin - globales[pere].origin)
			if noms[i] == "Body" and p.has("b"):
				o += Vector3(p["b"][0], p["b"][1], p["b"][2])
			g.append(Transform3D(Basis(acc) * globales[i].basis, o))
		for cote in ["L", "R"]:
			_jambe(g, p, cote, "g" if cote == "L" else "d", suite, d)
		var l: Array[Transform3D] = []
		for i in noms.size():
			l.append(g[i] if parents[i] < 0 else g[parents[i]].affine_inverse() * g[i])
		return l

	func _jambe(g: Array[Transform3D], p: Dictionary, cote: String, c: String, suite: Array[Quaternion], d: Dictionary) -> void:
		var h := noms.find("UpperLeg." + cote)
		var k := noms.find("LowerLeg." + cote)
		var f := noms.find("Foot." + cote)
		var pied: Quaternion = d.get("Foot." + cote, Quaternion.IDENTITY)
		if p.has("j" + c) or p.has("g" + c):
			# En l'air : le pied suit la jambe.
			g[f] = Transform3D(Basis(suite[k] * pied) * globales[f].basis, g[k].origin + suite[k] * (globales[f].origin - globales[k].origin))
			return
		# Pied posé : on plie le genou pour garder la cheville à sa place.
		var but: Vector3 = globales[f].origin
		if p.has("p" + c):
			but += Vector3(p["p" + c][0], p["p" + c][1], p["p" + c][2])
		var os1: Vector3 = globales[k].origin - globales[h].origin
		var os2: Vector3 = globales[f].origin - globales[k].origin
		var vers: Vector3 = but - g[h].origin
		var dist := clampf(vers.length(), 0.05, os1.length() + os2.length() - 0.002)
		var axe := vers.normalized()
		var a := (os1.length_squared() - os2.length_squared() + dist * dist) / (2.0 * dist)
		var ecart := sqrt(maxf(os1.length_squared() - a * a, 0.0))
		var pole := Vector3(0.18 if cote == "L" else -0.18, 0, 1)
		pole = (pole - axe * pole.dot(axe)).normalized()
		var genou: Vector3 = g[h].origin + axe * a + pole * ecart
		var cheville: Vector3 = g[h].origin + axe * dist
		g[h].basis = Basis(Quaternion(os1.normalized(), (genou - g[h].origin).normalized())) * globales[h].basis
		g[k] = Transform3D(Basis(Quaternion(os2.normalized(), (cheville - genou).normalized())) * globales[k].basis, genou)
		g[f] = Transform3D(Basis(pied) * globales[f].basis, cheville)
