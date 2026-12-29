extends RefCounted
## Les maisons à vendre (scenes/world/logis.gd), chez l'agent immobilier.

const LOGEMENTS := {
	"bleue": {"nom": "La Maison bleue", "prix": 400, "ou": "Île du Départ, rue commerçante",
		"texte": "Au bout de la rue, entre le barbier et la plage. Cheminée qui tire bien, voisins qui chantent faux."},
	"verte": {"nom": "Le Cottage vert", "prix": 650, "ou": "Île du Départ, village",
		"texte": "Au calme, derrière le puits. Un peu plus d'espace, et le chant des mouettes au réveil."},
	"orvel": {"nom": "La Demeure d'Orvel", "prix": 1600, "ou": "Orvelane, place de Port-Orvel",
		"texte": "Pignon sur la grand-place, hauts plafonds, assez de murs pour tous tes trophées."},
}
