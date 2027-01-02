extends RefCounted
## La couronne de Valcendre : toutes les données de la quête « La Couronne refondue », jouée par scripts/couronne.gd (mêmes champs que orvelane.gd).
## Ici, l'ancienne couronne est fondue à chaque règne pour couler la nouvelle : les quatre voix donnent le métal, l'eau, le moule et le feu.

const ILE := "valcendre"
const NOM := "Valcendre"
const TITRE := "La Couronne refondue"
const CONDITION := "mission:marteleur,mission:events_valcendre"
const REGENT := "Honorine Braseval, la doyenne des Maîtres"
const COUR := Vector2(7.5, 15.0)
const BATAILLE := Vector2(0.0, 14.0)
const PORTE := Vector3(0.0, 1.3, -1.3)
## Ce qui confond la notaire : le trésor de la grotte (les poinçons des premiers Maîtres), à la place d'une page de pierre.
const PREUVE := "coffre_grotte_valcendre"

const APPEL := ["Parle bas. Elle a l'oreille fine, et le cachet facile.",
	"Maître Sixtine Cachet, notaire du Registre. Elle est entrée ce matin, elle a versé trois gouttes de cire grise, et mes fours se sont tus.",
	"Elle dit que Valcendre n'a jamais été scellé. Que sans sceau, un royaume n'est qu'un terrain. En pente, en plus.",
	"Chez nous, la couronne ne s'hérite pas : on la fond et on la recoule à chaque règne. Il y faut quatre voix. L'Enclume, l'Eau, la Vigne et la Montagne.",
	"Vingt ans qu'on se chamaille entre Maîtres. Toi, tu n'es d'aucun atelier. Veux-tu demander ces voix, et te présenter ?"]
const APPEL_CHOIX := ["Je me présente.", "Pas encore."]
const APPEL_OUI := ["Ferréol à l'Enclume, Clotaire aux Cent-Marches, Anthelme au clos, Isaure à la Veille.",
	"Chacun donnera sa part de la couronne : le métal, l'eau, le moule, le feu. À toi de voir si tu l'obtiens avec du cœur, des poings ou des écus."]
const ATTENTE := ["Il manque encore des voix. Et le four refroidit, tu sais.",
	"Elle a scellé la cafetière. La CAFETIÈRE."]

