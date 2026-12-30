extends RefCounted
## Comment chaque fruit grandit : les stades, la prouesse que demande chaque famille, et les deux branches de Maturité de chacun
## des 100 fruits (un « caractère » par branche, appliqué par scripts/powers/caracteres.gd). Tout est en données.

const Fruits = preload("res://scripts/fruits.gd")

const STADES := ["", "Éclosion", "Floraison", "Maturité", "Éveil"]
const CADEAUX := {
	2: "tes tirs portent des éclats qui tournent autour d'eux (+10 % de dégâts)",
	3: "tes tirs prennent un caractère bien à eux",
	4: "pendant la Déferlante, ton fruit change le décor autour de toi",
}

## Les caractères : nom (« Couvaison » + « de la Braise ») et effet.
const CARACTERES := {
	"couve": {"nom": "Couvaison", "effet": "l'ennemi touché éclate une seconde plus tard et blesse ses voisins"},
	"saute": {"nom": "Bond", "effet": "le coup saute sur deux ennemis proches"},
	"fond": {"nom": "Usure", "effet": "l'armure ne protège plus, et la cible devient fragile"},
	"moisson": {"nom": "Moisson", "effet": "chaque coup te rend un peu de vie"},
	"siphon": {"nom": "Soif", "effet": "chaque coup te rend de l'énergie"},
	"echo": {"nom": "Écho", "effet": "le coup se répète une demi-seconde après"},
	"meute": {"nom": "Meute", "effet": "tous les quatre tirs, trois petits tirs chasseurs partent avec"},
	"acheve": {"nom": "Couperet", "effet": "les ennemis affaiblis prennent 60 % de dégâts en plus"},
	"sillage": {"nom": "Sillage", "effet": "tous les trois coups, une nappe reste au sol"},
	"aimant": {"nom": "Étreinte", "effet": "le coup attire les ennemis voisins vers l'impact"},
	"souffle": {"nom": "Rejet", "effet": "le coup repousse et blesse tout ce qui entoure la cible"},
	"ivresse": {"nom": "Ivresse", "effet": "chaque coup accélère les suivants, tant que tu ne t'arrêtes pas"},
	"geant": {"nom": "Démesure", "effet": "tous les cinq tirs, un tir énorme"},
	"rempart": {"nom": "Rempart", "effet": "chaque coup te rend de la garde"},
}

## Les deux branches de chaque fruit, dans l'ordre des noms de fruits.gd.
const BRANCHES := {
	"eau": ["moisson echo", "aimant sillage", "souffle echo", "siphon meute", "aimant geant"],
	"feu": ["couve moisson", "sillage siphon", "geant souffle", "saute meute", "fond ivresse"],
	"foudre": ["saute geant", "acheve ivresse", "souffle echo", "meute souffle", "saute siphon"],
	"ronce": ["moisson sillage", "acheve fond", "aimant siphon", "saute rempart", "rempart moisson"],
	"glace": ["fond acheve", "rempart sillage", "siphon couve", "geant rempart", "meute saute"],
	"venin": ["sillage couve", "acheve moisson", "ivresse siphon", "fond echo", "sillage aimant"],
	"vent": ["souffle ivresse", "siphon meute", "ivresse saute", "souffle meute", "siphon moisson"],
	"roche": ["rempart geant", "fond souffle", "acheve saute", "geant souffle", "meute rempart"],
	"ombre": ["acheve siphon", "moisson aimant", "couve sillage", "aimant acheve", "geant echo"],
	"lumiere": ["moisson saute", "siphon rempart", "geant acheve", "saute meute", "rempart echo"],
	"corail": ["moisson rempart", "rempart echo", "sillage acheve", "rempart souffle", "siphon geant"],
	"sable": ["sillage aimant", "ivresse rempart", "echo meute", "souffle fond", "ivresse acheve"],
	"metal": ["fond rempart", "acheve geant", "saute siphon", "meute ivresse", "echo rempart"],
	"echo": ["echo saute", "souffle geant", "siphon acheve", "echo ivresse", "meute echo"],
	"gravite": ["aimant geant", "fond aimant", "aimant couve", "aimant ivresse", "meute aimant"],
	"brume": ["siphon sillage", "sillage meute", "moisson souffle", "couve siphon", "echo moisson"],
	"lave": ["sillage couve", "couve fond", "rempart acheve", "geant couve", "sillage ivresse"],
	"cristal": ["saute fond", "echo meute", "moisson couve", "saute moisson", "acheve rempart"],
	"spore": ["couve meute", "moisson sillage", "siphon couve", "couve ivresse", "aimant moisson"],
	"astre": ["geant meute", "echo siphon", "geant couve", "meute aimant", "aimant echo"],
}

