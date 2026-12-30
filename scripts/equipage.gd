extends RefCounted
## Les membres d'équipage qu'on peut recruter, leurs compétences et leur niveau.
## Chaque compétence (« bonus ») grandit de 25 % par niveau au-dessus de 1 (niveau max 5).
## Les marins gagnent de l'expérience quand le bateau coule un navire ennemi.
## Compétences : recharge (part du délai des canons en moins), reparation (coque/s),
## vitesse (part de vitesse en plus), degats_canon, soin (vie/s du joueur à bord),
## vigie (ennemis sur la boussole), fruit (élément) + degats_fruit : il attaque seul les navires ennemis.

const NIVEAU_MAX := 5
const XP_PAR_NIVEAU := 3

const MEMBRES := {
	"canonniere": {"tenue": "femmes/Soldier", "nom": "Lina la canonnière", "modele": "Knight",
		"parties_cachees": ["Knight_Helmet", "Knight_Cape"], "teinte": Color(1.0, 0.82, 0.65),
		"role": "les canons se rechargent plus vite", "bonus": {"recharge": 0.3}},
	"vigie": {"tenue": "femmes/Adventurer", "nom": "Ondine la vigie", "modele": "Mage",
		"parties_cachees": ["Mage_Hat"], "teinte": Color(0.7, 0.88, 1.0),
		"role": "les navires ennemis apparaissent sur la boussole", "bonus": {"vigie": 1.0}},
	"charpentier": {"tenue": "hommes/Farmer,Beach,Beach", "nom": "Pépin le charpentier", "modele": "Barbarian",
		"parties_cachees": ["Barbarian_Hat", "Barbarian_Round_Shield"], "teinte": Color(0.85, 0.95, 0.7),
		"role": "il répare la coque en mer et améliore les pièces au chantier", "bonus": {"reparation": 2.0}},
	"navigateur": {"tenue": "hommes/Adventurer", "nom": "Ferdinand le navigateur", "modele": "Knight",
		"parties_cachees": ["Knight_Helmet"], "teinte": Color(0.75, 0.8, 1.0),
		"role": "le bateau va plus vite", "bonus": {"vitesse": 0.1}},
	"cuisiniere": {"tenue": "femmes/Medieval", "nom": "Mamie Rose la cuisinière", "modele": "Mage",
		"parties_cachees": ["Mage_Hat", "Mage_Cape"], "teinte": Color(1.0, 0.85, 0.85),
		"role": "ses petits plats te soignent à bord", "bonus": {"soin": 2.0}},
	"tireuse": {"tenue": "femmes/Adventurer", "nom": "Sacha la tireuse d'élite", "modele": "Rogue",
		"parties_cachees": [], "teinte": Color(0.9, 0.9, 0.75),
		"role": "les boulets frappent plus fort", "bonus": {"degats_canon": 6.0}},
	"timonier": {"tenue": "hommes/Beach", "nom": "Yvon le naufragé", "modele": "Knight",
		"parties_cachees": ["Knight_Helmet", "Knight_Cape"], "teinte": Color(0.8, 0.75, 0.65),
		"role": "ancien timonier : bateau plus rapide et mieux entretenu",
		"bonus": {"vitesse": 0.05, "reparation": 1.0}},
	"nereide": {"tenue": "femmes/Soldier,Medieval", "nom": "Nérée de l'Orage", "modele": "Mage",
		"parties_cachees": [], "teinte": Color(1.0, 1.0, 0.7),
		"role": "porteuse du Fruit de l'Orage : elle foudroie les navires ennemis",
		"bonus": {"fruit": 1.0, "degats_fruit": 18.0}, "element": "foudre", "couleur": Color(1, 0.95, 0.35)},
	"kael": {"tenue": "hommes/Beach,Adventurer,Adventurer", "nom": "Kaël de la Braise", "modele": "Barbarian",
		"parties_cachees": ["Barbarian_Hat", "Barbarian_Round_Shield"], "teinte": Color(1.0, 0.75, 0.6),
		"role": "porteur du Fruit de la Braise : il incendie les navires ennemis",
		"bonus": {"fruit": 1.0, "degats_fruit": 22.0}, "element": "feu", "couleur": Color(1, 0.45, 0.15)},
	# Recrutée après trois rencontres (scenes/ennemis/amirale.gd).
	"severine": {"tenue": "femmes/Suit,Suit,Suit,Soldier_tresse", "nom": "Séverine Battant", "modele": "Rogue",
		"parties_cachees": [], "teinte": Color(1, 1, 1),
		"role": "l'ancienne amirale bat la mesure : canons et voiles suivent son tambour", "bonus": {"recharge": 0.15, "vitesse": 0.08, "degats_canon": 4.0}},
	# Archéologue, à la première pierre des « Pages de Pierre » (scripts/pages_de_pierre.gd).
	"philomene": {"tenue": "femmes/Adventurer,Worker,Worker,Adventurer_queue", "nom": "Philomène Strate", "modele": "Rogue",
		"parties_cachees": [], "teinte": Color(1, 1, 1),
		"role": "elle lit les vieux courants gravés dans la pierre : le bateau va plus vite", "bonus": {"vitesse": 0.06}},
}


static func infos(id: String) -> Dictionary:
	return MEMBRES.get(id, {})


static func chemin_modele(id: String) -> String:
	return "res://assets/personnages/%s.glb" % infos(id).get("modele", "Knight")


static func niveau_membre(id: String) -> int:
	return mini(NIVEAU_MAX, 1 + int(GameState.xp_equipage.get(id, 0)) / XP_PAR_NIVEAU)


## Valeur d'une compétence pour un membre, selon son niveau.
static func valeur(id: String, competence: String) -> float:
	var base: float = infos(id).get("bonus", {}).get(competence, 0.0)
	return base * (1.0 + 0.25 * (niveau_membre(id) - 1))


## Somme d'une compétence sur tout l'équipage recruté.
static func total(competence: String) -> float:
	var somme := 0.0
	for id in GameState.equipage:
		somme += valeur(id, competence)
	return somme