const VOIX := {
	"enclume": {"nom": "La voix de l'Enclume", "qui": "Ferréol, le maître-fondeur", "lieu": [-262, -36], "blason": Color(0.3, 0.11, 0.04),
		"lignes": ["Tu entends ? Rien. C'est ça, le problème. Une forge qui se tait, c'est un cœur qui s'arrête.",
			"La notaire a pris nos poinçons. Chaque Maître a le sien, il le frappe dans tout ce qu'il fait. Sans poinçon, une lame n'est à personne.",
			"Je donne le métal de la couronne à qui nous rend notre signature. Comment tu t'y prends ?"],
		"voies": {
			"coeur": {"choix": "Je retrouverai vos poinçons.", "genre": "ramasser", "nombre": 5, "modele": "medaillon", "libelle": "un poinçon de maître", "quete": "Les poinçons des Maîtres",
				"oui": ["Cinq poinçons. Elle les a jetés par la fenêtre, un par un, en les comptant. Cherche dans la ville, sous les gradins."],
				"places": [[-290, -20], [-250, -70], [-300, -62], [-238, -12], [-262, 2]],
				"merci": ["Le marteau d'Odile. L'étoile de Bruno. Et le mien… avec mes marques de dents, j'avais six ans.", "Voilà le cuivre et l'or de la couronne. L'Enclume parlera pour toi."]},
			"force": {"choix": "Je chasse ses clercs.", "genre": "combat", "nombre": 5, "ou": [-312, -58], "quete": "Les clercs du quai",
				"cri": "Clercs : « Cette ville n'est pas signée ! On ne passe pas ! »",
				"oui": ["Cinq clercs barrent la montée du port, et ils cachettent les charrettes. Fais-leur entendre du métal."],
				"merci": ["J'ai reconnu le bruit : un clerc sur une enclume, ça sonne creux.", "Tu frappes juste. Voilà le métal, et voilà ma voix."]},
			"negoce": {"choix": "Je t'apporte de quoi en frapper d'autres.", "genre": "apporter", "materiaux": {"fer": 5, "charbon": 4}, "quete": "Des poinçons tout neufs",
				"oui": ["Cinq minerais de fer, quatre charbons. Avec ça, je retaille un poinçon pour chaque Maître d'ici ce soir."],
				"merci": ["Du bon fer. Sens-moi ça. Non, vraiment, sens.", "Tu sais ce que vaut un outil. L'Enclume parlera pour toi."]}}},
	"eau": {"nom": "La voix de l'Eau", "qui": "Clotaire, le fontainier", "lieu": [26, 211], "blason": Color(0.03, 0.2, 0.24),
		"lignes": ["Écoute la noria. Elle grince en fa, d'habitude. Là, elle grince en rien du tout.",
			"On a scellé mes vannes, et emporté les manivelles. « L'eau sans compteur est une fuite », il paraît.",
			"Or une couronne, ça se trempe. Pas d'eau, pas de couronne. Alors ?"],
		"voies": {
			"coeur": {"choix": "Je rapporte les manivelles.", "genre": "ramasser", "nombre": 5, "modele": "manivelle", "libelle": "une manivelle de vanne", "quete": "Les manivelles des Cent-Marches",
				"oui": ["Elles ont roulé de marche en marche, autour des rizières. Il y en a cinq. Attention, ça glisse."],
				"places": [[-34, 236], [44, 240], [-8, 264], [54, 206], [30, 184]],
				"merci": ["Un quart de tour… encore un… Ah ! Elle redescend ! Cent marches, et pas une de sèche !", "Je garde l'eau la plus froide pour ta couronne. L'Eau parlera pour toi."]},
			"force": {"choix": "Je fais couler les jaugeurs.", "genre": "combat", "nombre": 6, "ou": [34, 180], "quete": "Les jaugeurs des rizières",
				"cri": "Jaugeurs : « Un seau par foyer ! Le reste appartient au Registre ! »",
				"oui": ["Six jaugeurs, en haut des rizières. Ils mesurent mon eau avec une règle. Une RÈGLE."],
				"merci": ["J'en ai vu passer deux dans le canal. Ils flottaient bien.", "L'eau va où elle veut, toi aussi. Tu as notre voix."]},
			"negoce": {"choix": "Je paie une roue neuve.", "genre": "apporter", "materiaux": {"bois_flotte": 6, "fer": 3}, "quete": "Une roue pour la noria",
				"oui": ["Une roue sans vanne, sans scellé, sans rien ! Six bois flottés, trois minerais de fer, et l'eau passe au-dessus d'eux."],
				"merci": ["Regarde-la tourner ! Ils ont scellé la porte, on passe par le toit.", "C'est malin, et c'est bien payé. L'Eau parlera pour toi."]}}},
	"vigne": {"nom": "La voix de la Vigne", "qui": "Anthelme, le vigneron", "lieu": [-132, 168], "blason": Color(0.2, 0.03, 0.13),
		"lignes": ["Assieds-toi. Non, pas là, c'est un cep. Là.",
			"Le moule de la couronne se taille dans le plus vieux sarment du clos. Depuis toujours. Ça donne au métal un petit goût de prune.",
			"La notaire veut arracher la vigne : « pas de titre de propriété ». Alors, qu'est-ce que tu fais pour elle ?"],
		"voies": {
			"coeur": {"choix": "Je vendange avec toi.", "genre": "ramasser", "nombre": 6, "modele": "grappe", "libelle": "une grappe de braise", "quete": "Les grappes de braise",
				"oui": ["Six grappes de braise, entre les rangs. Elles ne mûrissent que sur la cendre, et jamais là où on les attend."],
				"places": [[-160, 190], [-104, 186], [-150, 140], [-120, 206], [-172, 160], [-98, 150]],
				"merci": ["Goûte. Alors ? … Oui, je sais. On ne parle plus pendant une minute, c'est normal.", "Je taille ton moule cette nuit. La Vigne parlera pour toi."]},
			"force": {"choix": "Personne n'arrachera rien.", "genre": "combat", "nombre": 5, "ou": [-98, 138], "quete": "Les arracheurs du clos",
				"cri": "Arracheurs : « Cette vigne n'a pas de papiers ! »",
				"oui": ["Ils sont cinq, au nord du clos, avec des pioches. Et pas une seule bonne manière."],
				"merci": ["Ils ont laissé les pioches. Je m'en servirai pour planter.", "Tu as gardé les racines, tu auras le moule. Et ma voix."]},
			"negoce": {"choix": "J'achète ta récolte d'avance.", "genre": "apporter", "or": 500, "quete": "Le vin de l'an prochain",
				"oui": ["Cinq cents pièces pour un vin qui n'existe pas encore ? Avec ça, j'ai un acheteur, donc un titre. Elle va s'étouffer."],
				"merci": ["Signé, daté, taché de vin : l'acte parfait.", "Tu paies pour demain. C'est rare. La Vigne parlera pour toi."]}}},
	"montagne": {"nom": "La voix de la Montagne", "qui": "Isaure, la veilleuse du volcan", "lieu": [52, 62], "blason": Color(0.4, 0.06, 0.02),
		"lignes": ["Pose ta main sur la roche. Elle bat. Lentement, mais elle bat.",
			"Le feu d'une couronne ne vient pas d'un briquet. On descend une braise du volcan jusqu'à la cour, et elle ne doit pas mourir en route.",
			"La notaire a fait garder le sentier. Comment la braise passera-t-elle ?"],
		"voies": {
			"coeur": {"choix": "Dans mes mains, en courant.", "genre": "course", "nombre": 1, "temps": 110, "ou": [46, 70], "quete": "La braise du volcan", "libelle": "la braise du volcan",
				"oui": ["Elle est là, près de ma lunette. Dès que tu la prends, elle refroidit. Cours jusqu'à la cour du palais, et ne te retourne pas."],
				"merci": ["La montagne a grondé, quand la cour s'est allumée. Un grondement content. J'ai l'oreille.", "Le feu t'a suivi. La Montagne parlera pour toi."]},
			"force": {"choix": "Par le sentier, que je vais dégager.", "genre": "combat", "nombre": 6, "ou": [-24, 92], "quete": "Le sentier de la braise",
				"cri": "Gardes du sentier : « Éteignez-moi cette montagne ! »",
				"oui": ["Six hommes au-dessus du col, avec des seaux d'eau. Contre un volcan. Je te laisse juger."],
				"merci": ["Ils ont renversé leurs seaux sur leurs bottes. Le sentier est à nous.", "Tu ouvres la route, le feu la prend. Tu as notre voix."]},
			"negoce": {"choix": "J'offre des coffrets à braise.", "genre": "apporter", "materiaux": {"cuivre": 5, "cuir": 3}, "quete": "Des coffrets à braise",
				"oui": ["Cinq minerais de cuivre, trois cuirs : j'en fais un coffret qui garde le feu une nuit entière. On le passera sous leur nez."],
				"merci": ["Le garde a demandé ce qu'il y avait dedans. « Mon dîner. » Il fumait un peu, mon dîner.", "C'est bien pensé. La Montagne parlera pour toi."]}}},
}

