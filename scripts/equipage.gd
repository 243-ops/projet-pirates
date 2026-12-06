extends RefCounted
## Les membres d'équipage qu'on peut recruter, et ce qu'ils font.
## Chacun est repéré par un identifiant (la clé). Le bateau lit ces données pour
## les montrer à bord ; leurs effets sont dans scenes/bateaux/barque.gd et la boussole.

const MEMBRES := {
	"canonniere": {
		"nom": "Lina la canonnière",
		"modele": "res://assets/personnages/Knight.glb",
		"parties_cachees": ["Knight_Helmet", "Knight_Cape"],
		"teinte": Color(1.0, 0.82, 0.65),
		"role": "les canons se rechargent bien plus vite",
	},
	"vigie": {
		"nom": "Ondine la vigie",
		"modele": "res://assets/personnages/Mage.glb",
		"parties_cachees": ["Mage_Hat"],
		"teinte": Color(0.7, 0.88, 1.0),
		"role": "les navires ennemis apparaissent sur la boussole",
	},
	"charpentier": {
		"nom": "Pépin le charpentier",
		"modele": "res://assets/personnages/Barbarian.glb",
		"parties_cachees": ["Barbarian_Hat", "Barbarian_Round_Shield"],
		"teinte": Color(0.85, 0.95, 0.7),
		"role": "il répare la coque pendant qu'on navigue",
	},
}


static func infos(id: String) -> Dictionary:
	return MEMBRES.get(id, {})