## Prouesses de chaque famille : Floraison, Maturité, Éveil. [ce qu'il faut faire, combien, texte, détail]
## Actions : regle (toucher avec un réglage), lieu (toucher sur une île), nuit, jour, voler (secondes), garder (coups encaissés en
## défense), haut (toucher depuis les airs), deferlante (toucher pendant la Déferlante), serie (toucher trois fois en deux secondes).
const PROUESSES := {
	"eau": [["regle", 8, "Touche huit fois avec une Vague : l'eau veut s'étaler.", {"forme": 2}], ["lieu", 12, "Le sable a soif : douze coups sur l'Île Sablier.", "sablier"], ["deferlante", 12, "Douze coups pendant ta Déferlante : la marée monte."]],
	"feu": [["regle", 8, "Touche huit fois avec une Lance : le feu aime qu'on le pointe.", {"forme": 1}], ["lieu", 12, "Réchauffe un lieu gelé : douze coups sur Dent-de-Givre.", "givre"], ["deferlante", 12, "Douze coups pendant ta Déferlante : que tout s'embrase."]],
	"foudre": [["regle", 8, "Touche huit fois à la vitesse Rapide : la foudre n'attend pas.", {"vitesse": 30.0}], ["haut", 10, "Frappe dix fois depuis les airs : la foudre tombe d'en haut."], ["deferlante", 12, "Douze coups pendant ta Déferlante : deviens l'orage."]],
	"ronce": [["regle", 8, "Touche huit fois avec un tir Lent : une ronce prend son temps.", {"vitesse": 10.0}], ["lieu", 12, "Fais pousser quelque chose dans la vase : douze coups au Marais des Lanternes.", "marais"], ["garder", 15, "Encaisse quinze coups en défense : prends racine."]],
	"glace": [["regle", 8, "Touche huit fois avec un tir Fin : le givre est une aiguille.", {"taille": 0.5}], ["lieu", 12, "Refroidis un volcan : douze coups à Braisebec.", "braisebec"], ["garder", 15, "Encaisse quinze coups en défense : dur comme la banquise."]],
	"venin": [["regle", 8, "Touche huit fois avec un tir Large : le venin se répand.", {"taille": 1.5}], ["nuit", 12, "Douze coups de nuit : le poison travaille dans l'ombre."], ["serie", 8, "Huit séries de trois coups en deux secondes : la dose fait le poison."]],
	"vent": [["regle", 8, "Touche huit fois à la vitesse Rapide : le vent file.", {"vitesse": 30.0}], ["lieu", 12, "Va te mesurer aux vents du Haut-Perchoir : douze coups là-haut.", "perchoir"], ["voler", 60, "Une minute de vol en tout : sois le vent."]],
	"roche": [["regle", 8, "Touche huit fois avec un tir Géant : la roche ne fait rien de petit.", {"taille": 2.0}], ["lieu", 12, "Affronte la mer sur le Récif des Mouettes : douze coups.", "recif"], ["garder", 15, "Encaisse quinze coups en défense : sois la falaise."]],
	"ombre": [["regle", 8, "Touche huit fois avec un tir Fin : une ombre se glisse.", {"taille": 0.5}], ["nuit", 12, "Douze coups de nuit : elle est à toi."], ["haut", 10, "Frappe dix fois depuis les airs : on ne lève jamais les yeux."]],
	"lumiere": [["regle", 8, "Touche huit fois à la vitesse Rapide : la lumière est pressée.", {"vitesse": 30.0}], ["lieu", 12, "Éclaire les Brumes : douze coups sur Caillou-du-Phare ou au Marais.", "caillou marais"], ["jour", 20, "Vingt coups en plein jour : le soleil te répond."]],
	"corail": [["regle", 8, "Touche huit fois avec une Boule : le corail pousse en rond.", {"forme": 0}], ["lieu", 12, "Fais refleurir une épave : douze coups au Cimetière des Coques.", "coques"], ["garder", 15, "Encaisse quinze coups en défense : le récif tient."]],
	"sable": [["regle", 8, "Touche huit fois avec une Vague : la dune avance.", {"forme": 2}], ["lieu", 12, "Retourne au désert : douze coups sur l'Île Sablier.", "sablier"], ["serie", 8, "Huit séries de trois coups en deux secondes : grain après grain."]],
	"metal": [["regle", 8, "Touche huit fois avec une Lance : le métal veut une pointe.", {"forme": 1}], ["lieu", 12, "Trempe ton fruit au feu : douze coups à Braisebec.", "braisebec"], ["garder", 15, "Encaisse quinze coups en défense : forge-toi."]],
	"echo": [["regle", 8, "Touche huit fois avec un tir Large : le son remplit tout.", {"taille": 1.5}], ["lieu", 12, "Fais sonner les coques creuses : douze coups au Cimetière.", "coques"], ["serie", 8, "Huit séries de trois coups en deux secondes : trouve le rythme."]],
	"gravite": [["regle", 8, "Touche huit fois avec un tir Lent : ce qui pèse avance sans hâte.", {"vitesse": 10.0}], ["haut", 10, "Frappe dix fois depuis les airs : la chute est ton alliée."], ["deferlante", 12, "Douze coups pendant ta Déferlante : que tout tombe vers toi."]],
	"brume": [["regle", 8, "Touche huit fois avec un tir Lent : la brume ne court pas.", {"vitesse": 10.0}], ["lieu", 12, "Parle aux Brumes : douze coups au Marais ou sur Caillou-du-Phare.", "marais caillou"], ["voler", 60, "Une minute de vol en tout : flotte."]],
	"lave": [["regle", 8, "Touche huit fois avec un tir Géant : la lave déborde.", {"taille": 2.0}], ["lieu", 12, "Retourne au volcan : douze coups à Braisebec.", "braisebec"], ["deferlante", 12, "Douze coups pendant ta Déferlante : entre en éruption."]],
	"cristal": [["regle", 8, "Touche huit fois avec une Lance : taille ta facette.", {"forme": 1}], ["lieu", 12, "Écoute la glace : douze coups sur Dent-de-Givre.", "givre"], ["jour", 20, "Vingt coups en plein jour : prends la lumière."]],
	"spore": [["regle", 8, "Touche huit fois avec une Boule : une spore est ronde.", {"forme": 0}], ["lieu", 12, "Rentre à la maison : douze coups à Mycélia.", "mycelia"], ["serie", 8, "Huit séries de trois coups en deux secondes : essaime."]],
	"astre": [["regle", 8, "Touche huit fois avec un tir Géant : un astre se voit de loin.", {"taille": 2.0}], ["nuit", 12, "Douze coups de nuit : le ciel regarde."], ["haut", 10, "Frappe dix fois depuis les airs : prends ta place là-haut."]],
}
## Niveau du fruit demandé pour chaque stade.
const NIVEAUX := {2: 3, 3: 6, 4: 10}


