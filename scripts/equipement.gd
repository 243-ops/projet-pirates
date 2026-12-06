extends RefCounted
## Les pièces des bateaux (vendues au chantier naval du port, puis améliorées jusqu'au niveau 5).
## Une pièce est le drapeau « piece_<bateau>_<id> » = son niveau.
## Les tenues et armes du joueur sont dans scripts/objets.gd.

## Chaque niveau de pièce : coque +15 %, canons +5 dégâts, voiles +6 % de vitesse.
const PIECES := {
	"coque": {"nom": "Coque", "prix": 80},
	"canons": {"nom": "Canons", "prix": 100},
	"voiles": {"nom": "Voiles", "prix": 70},
}
const NIVEAU_MAX_PIECE := 5


static func niveau_piece(bateau: int, id: String) -> int:
	return int(GameState.drapeaux.get("piece_%d_%s" % [bateau, id], 0))


## Prix pour passer la pièce au niveau suivant (plus cher sur un gros bateau).
static func prix_piece(bateau: int, id: String) -> int:
	return PIECES[id]["prix"] * bateau * (niveau_piece(bateau, id) + 1)
