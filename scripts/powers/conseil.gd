extends RefCounted
## « Conseille-moi » : regarde ce qui entoure le pirate et propose un réglage du pouvoir, avec sa raison.
## Ne propose jamais une règle encore inconnue.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const PORTEE := 26.0


## Rend {"regles", "raison"}.
static func pour(joueur: Node3D) -> Dictionary:
	var p: Pouvoir = joueur.pouvoir
	var ici: Vector3 = joueur.global_position
	var proches: Array = joueur.get_tree().get_nodes_in_group("ennemi").filter(func(e):
		return e is Node3D and not e.get("mort") and e.global_position.distance_to(ici) < PORTEE)
	proches.sort_custom(func(a, b): return a.global_position.distance_to(ici) < b.global_position.distance_to(ici))
	if proches.is_empty():
		return _au_calme(joueur, p)
	var premier: Node3D = proches[0]
	var loin: float = premier.global_position.distance_to(ici)
	var groupe: int = proches.filter(func(e): return e.global_position.distance_to(premier.global_position) < 6.0).size()
	if groupe >= 2 and loin < 5.0 and Pouvoir.est_connue("couronne"):
		return _avis(p, {"forme": 3, "taille": 1.0, "vitesse": 20.0}, "Ils t'encerclent : une couronne part de tous les côtés.")
	if groupe >= 3:
		return _avis(p, {"forme": 2, "taille": 1.5, "vitesse": 20.0, "eventail": true, "explose": true}, "Ils sont serrés : une vague large les touche ensemble.")
	if float(premier.get("armure") if premier.get("armure") != null else 0.0) > 0.0:
		return _avis(p, {"forme": 1, "taille": 0.5, "vitesse": 40.0, "eventail": false}, "Son armure est épaisse : une lance fine et vive la perce.")
	if loin > 13.0:
		return _avis(p, {"forme": 0, "taille": 0.5, "vitesse": 40.0, "trajectoire": 1}, "Il est loin : presse ton pouvoir, il ira plus vite.")
	return _avis(p, {"forme": 0, "taille": 2.0, "vitesse": 10.0, "eventail": false}, "Il est seul et tout près : gonfle ton pouvoir, un seul coup lourd.")


static func _au_calme(joueur: Node3D, p: Pouvoir) -> Dictionary:
	var essayees: Array = joueur.techniques.map(func(t): return int(t["regles"].get("forme", 0)))
	for v: Array in Pouvoir.REGLES["forme"]["valeurs"]:
		if v[0] != int(p.forme) and not essayees.has(v[0]) and Pouvoir.est_connue(v[2]):
			return _avis(p, {"forme": v[0]}, "Personne à combattre. Essaie donc cette forme : %s." % String(v[1]).to_lower())
	return _avis(p, {"taille": 1.0, "vitesse": 30.0}, "Un pouvoir ni trop lourd ni trop frêle : bon pour voyager.")


static func _avis(p: Pouvoir, voulu: Dictionary, raison: String) -> Dictionary:
	var regles := p.regles()
	for id: String in voulu:
		for v: Array in Pouvoir.REGLES[id]["valeurs"]:
			if is_equal_approx(float(v[0]), float(voulu[id])) and Pouvoir.est_connue(v[2]):
				regles[id] = v[0]
	return {"regles": regles, "raison": raison}
