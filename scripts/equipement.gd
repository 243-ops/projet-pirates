extends RefCounted
## Les équipements du joueur (vendus par le forgeron) et les pièces des bateaux
## (vendues au chantier naval du port, puis améliorées jusqu'au niveau 5).
## Un équipement acheté est le drapeau « equip_<id> » ; une pièce est « piece_<bateau>_<id> » = son niveau.

const JOUEUR := {
	"bottes": {"nom": "Bottes de marin (+15 % de vitesse)", "prix": 120},
	"veste": {"nom": "Veste de cuir (+30 de vie)", "prix": 150},
	"gants": {"nom": "Gants de pirate (+20 % de dégâts du pouvoir)", "prix": 200},
}

## Chaque niveau de pièce : coque +15 %, canons +5 dégâts, voiles +6 % de vitesse.
const PIECES := {
	"coque": {"nom": "Coque", "prix": 80},
	"canons": {"nom": "Canons", "prix": 100},
	"voiles": {"nom": "Voiles", "prix": 70},
}
const NIVEAU_MAX_PIECE := 5


static func a(id: String) -> bool:
	return GameState.drapeaux.get("equip_" + id, false)


static func niveau_piece(bateau: int, id: String) -> int:
	return int(GameState.drapeaux.get("piece_%d_%s" % [bateau, id], 0))


## Prix pour passer la pièce au niveau suivant (plus cher sur un gros bateau).
static func prix_piece(bateau: int, id: String) -> int:
	return PIECES[id]["prix"] * bateau * (niveau_piece(bateau, id) + 1)