static func branches(fruit: String) -> PackedStringArray:
	var infos: Dictionary = Fruits.infos(fruit)
	var rang: int = Fruits.FAMILLES[infos["famille"]]["noms"].find(fruit.trim_prefix("Fruit "))
	return String(BRANCHES[infos["famille"]][maxi(rang, 0)]).split(" ")


static func nom_branche(fruit: String, i: int) -> String:
	return CARACTERES[branches(fruit)[i]]["nom"] + " " + fruit.trim_prefix("Fruit ")


static func prouesse(famille: String, stade: int) -> Dictionary:
	if stade < 2 or stade > 4:
		return {}
	var p: Array = PROUESSES[famille][stade - 2]
	return {"quoi": p[0], "nombre": p[1], "texte": p[2], "detail": p[3] if p.size() > 3 else null, "niveau": NIVEAUX[stade]}


## L'événement fait-il avancer cette prouesse ?
static func compte(p: Dictionary, quoi: String, infos: Dictionary) -> bool:
	match p["quoi"]:
		"regle":
			if quoi != "toucher":
				return false
			for id in p["detail"]:
				if not is_equal_approx(float(infos.get("regles", {}).get(id, -1)), float(p["detail"][id])):
					return false
			return true
		"lieu":
			return quoi == "toucher" and String(infos.get("ile", "?")) in String(p["detail"]).split(" ")
		"nuit":
			return quoi == "toucher" and infos.get("nuit", false)
		"jour":
			return quoi == "toucher" and not infos.get("nuit", true)
		"haut", "deferlante":
			return quoi == "toucher" and infos.get(p["quoi"], false)
	return quoi == p["quoi"]
