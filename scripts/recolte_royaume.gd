extends Node3D
## Matériaux et rochers à piocher d'un royaume : trop grand pour tout semer d'un coup, alors chaque carré
## du pays reçoit les siens la première fois que le joueur s'en approche. Ce qu'on trouve dépend du terrain :
## coquillages et bois flotté sur les plages, lin et coton dans les champs, ambre en forêt, minerai en montagne.

const Ressource = preload("res://scenes/items/ressource.gd")
const Filon = preload("res://scenes/items/filon.gd")
const CARRE := 48.0
const PORTEE := 100.0
const PAR_CARRE := 5

const PAYS := {
	"plage": ["nacre", "ecaille", "bois_flotte", "corail", "bois_flotte", "plume", "perle"],
	"champ": ["lin", "coton", "lin"],
	"pre": ["lin", "coton", "plume", "lin", "cuir"],
	"foret": ["plume", "ambre", "cuir", "plume", "soie"],
	"mont": ["plume", "sel", "charbon"],
}
const ROCHES := {
	"plage": ["sel", "charbon"], "champ": [], "pre": ["charbon", "cuivre", "etain"],
	"foret": ["charbon", "cuivre", "fer", "ambre"], "mont": ["fer", "charbon", "argent", "fer", "cuivre", "argent"],
}

## Fournis par royaume.gd avant d'ajouter le nœud.
var terrain: Node3D
var zones_libres: Array[Vector3] = []
var _faits := {}
var _pays := PAYS
var _roches := ROCHES


## Ce qu'on trouve dans ce royaume, s'il a ses propres listes : { pays, roches }.
func regler(r: Dictionary) -> void:
	_pays = PAYS.merged(r.get("pays", {}), true)
	_roches = ROCHES.merged(r.get("roches", {}), true)


## Sème un carré à la fois près du joueur (p : position dans le royaume). Vrai s'il en a semé un.
func suivre(p: Vector3) -> bool:
	var n := ceili(PORTEE / CARRE)
	var ici := Vector2i(floori(p.x / CARRE), floori(p.z / CARRE))
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var cle := ici + Vector2i(i, j)
			if _faits.has(cle) or Vector2((cle.x + 0.5) * CARRE - p.x, (cle.y + 0.5) * CARRE - p.z).length() > PORTEE:
				continue
			_faits[cle] = true
			if _semer(cle) > 0:
				return true
	return false


func pays(x: float, z: float) -> String:
	var y: float = terrain.altitude(x, z)
	if y < 0.7:
		return ""
	if y < 3.4:
		return "plage"
	var m: Color = terrain.masque(x, z)
	if m.r > 0.15:
		return ""
	if m.g > 0.15:
		return "champ"
	if y > 62.0 or terrain.normale(x, z).y < 0.84:
		return "mont"
	return "foret" if m.b > 0.3 else "pre"


func _semer(cle: Vector2i) -> int:
	var h := RandomNumberGenerator.new()
	h.seed = hash(cle) + 77
	var poses := 0
	for k in PAR_CARRE + 2:
		var x := (cle.x + h.randf()) * CARRE
		var z := (cle.y + h.randf()) * CARRE
		var tirage := h.randi()
		var genre := pays(x, z)
		if genre == "" or zones_libres.any(func(zone): return Vector2(x - zone.x, z - zone.y).length() < zone.z):
			continue
		var roche := k >= PAR_CARRE
		var choix: Array = (_roches if roche else _pays)[genre]
		# Les filons sont rares, sauf en montagne.
		if choix.is_empty() or (roche and genre != "mont" and k > PAR_CARRE):
			continue
		var normale: Vector3 = terrain.normale(x, z)
		if normale.y < (0.55 if roche else 0.72):
			continue
		var objet: Node3D
		if roche:
			objet = Filon.new()
			objet.rotation.y = h.randf() * TAU
		else:
			objet = Ressource.new()
			objet.normale = normale
		objet.materiau = choix[tirage % choix.size()]
		objet.position = Vector3(x, terrain.altitude(x, z), z)
		add_child(objet)
		poses += 1
	return poses