const SURNOMS := {"coeur": "Main-Tiède", "force": "Cogne-Clair", "negoce": "Juste-Poids"}
const COMMENTAIRES := {
	"coeur": "Ils t'appellent « Main-Tiède », dans les ateliers. Chez nous, c'est un très beau nom.",
	"force": "Ils t'appellent « Cogne-Clair », dans les ateliers. On respecte ceux qui frappent une seule fois.",
	"negoce": "Ils t'appellent « Juste-Poids », dans les ateliers. La balance a hoché la tête."}

const COMTE := {"nom": "Maître Sixtine Cachet", "chef": "cachet", "vie": 1150, "degats": 28,
	"lignes": ["Maître Cachet, notaire. Ne touchez à rien, c'est encore chaud.",
		"Voyez-vous, je ne détruis pas. Je ferme. Une porte, un four, un pays : tout finit par tenir dans une enveloppe.",
		"Posez votre pouce ici. Une petite empreinte, mille cinq cents pièces, et Valcendre ne vous aura jamais connu."],
	"choix": ["Je ne signe pas.", "Et si on ouvrait l'enveloppe ?"],
	"reponses": [["Tout le monde signe. C'est une question de température."],
		["Voyons. Personne n'ouvre JAMAIS l'enveloppe.", "… Que savez-vous de l'enveloppe ?"]]}

