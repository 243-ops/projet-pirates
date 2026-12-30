extends RefCounted
## Les peuples de l'archipel : univers original, un peuple par mer ou par grande île.
## peaux / cheveux : couleurs proposées à la création. stats : petit avantage (voir GameState.stat()).
## « traits » : signes du corps, construits dans scripts/apparence.gd (_traits).

const PEUPLES := {
	"alizeen": {
		"nom": "Alizéens", "pays": "Mer des Alizés",
		"description": "Gens des ports et du vent. On en croise sur tous les quais, dans tous les métiers.",
		"stats": {"xp": 0.1}, "avantage": "Curiosité : +10 % d'expérience",
		"peaux": [Color("f2c7a5"), Color("dda57c"), Color("c08457"), Color("96613c"), Color("6d4329"), Color("4a2d1e")],
		"cheveux": [Color("2a1a12"), Color("5a3520"), Color("8c5a2e"), Color("d0a254"), Color("a03c1c"), Color("b9b4ab")],
	},
	"lanternois": {
		"nom": "Lanternois", "pays": "Mer des Brumes",
		"description": "Nés dans le brouillard du marais. Leurs taches luisent la nuit, leurs voiles d'oreille sentent la pluie.",
		"stats": {"garde": 15.0}, "avantage": "Grand souffle : +15 de garde",
		"peaux": [Color("8fb3a8"), Color("6d9a96"), Color("4f7f86"), Color("7c8fae"), Color("56698c"), Color("a5bd93")],
		"cheveux": [Color("16262c"), Color("23505a"), Color("2f7f78"), Color("d8efe2"), Color("4b3a6b"), Color("81a03c")],
	},
	"cendreux": {
		"nom": "Cendreux", "pays": "Mer de Cendre",
		"description": "Le volcan coule dans leurs veines : cornes de basalte, fissures de braise et caractère assorti.",
		"stats": {"degats_pouvoir": 0.08}, "avantage": "Sang de braise : +8 % aux pouvoirs",
		"peaux": [Color("6f5a57"), Color("4b4143"), Color("8f4a38"), Color("b0674b"), Color("5a2f2c"), Color("8b8280")],
		"cheveux": [Color("171213"), Color("c23a15"), Color("ec8a22"), Color("6b1513"), Color("d9d2cb"), Color("4a3a37")],
	},
	"givrin": {
		"nom": "Givrins", "pays": "Mer de Givre",
		"description": "Peuple patient du glacier. Des cristaux leur poussent sur le front, un par hiver traversé.",
		"stats": {"defense": 5.0}, "avantage": "Peau de glace : +5 de défense",
		"peaux": [Color("cfe2ee"), Color("a9c9e0"), Color("86aed0"), Color("b9b8dc"), Color("7089b4"), Color("e6e4ea")],
		"cheveux": [Color("f3f7fb"), Color("b5dcf2"), Color("5e93c6"), Color("2b3f63"), Color("cdbfe8"), Color("8a97a5")],
	},
	"mycelien": {
		"nom": "Mycéliens", "pays": "Mycélia",
		"description": "Mi-gens, mi-forêt. Un chapeau pousse, un autre tombe : c'est ainsi qu'ils comptent les années.",
		"stats": {"vie": 15.0}, "avantage": "Racines solides : +15 de vie",
		"peaux": [Color("d9cbb2"), Color("b7a3c4"), Color("9bae86"), Color("c69c8b"), Color("8a7698"), Color("6f8268")],
		"cheveux": [Color("6d3a7c"), Color("a83e4c"), Color("4d6a35"), Color("e0d2b4"), Color("37294a"), Color("c9813c")],
	},
	"corallin": {
		"nom": "Corallins", "pays": "Mer des Naufrages",
		"description": "Leurs ancêtres ont dormi dans les épaves. Le corail a poussé, eux se sont réveillés.",
		"stats": {"degats_arme": 3.0}, "avantage": "Poigne de récif : +3 de dégâts à l'arme",
		"peaux": [Color("e3a08f"), Color("c97a7c"), Color("7fb3b0"), Color("5c8f9c"), Color("d9b79a"), Color("94566c")],
		"cheveux": [Color("1f4a55"), Color("e2604f"), Color("f0a07c"), Color("f3e6d3"), Color("5a2748"), Color("2fa39a")],
	},
	"aigrette": {
		"nom": "Aigrettes", "pays": "Récif des Mouettes",
		"description": "Une huppe de plumes, l'oreille fine et le pied léger. Ne volent pas, mais détestent qu'on le rappelle.",
		"stats": {"vitesse": 0.05}, "avantage": "Pied léger : +5 % de vitesse",
		"peaux": [Color("f0d2b0"), Color("d3a071"), Color("a8744c"), Color("7b5038"), Color("cbb3a8"), Color("55382b")],
		"cheveux": [Color("f2efe6"), Color("33526e"), Color("c0572c"), Color("2b2b30"), Color("d9b13f"), Color("5f8a5a")],
	},
}


static func infos(id: String) -> Dictionary:
	return PEUPLES.get(id, PEUPLES["alizeen"])


## Peuple des habitants et des marins, d'après leur nom (ceux qui n'y sont pas sont Alizéens).
const HABITANTS := {
	"Philomène Strate": "corallin",
	"Zacharie Rase-Mottes": "aigrette",
	"Rosmonde Guette": "lanternois",
	"Ondine la vigie": "aigrette", "Brutus le forgeron": "cendreux", "Mélisse l'herboriste": "mycelien",
	"Hector le pêcheur": "corallin", "Capucine": "lanternois", "Barnabé le porteur": "givrin",
	"Nérée de l'Orage": "lanternois", "Kaël de la Braise": "cendreux", "Sacha la tireuse d'élite": "corallin",
	"Oriane la cueilleuse": "mycelien", "Tobie": "mycelien", "Une voyageuse": "aigrette",
	"Gontran l'affûteur": "cendreux", "Barnabé le docker": "corallin", "Nella la cartographe": "aigrette",
	"Maël le calfat": "corallin", "Firmin l'allumeur": "lanternois", "Brunehaut l'enclume": "cendreux",
	"Aldric": "cendreux", "Siv la trappeuse": "givrin", "Vieux Torv": "givrin", "Octave le récupérateur": "corallin",
	"Fauvine la vannière": "aigrette", "Vieux Tramontan": "aigrette", "Milo Courant-d'Air": "aigrette",
	"Isarine la veilleuse": "lanternois", "Tamarek le puisatier": "cendreux",
	"Grand-mère Sénée": "corallin", "Olmo le gratteur": "corallin", "Tibelle": "corallin",
}
## Peuple des bandits selon le thème de l'île (environ deux sur trois ; les autres viennent d'ailleurs).
const BANDITS := {"pitons": "aigrette", "champignons": "mycelien", "marais": "lanternois", "volcan": "cendreux", "glacier": "givrin"}
