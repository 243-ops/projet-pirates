extends RefCounted
## La légende du joueur : sa prime, son surnom et ses anciennes fiches de recherche.
## Rien n'est compté deux fois : la liste des exploits se lit dans l'état de la partie (`exploits()`), et la prime en est la somme.
## Une ancienne sauvegarde est donc rattrapée toute seule. scripts/amiraute.gd compare régulièrement et montre la nouvelle fiche.

const Iles = preload("res://scripts/iles.gd")
const Recit = preload("res://scripts/recit.gd")

## Montants où l'Amirauté imprime une nouvelle fiche. Le rang (0 = inconnu) dit aussi qui elle envoie.
const PALIERS := [500, 2500, 8000, 20000, 45000, 90000, 170000, 300000, 600000, 1200000]
const RANGS := ["Inconnu des registres", "À surveiller", "Fauteur de troubles", "Pirate déclaré", "Menace des ports", "Terreur des patrouilles",
	"Bête noire de l'Amirauté", "Légende des neuf mers", "Priorité des amiraux", "Tempête vivante", "L'insaisissable légende"]
## Le surnom suit la façon de jouer : un nom par genre, et par grandeur de légende.
const SURNOMS := {
	"canon": ["Poudre-aux-Doigts", "Brise-Coques", "Tonnerre-du-Large"],
	"combat": ["Poing-Levé", "Tombe-les-Chefs", "Lame-des-Neuf-Mers"],
	"coeur": ["Main-Tendue", "Cœur-Franc", "Pavillon-des-Petits"],
	"voyage": ["Boussole-Folle", "Mille-Rivages", "Bout-du-Monde"],
	"recit": ["Oreille-Fine", "Voix-des-Cloches", "Mémoire-des-Mers"],
	"clemence": ["Lame-au-Fourreau", "Main-Clémente", "Grâce-des-Tempêtes"],
}
## Chef d'île → ce que l'Amirauté écrit, et le prix qu'elle y met.
const CHEFS := {
	"mycelia": ["a chassé Dame Amanite de Mycélia", 2500], "marais": ["a soufflé les lanternes du Veilleur Noyé", 4000],
	"braisebec": ["a éteint la forge d'Henrik Cœur-de-Forge", 6000], "givre": ["a fait fondre Mordgel", 8000],
	"coques": ["a renvoyé l'Amiral Vert-de-Gris au fond", 11000], "orvelane": ["a déraciné le Baron Ronce", 15000], "valcendre": ["a fait taire le Marteleur de Valcendre", 20000],
	"sablier": ["a arrêté les pendules du Marchand d'Heures", 14000], "perchoir": ["a rendu ses vents à Haut-Perchoir", 16000],
	"dormeuse": ["a délivré la Vieille Dormeuse de Maître Rabot", 18000], "aubemer": ["a fait taire la Commodore Sourdine", 60000],
}
## Drapeau → [ce qui est écrit, montant, genre].
const FAITS := {
	"navire_bandit_coule": ["a coulé la Murène Noire sans permission", 700, "canon"],
	"phare_caillou": ["a rallumé un phare que l'Amirauté voulait éteint", 3000, "coeur"],
	"couronne_orvelane_prise": ["a pris place sur le trône d'Orvelane", 40000, "recit"],
	"couronne_orvelane_partagee": ["partage le trône d'Orvelane", 36000, "recit"],
	"couronne_orvelane_rendue": ["a rendu sa couronne au peuple d'Orvelane", 34000, "coeur"],
	"couronne_valcendre_prise": ["a coiffé la couronne encore chaude de Valcendre", 40000, "recit"],
	"couronne_valcendre_partagee": ["partage le feu de Valcendre", 36000, "recit"],
	"couronne_valcendre_rendue": ["a refondu la couronne de Valcendre pour ses Maîtres", 34000, "coeur"],
	"cachet_ouvreuse": ["a convaincu une notaire du Registre d'ouvrir ses enveloppes", 7000, "clemence"],
	"cachet_bannie": ["a gardé le sceau d'une notaire du Registre", 7000, "combat"],
	"vauclair_copiste": ["a mis un comte du Registre aux travaux d'écriture", 6000, "clemence"],
	"vauclair_banni": ["a chassé d'Orvelane un comte du Registre", 6000, "combat"],
	"fanal_orvelane": ["a rallumé le fanal d'Orvelane", 4000, "coeur"],
	"ami_du_vent": ["s'entend trop bien avec le vent", 2500, "voyage"],
	"ami_de_la_mer": ["murmure à l'oreille d'une île vivante", 3000, "voyage"],
	"mer_chante": ["a rendu sa voix à la mer", 90000, "recit"],
	"mer_libre": ["a brisé la Cloche-Mère", 90000, "recit"],
	"verite_criee": ["a crié dans tous les ports une vérité interdite", 60000, "recit"],
	"livre_cherche": ["cherche un livre qui n'existe pas (officiellement)", 45000, "recit"],
	"battant_1": ["a tenu la mesure face à l'Amirale Battant", 5000, "combat"],
	"battant_2": ["a fait reculer l'Amirale Battant", 15000, "combat"],
	"battant_vaincue": ["a brisé les tambours de l'Amirale Battant", 50000, "combat"],
	"battant_epargnee": ["a laissé partir l'Amirale Battant", 40000, "clemence"],
	"battant_ralliee": ["a volé une amirale à l'Amirauté", 80000, "clemence"],
}
## Compteur → [ce qui est écrit (%d), montant par unité, genre].
const COMPTES := {
	"pages_de_pierre": ["a lu %d pierres interdites", 900, "recit"],
	"pillards_coules": ["a envoyé %d pillards par le fond", 90, "canon"],
	"amiraute_coules": ["a coulé %d navires de l'Amirauté", 1800, "canon"],
	"escouades_vaincues": ["a mis en déroute %d escouades de l'Amirauté", 900, "combat"],
}