const CONSEIL := ["Quatre voix. Le métal, l'eau, le moule et le feu. J'ai dû m'asseoir.", "%s",
	"La notaire a fait fermer la cour. Elle verse de la cire devant la grande porte, à la louche.",
	"C'est toi qui te présentes. Comment veux-tu en finir ?"]
const CONSEIL_CHOIX := ["Devant tous les Maîtres : au vote !", "Un marteau, un sceau, elle et moi.", "Je vais prouver que Valcendre est signé."]
const CONSEIL_REPONSES := [
	["Les Maîtres votent à coups de marteau. Quatre coups pour toi. Elle va demander un nouveau comptage, à sa manière."],
	["Sa cire colle aux bottes, et son sceau tombe de haut. Ne reste jamais deux fois au même endroit."],
	["Les poinçons des premiers Maîtres, gravés dans la roche ! Plus vieux que son Registre, et bien plus profonds.", "Ses clercs ont vu. Regarde : ils retirent leurs gants, ils s'en vont. Elle est toute seule avec sa bougie."]]
const SANS_PREUVE := ["Je te crois. Mais une notaire, ça veut voir. Les premiers Maîtres ont laissé leurs poinçons au fond de la vieille mine.",
	"Les Veines de Cuivre, au nord du palais. Va jusqu'au coffre, tout au bout. Sinon, choisis le vote ou l'épée."]
const VAGUES := [6, 7]
const CRI := "Maître Cachet : « Un vote à main levée ? Parfait. Messieurs, scellez-moi toutes ces mains. »"
const CRI_DUEL := "Maître Cachet : « Bien. Nous allons clore votre dossier. »"

const JUGEMENT := ["Ma cire… elle est froide. Elle n'avait jamais été froide.",
	"Vous vouliez ouvrir l'enveloppe ? La voici. Chacun de nous en reçoit une. Il n'y a rien dedans. Jamais.",
	"Nous scellons des enveloppes vides, pour que personne ne remarque qu'elles le sont. Vingt royaumes. Vingt enveloppes.",
	"Alors, Majesté ou ce que vous voudrez… que fait-on de la notaire ?"]
const JUGEMENT_CHOIX := ["Tu ouvriras tout ce que tu as fermé.", "Pars, et laisse ton sceau."]
const JUGEMENT_REPONSES := [["Tout rouvrir ? Il me faudra un couteau, et une vie. … J'ai un couteau."],
	["Tenez. Il pèse lourd, vous verrez. Ils enverront quelqu'un qui n'a pas besoin de cire."]]
const JUGEMENT_FAITS := ["cachet_ouvreuse", "cachet_bannie"]

const TRONE := ["Pousse la porte, la cire a fondu. Et recule d'un pas quand ça souffle.", "Le four est à blanc. On n'attend plus que toi."]
const SALLE := ["L'Enclume a donné le métal. L'Eau a donné la trempe. La Vigne a donné le moule. La Montagne a donné le feu.",
	"Elle est sortie du four ce matin. L'or de tous ceux d'avant, et une tête qui n'a encore servi à personne.",
	"Chez nous, qui la reçoit en fait ce qu'il veut. Même la refondre. Alors ?"]
const SALLE_CHOIX := ["Je la porte.", "Je la partage avec Honorine.", "Je la rends aux Maîtres."]
const DECISIONS := [
	{"cle": "prise", "fait": "couronne_valcendre_prise", "objet": "tete_6_valcendre", "message": "%s %s règne sur Valcendre !",
		"paroles": ["Penche-toi. Elle est encore tiède, c'est bon signe.", "Maîtres de Valcendre, rallumez TOUT !"],
		"apres": ["Majesté, la cafetière remarche. C'est le plus beau jour de mon règne. Enfin, du tien.", "Je garde les fours, tu gardes le cap. Ne laisse pas refroidir."],
		"salut": "Le garde frappe deux fois sa poitrine : « Majesté ! Le feu tient ! »"},
	{"cle": "partagee", "fait": "couronne_valcendre_partagee", "objet": "tete_6_valcendre_moitie", "message": "%s %s et Honorine règnent ensemble sur Valcendre !",
		"paroles": ["La couper en deux ? Ferréol ! … Il pleure. Non, il rit. Je ne sais jamais.", "Maîtres de Valcendre, deux têtes pour un seul feu !"],
		"apres": ["Ma moitié me gratte l'oreille. La tienne aussi ? Parfait, c'est qu'elles sont égales.", "Va. Ici, je crie assez fort pour deux."],
		"salut": "Le garde frappe deux fois sa poitrine : « Un coup pour vous, un pour Dame Honorine ! »"},
	{"cle": "rendue", "fait": "couronne_valcendre_rendue", "objet": "bijou_6_maitres", "message": "Les Maîtres gouvernent Valcendre. %s %s a son poinçon parmi eux !",
		"paroles": ["Tu la rends au four ? … Regarde. Elle fond comme si elle n'attendait que ça.", "Avec la première goutte, je t'ai coulé un anneau. Ton poinçon est dessus. Te voilà Maître."],
		"apres": ["On a voté le prix du charbon. Trois blessés légers, un beau débat.", "Ton enclume est là, à côté de la mienne. Personne n'y touche."],
		"salut": "Le garde te montre son tablier : « Bonjour, Maître ! Votre enclume est chaude ! »"},
]
const GARDES := ["Gardienne du feu", "Gardien du feu"]
const ASSEMBLEE := [["enclume", -3.0, -3.6, 70.0], ["eau", -3.2, -1.4, 80.0], ["vigne", 3.0, -3.6, -70.0], ["montagne", 3.2, -1.4, -80.0]]
const COULEURS := [Color(0.12, 0.035, 0.025), Color(0.42, 0.12, 0.03), Color(0.78, 0.4, 0.2)]
## Le décor de la salle, et la couronne posée sur son enclume.
const DECOR := "res://scripts/decor_trone_valcendre.gd"
const JOYAU := "valcendre"
const TENUES := {"Honorine Braseval, la doyenne des Maîtres": "femmes/Medieval", "Ferréol, le maître-fondeur": "hommes/Worker", "Clotaire, le fontainier": "hommes/Farmer",
	"Anthelme, le vigneron": "hommes/Adventurer_barbe_tressee", "Isaure, la veilleuse du volcan": "femmes/Adventurer_queue", "Gardienne du feu": "femmes/Soldier"}
const DANS_LA_SALLE := {
	"Ferréol, le maître-fondeur": ["Touche pas, c'est chaud. … Tu as touché. Tout le monde touche."],
	"Clotaire, le fontainier": ["Je l'ai trempée trois fois. Elle a chanté en fa."],
	"Anthelme, le vigneron": ["Sens le métal. Là, derrière l'or. De la prune, je te dis."],
	"Isaure, la veilleuse du volcan": ["La montagne dort mieux, ce soir. Moi aussi, sûrement."]}
const COPISTE := {"nom": "Sixtine, ouvreuse de lettres", "tenue": "femmes/Suit",
	"lignes": ["Quatre cent onze portes rouvertes, il m'en reste neuf mille. J'ai des ampoules. Je crois que je suis heureuse.", "Une lettre attendait depuis trois générations. « Reviens, le chat t'attend. » J'ai dû sortir un moment."]}