## Tout ce que l'Amirauté sait : clé → [phrase, montant, genre].
static func exploits() -> Dictionary:
	var d: Dictionary = GameState.drapeaux
	var liste := {}
	for id in CHEFS:
		if d.get("chef_" + id, false):
			liste["chef_" + id] = [CHEFS[id][0], CHEFS[id][1], "combat"]
	for f in FAITS:
		if d.get(f, false):
			liste[f] = FAITS[f]
	for c in COMPTES:
		var n := int(GameState.compteurs.get(c, 0))
		if n > 0:
			liste[c] = [COMPTES[c][0] % n if n > 1 else _au_singulier(c), COMPTES[c][1] * n, COMPTES[c][2]]
	var vues := 0
	for id in Iles.ILES:
		if id != "depart" and d.get("visite_" + id, false):
			vues += 1
	if vues > 0:
		liste["visites"] = ["a débarqué sur %d îles sans payer le droit de port" % vues if vues > 1 else "a débarqué sans payer le droit de port", 120 * vues, "voyage"]
	var aidees := 0
	for m in GameState.missions:
		if GameState.etat_mission(m) == GameState.MISSION_FINIE:
			aidees += 1
	if aidees > 0:
		liste["aides"] = ["a aidé %d habitants sans formulaire" % aidees if aidees > 1 else "a aidé quelqu'un sans formulaire", 150 * aidees, "coeur"]
	var etape := maxi(0, Recit.rang(str(d["saga"]))) if d.has("saga") else 0
	if etape > 0:
		liste["saga"] = ["fait sonner des cloches interdites", 400 * etape, "recit"]
	return liste


static func _au_singulier(c: String) -> String:
	return {"pages_de_pierre": "a lu une pierre interdite", "pillards_coules": "a envoyé un pillard par le fond", "amiraute_coules": "a coulé un navire de l'Amirauté",
		"escouades_vaincues": "a mis en déroute une escouade de l'Amirauté"}[c]


static func fiche() -> Dictionary:
	if not GameState.drapeaux.get("renommee") is Dictionary:
		GameState.drapeaux["renommee"] = {"prime": 0, "connus": {}, "anciennes": []}
	return GameState.drapeaux["renommee"]


## Compare avec ce qui était déjà connu. Rend {"gain", "raison", "palier"} ; "palier" vrai = nouvelle fiche à montrer.
static func actualiser() -> Dictionary:
	var f := fiche()
	var connus: Dictionary = f["connus"]
	var gain := 0
	var raison := ""
	var plus := 0
	var liste := exploits()
	for cle: String in liste:
		var e: Array = liste[cle]
		var avant := int(connus.get(cle, 0))
		if int(e[1]) > avant:
			gain += int(e[1]) - avant
			if int(e[1]) - avant > plus:
				plus = int(e[1]) - avant
				raison = e[0]
			connus[cle] = int(e[1])
	if gain == 0:
		return {"gain": 0, "raison": "", "palier": false}
	var rang_avant := rang()
	# La légende ne baisse jamais, même si le jeu change plus tard ses montants.
	f["prime"] = int(f["prime"]) + gain
	var nouveau := rang() > rang_avant
	if nouveau:
		f["anciennes"].append({"rang": rang(), "prime": prime(), "surnom": surnom(), "raison": raison})
	return {"gain": gain, "raison": raison, "palier": nouveau}


static func prime() -> int:
	return int(fiche()["prime"])


static func rang() -> int:
	var p := prime()
	var r := 0
	for palier in PALIERS:
		if p >= palier:
			r += 1
	return r


static func titre_du_rang() -> String:
	return RANGS[rang()]


## Le genre où le joueur a gagné le plus.
static func style() -> String:
	var sommes := {}
	for e: Array in exploits().values():
		sommes[e[2]] = int(sommes.get(e[2], 0)) + int(e[1])
	var meilleur := "voyage"
	var plus := 0
	for g in sommes:
		if sommes[g] > plus:
			plus = sommes[g]
			meilleur = g
	return meilleur


static func surnom() -> String:
	var r := rang()
	return "" if r == 0 else SURNOMS[style()][0 if r < 4 else 1 if r < 7 else 2]


## 1234567 → « 1 234 567 ».
static func en_chiffres(n: int) -> String:
	var s := str(n)
	var r := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			r += " "
		r += s[i]
	return r


## [îles délivrées, îles à délivrer] parmi celles que le joueur peut connaître.
static func liberte() -> Array:
	var libres := 0
	var total := 0
	for id in CHEFS:
		if id == "aubemer" and not Iles.connues().has(id):
			continue
		total += 1
		if GameState.drapeaux.get("chef_" + id, false):
			libres += 1
	return [libres, total]


## Les marins ont leur propre fiche, bien plus petite : membre → montant.
static func prime_du_marin(id: String) -> int:
	var part := 0.02 + 0.03 * float(absi(id.hash()) % 10) / 9.0
	return maxi(10, int(prime() * part / 10.0) * 10)


const PLAINTES := ["« Seulement ? Ils ont oublié un zéro. »", "« Et le portrait, tu as vu le portrait ? On dirait un navet. »", "« Je veux parler à l'imprimeur. »",
	"« Ma mère va encadrer la sienne. »", "« Je vaux au moins le double, avec le chapeau. »", "« Bon. C'est plus que mon cousin. »"]


static func plainte(id: String) -> String:
	return PLAINTES[(absi(id.hash()) + rang()) % PLAINTES.size()]


## Ce que chuchotent les habitants quand le pirate s'approche ("" tant qu'il est inconnu).
static func murmure() -> String:
	var r := rang()
	if r == 0:
		return ""
	var s := surnom()
	if r < 3:
		return ["« Attends… ta tête me dit quelque chose. »", "« Dis, ce n'est pas toi, sur l'affiche du port ? »"].pick_random()
	if r < 6:
		return ["« %s ! Chez nous ! »" % s, "« On raconte que %s ne dort jamais. »" % s, "« Baisse la voix : c'est %s. »" % s].pick_random()
	return ["« %s en personne… Les enfants jouent à être toi, tu sais. »" % s, "« Le jour où %s est passé par ici, on s'en souviendra. »" % s,
		"« Tant que %s navigue, l'Amirauté dort mal. »" % s].pick_random()
