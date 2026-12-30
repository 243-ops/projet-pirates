extends RefCounted
## « Les Pages de Pierre », la deuxième grande quête : l'histoire du monde, gravée sur quinze pierres. Que des données ;
## scripts/pages_de_pierre.gd les fait vivre, scenes/ui/fouille.gd fait fouiller, scenes/ui/carnet_fouilles.gd les raconte.
##
## Un site = une île (l'image est assets/textures/fresques/<île>.png, dessinée par outils/fresques.py) :
##   age      : 0 à 3 (AGES)          ou     : [angle, distance] ou Vector2(x, z), comme dans recit.gd
##   piste    : l'énigme du carnet    signe  : [nom du signe, bon sens, deux faux sens]    aide : ce que dit Philomène si on se trompe
##   page     : ce que raconte la pierre
##   temoins  : (un site par âge) deux versions qui se contredisent [[qui, ce qu'il dit]…] ; le joueur choisit laquelle il croit
## Sauvegarde : GameState.drapeaux["fouilles"] = { pages: {île: témoin choisi ou -1}, traces: […], fils: […], portes: […] }.

const TITRE := "Les Pages de Pierre"
const ARCHEOLOGUE := "Philomène Strate"

## Les quatre âges : nom, ce qu'on en comprend quand il est reconstitué (3 pages), avantage gagné et sa phrase.
const AGES := [
	{"nom": "Les Bâtisseurs de marées", "couleur": Color(0.24, 0.52, 0.56), "stat": ["garde", 10.0], "gain": "Souffle des Bâtisseurs : +10 de garde",
		"bilan": "Au commencement, personne ne commandait à la mer : on lui demandait. Une main ouverte, et l'eau s'écartait. Tout ce qui a été bâti depuis repose sur cette politesse."},
	{"nom": "Les Cités sonnantes", "couleur": Color(0.80, 0.56, 0.20), "stat": ["xp", 0.08], "gain": "Mémoire des Cités : +8 % d'expérience",
		"bilan": "Sept cités, sept cloches, et un seul livre où chacun écrivait lui-même son nom. Personne ne le gardait, puisqu'il était à tous."},
	{"nom": "La Grande Coupure", "couleur": Color(0.55, 0.24, 0.20), "stat": ["vie", 15.0], "gain": "Endurance des Rayés : +15 de vie",
		"bilan": "Quelqu'un a refermé le livre et gardé la plume. Ceux dont le nom manquait ont cessé d'exister : d'abord sur le papier, puis pour de bon."},
	{"nom": "Les Premiers pavillons", "couleur": Color(0.27, 0.32, 0.46), "stat": ["degats_pouvoir", 0.05], "gain": "Main ouverte : +5 % de puissance du pouvoir",
		"bilan": "Les rayés ont pris la mer avec une main ouverte sur leurs voiles. On les a appelés « pirates ». Dans la vieille langue, cela voulait dire : ceux qui demandent encore."},
]
const PAGES_PAR_AGE := 3

const SITES := {
	# --- Les Bâtisseurs de marées
	"depart": {"nom": "La Main ouverte", "age": 0, "ou": Vector2(41, -14),
		"piste": "À l'est de l'Île du Départ, là où Philomène a planté sa tente et perdu ses lunettes.",
		"signe": ["demander", "demander", "arrêter", "frapper"], "aide": "Regarde la main : elle est ouverte. On n'ordonne pas avec une main ouverte.",
		"page": "Au temps d'avant les cartes, les gens de la grève levaient la main vers l'eau, et l'eau se retirait. Ils ne l'ont jamais battue. Ils lui demandaient."},
	"caillou": {"nom": "La Première Digue", "age": 0, "ou": [250.0, 11.5],
		"piste": "Au pied d'un phare qui a changé trois fois de maître et jamais de rocher.",
		"signe": ["mer", "la mer", "la laine", "les nuages"], "aide": "Des rouleaux, encore des rouleaux… et des poissons dessous.",
		"page": "Trois maçons ont bâti un mur contre les vagues. La mer l'a contourné. Alors ils ont ouvert une porte dans le mur, et la mer s'en est servie comme tout le monde."},
	"dormeuse": {"nom": "Celle qui porte", "age": 0, "ou": [205.0, 40.0],
		"piste": "Sur le dos de quelqu'un. Creuse doucement, elle dort.",
		"signe": ["porter", "porter", "dormir", "manger"], "aide": "Elle a des maisons sur le dos et personne ne s'en plaint. Que fait-elle, à ton avis ?",
		"temoins": [["La pierre", "Les Bâtisseurs ont demandé à la tortue si elle voulait bien d'eux. Elle a mis onze ans à répondre oui."],
			["Un vieux manuel à couverture grise", "Les Bâtisseurs ont dompté la tortue, comme ils ont dompté les vents. Le monde a toujours eu besoin de maîtres."]],
		"page": "Une île a ouvert un œil. On y a posé une maison, puis cinq, puis une cloche pour lui dire bonne nuit."},
	"perchoir": {"nom": "Le Vent apprivoisé", "age": 0, "ou": [200.0, 34.0],
		"piste": "Entre les pitons, tout en bas, là où ceux du Perchoir ne descendent jamais.",
		"signe": ["vent", "le vent", "les cheveux", "la fumée"], "aide": "On ne le voit pas, mais regarde ce qu'il fait à celui qui lève les bras.",
		"page": "Une fille s'est assise entre deux montagnes et a sifflé. Le vent est venu voir qui l'imitait si mal. Ils ne se sont plus quittés."},
	# --- Les Cités sonnantes
	"mycelia": {"nom": "Les Sept Voix", "age": 1, "ou": [250.0, 27.0],
		"piste": "Sous les grands chapeaux, à l'opposé de la cloche couchée.",
		"signe": ["chant", "le chant", "la faim", "le poids"], "aide": "Une cloche, et tout autour, les petits arcs… C'est ce qui en sort.",
		"page": "Sept cités, sept tours, sept cloches. Quand l'une chantait, les six autres se taisaient pour l'écouter. Cela suffisait à tenir la paix."},
	"escale": {"nom": "Le Pacte des Ports", "age": 1, "ou": [250.0, 22.0],
		"piste": "Sur le seul bout de terre ferme de l'Escale, là où personne ne marchande.",
		"signe": ["partage", "partager", "compter", "tourner"], "aide": "Un rond, quatre parts égales. Tu n'as jamais coupé une tarte ?",
		"page": "Aucun port ne ferme sa porte à un bateau en détresse. Aucun nom n'est demandé à l'entrée. Signé : tout le monde, et une chèvre."},
	"sablier": {"nom": "Le Calendrier des sables", "age": 1, "ou": [210.0, 33.8],
		"piste": "Dans les dunes, loin du Grand Sablier, là où l'on oublie l'heure.",
		"signe": ["temps", "le temps", "la soif", "le sel"], "aide": "Du sable qui tombe d'un côté, du sable qui monte de l'autre.",
		"page": "Ici, on mesurait les jours ensemble, à la main. Chacun portait une poignée de sable. Celui qui en portait deux avait le droit de s'asseoir."},
	"aubemer": {"nom": "Le Livre des Noms", "age": 1, "ou": [250.0, 46.0],
		"piste": "Dans une cité qui n'est sur aucune carte… pour l'instant.",
		"signe": ["livre", "le livre", "l'oiseau", "la voile"], "aide": "Deux ailes, oui, mais pleines de lignes.",
		"temoins": [["La pierre", "Chacun vient au Livre et y écrit son nom, de sa main. Le Livre n'appartient à personne."],
			["Le cartouche doré ajouté dessous", "Le Livre est confié à une famille de gardiens, pour toujours, à la demande du peuple reconnaissant."]],
		"page": "À Aubemer s'ouvrait un livre grand comme une place. Les enfants y dessinaient leur nom avant de savoir l'écrire."},
	# --- La Grande Coupure
	"marais": {"nom": "Le Livre fermé", "age": 2, "ou": [40.0, 16.3],
		"piste": "Au Marais des Lanternes, loin des passerelles. La vase conserve tout, même ce qu'on voudrait oublier.",
		"signe": ["fermer", "fermer", "offrir", "lire"], "aide": "C'était un livre ouvert, sur l'autre pierre. Ici, on lui a passé une barre en travers.",
		"temoins": [["La pierre", "Un soir, deux d'entre eux ont fermé le Livre. Au matin, ils vendaient le droit d'y figurer."],
			["Une copie conforme, tamponnée trois fois", "Le Livre a été fermé à cause de l'humidité. Toute autre version relève de la météo."]],
		"page": "Un homme a tendu la main vers la plume. L'autre a regardé ailleurs. C'est toujours comme cela que ça commence."},
	"braisebec": {"nom": "La Cité rayée", "age": 2, "ou": [240.0, 33.0],
		"piste": "À Braisebec, sur le versant que la lave a épargné. Il paraît que la pierre a été abîmée. Il paraît que c'est récent.",
		"signe": ["feu", "le feu", "la feuille", "la plume"], "aide": "Ça monte, ça danse, et les tours d'à côté n'ont plus de toit.",
		"page": "Deux tours brûlent. Au-dessus, quelqu'un a gratté le nom de la ville. Au burin d'acier, à petits coups réguliers. La rouille n'a même pas eu le temps de prendre."},
	"givre": {"nom": "La Longue Marche", "age": 2, "ou": [240.0, 26.0],
		"piste": "Sur la Dent-de-Givre, en suivant des pas que la neige n'a jamais voulu recouvrir.",
		"signe": ["chemin", "le chemin", "la neige", "les dents"], "aide": "Un pas, un autre pas, un autre pas…",
		"page": "Ils étaient dix mille à ne plus avoir de nom. Ils ont marché vers le nord, parce que là-bas, il n'y avait personne pour leur demander leurs papiers."},
	"coques": {"nom": "Le Jour muet", "age": 2, "ou": [20.0, 18.4],
		"piste": "Au Cimetière des Coques, entre deux épaves plus vieilles que les autres.",
		"signe": ["silence", "le silence", "la cloche", "le marteau"], "aide": "Une cloche, d'accord. Mais barrée.",
		"page": "Le jour où l'on a fait taire les cloches, plus personne n'a rien demandé à la mer. Elle a attendu un peu, par politesse. Puis elle est montée."},
	# --- Les Premiers pavillons
	"recif": {"nom": "Le Premier Pavillon", "age": 3, "ou": [235.0, 19.0],
		"piste": "Sur le Récif des Mouettes, loin de la cloche rieuse. Les mouettes s'y posent toujours au même endroit.",
		"signe": ["pavillon", "le pavillon", "la porte", "le repas"], "aide": "Un mât, du tissu, du vent. Tu en as un au-dessus de la tête tous les jours !",
		"page": "Ils ont peint une main ouverte sur une voile. Ce n'était pas une menace. C'était une question, posée assez grand pour qu'on la voie de loin."},
	"ilot": {"nom": "Le Feu partagé", "age": 3, "ou": [40.0, 6.0],
		"piste": "Sur l'Îlot du Naufragé. Yvon jure que ce n'est pas lui qui a gravé ça.",
		"signe": ["ami", "l'ami", "le voleur", "le miroir"], "aide": "Deux personnes, la même taille, la main dans la main.",
		"page": "Un rayé et un soldat se sont échoués sur le même caillou. Un seul feu, un seul poisson. Le lendemain, il n'y avait plus ni rayé ni soldat."},
	"orvelane": {"nom": "Les Cinq Signatures", "age": 3, "ou": Vector2(-150, 95),
		"piste": "À Orvelane, dans les prés au sud-ouest du château, là où les moutons refusent de paître.",
		"signe": ["nom", "le nom", "la lune", "le masque"], "aide": "Un visage, et personne d'autre n'a le même. C'est ce qu'on perd quand on est rayé.",
		"temoins": [["La pierre", "Cinq royaumes ont signé pour garder leur nom. Aucun n'avait compris qu'il signait aussi pour effacer celui des autres."],
			["Le résumé officiel affiché au château", "Cinq royaumes ont signé dans la joie. Un goûter a été servi. Aucune île ne manquait."]],
		"page": "Cinq visages, un livre, deux pavillons à la main ouverte. Et entre le troisième et le quatrième visage, juste la place pour un sixième."},
}

## Les traces du Grand Registre : petits objets laissés sur les îles, puis épinglés au mur des théories.
const TRACES := {
	"burin": {"nom": "Un burin d'acier", "ile": "braisebec", "ou": [252.0, 34.0], "texte": "Neuf, huilé, avec un numéro d'inventaire : 7 741. Il sent encore la pierre fraîche."},
	"page_arrachee": {"nom": "Une page arrachée", "ile": "mycelia", "ou": [225.0, 24.0], "texte": "« Île de L… : 412 habitants. » Puis, d'une autre main, à l'encre grise : « Île de L… : néant. »"},
	"fausse_carte": {"nom": "Une carte trop propre", "ile": "escale", "ou": [262.0, 24.0], "texte": "Une carte de vente courante. Là où tu as vu une île de tes yeux, il est écrit : « hauts-fonds, sans intérêt ». Un petit sceau gris dans le coin."},
	"lettre": {"nom": "Une lettre au sceau gris", "ile": "coques", "ou": [0.0, 24.0], "texte": "« À la Compagnie du Silence. Travail satisfaisant. Continuez. Nous n'avons jamais écrit cette lettre. » Un sceau : un œil fermé sur un livre."},
	"dossier": {"nom": "Un ordre de l'Amirauté", "ile": "marais", "ou": [228.0, 27.0], "texte": "« Ne pas chercher à comprendre pourquoi. Le Registre l'a écrit, donc c'est arrivé. » En marge, au crayon : « Et si c'était l'inverse ? »"},
	"numero": {"nom": "Un registre d'inventaire", "ile": "givre", "ou": [252.0, 27.0], "texte": "« Outil n° 7 741, burin. Prêté au Bureau des Cartes. Motif : entretien. » Le Bureau des Cartes entretient donc des pierres."},
}

## Les fils du mur des théories : deux indices qui vont ensemble (page = nom de l'île, trace = son nom), et ce qu'on comprend.
const FILS := {
	"burin_numero": {"entre": ["burin", "numero"], "titre": "Le Bureau qui gratte", "texte": "Le burin de Braisebec sort du Bureau des Cartes. Ceux qui dessinent les îles sont aussi ceux qui les effacent."},
	"livre_livre": {"entre": ["aubemer", "marais"], "titre": "Un seul Livre", "texte": "Le Livre des Noms et le Grand Registre sont le même livre. L'un était ouvert, l'autre est fermé."},
	"lettre_coques": {"entre": ["lettre", "coques"], "titre": "La main derrière le Silence", "texte": "La Compagnie du Silence obéissait à des lettres. Quelqu'un, plus haut, a peur d'une cloche."},
	"main_pavillon": {"entre": ["depart", "recif"], "titre": "La même main", "texte": "La main des Bâtisseurs et celle du premier pavillon sont la même. Les pirates sont leurs héritiers."},
	"page_carte": {"entre": ["page_arrachee", "fausse_carte"], "titre": "L'île de L…", "texte": "412 habitants, puis néant, puis « hauts-fonds, sans intérêt ». Voilà comment on efface une île : en trois lignes."},
	"marche_signatures": {"entre": ["givre", "orvelane"], "titre": "La sixième signature", "texte": "La place vide entre les cinq visages, c'est celle de ceux qui marchaient dans la neige. Leur royaume a refusé de signer."},
}

## Les portes anciennes : une phrase à écrire avec les signes appris. Derrière : un trésor et une tablette.
const PORTES := {
	"marees": {"ile": "recif", "ou": [340.0, 21.0], "phrase": "Demande à la mer de te porter", "signes": ["demander", "mer", "porter"], "or": 400,
		"tablette": "Au plafond, une carte du ciel. Une étoile manque, et l'on voit très bien l'endroit où elle a été grattée."},
	"cites": {"ile": "mycelia", "ou": [285.0, 28.0], "phrase": "Le chant se partage, en son temps", "signes": ["chant", "partage", "temps"], "or": 600,
		"tablette": "Des centaines de prénoms, gravés par des mains différentes. En bas, tout petit : « Ajoute le tien. » Il reste de la place."},
	"coupure": {"ile": "braisebec", "ou": [215.0, 34.0], "phrase": "Le feu a fermé le chemin", "signes": ["feu", "fermer", "chemin"], "or": 800,
		"tablette": "« Nous avons caché ici ce qu'ils voulaient brûler. Ce n'est pas grand-chose : une recette de soupe, une berceuse, et la vérité. »"},
	"pavillons": {"ile": "orvelane", "ou": Vector2(-185, 130), "phrase": "Sous le pavillon, l'ami garde ton nom", "signes": ["pavillon", "ami", "nom"], "or": 1000,
		"tablette": "Une voile pliée, intacte, avec une main ouverte. Et un mot cousu dans l'ourlet : « Le Livre n'a pas été détruit. Il a été déménagé. »"},
}

## Ce que dit Philomène (au camp, puis à bord ou au camp).
const RENCONTRE := ["Stop ! Ne bouge plus. Tu as le pied sur neuf siècles. … Voilà. Recule doucement. Merci.",
	"Philomène Strate, archéologue. Radiée de l'Académie pour « curiosité excessive ». Je l'ai fait encadrer.",
	"Sous cette bosse, il y a une page. Pas en papier : en pierre. Et je suis presque sûre qu'elle dit le contraire de tous les livres.",
	"J'ai le dos en compote. Toi, tu as des bras. Tiens, prends ce pinceau. Doucement : on déshabille une vieille dame, on ne ravale pas une façade."]
const APRES_PREMIERE := ["Une main ouverte… « Demander ». Dans tous mes manuels, ce signe veut dire « commander ».",
	"Quelqu'un s'est trompé. Ou quelqu'un a menti. Et moi, je déteste ne pas savoir lequel des deux.",
	"Voici un carnet de fouilles. Il y a d'autres pages, une par île ou presque. Je t'ai noté mes pistes, avec des énigmes, parce que c'est plus joli.",
	"Emmène-moi, ou laisse-moi ici à râler toute seule : dans les deux cas, je t'attends. Et si tu vois un sceau gris avec un œil fermé… ne dis pas mon nom."]
const PAS_ENCORE := ["Il me manque encore des pages. Un âge ne se comprend qu'avec trois pierres, et une théorie qu'avec deux indices et un bon fil.",
	"Ouvre ton carnet, page « Fouilles ». Suis une piste, ou va jouer avec le mur : relie ce qui va ensemble."]

## La révélation (quatre âges reconstitués), puis ce que le joueur décide d'en faire.
const REVELATION := ["Assieds-toi. Non, pas sur la page neuf. Là. Bon. J'ai tout mis bout à bout.",
	"Les Bâtisseurs demandaient. Les Cités écrivaient leur nom dans un livre ouvert à tous. Et un soir, quelqu'un l'a refermé, et l'a appelé « le Grand Registre ».",
	"Le paisible bureau qui dessine les cartes et frappe la monnaie. Celui à qui l'Amirauté obéit sans savoir pourquoi. Ce qui n'y est pas écrit « n'existe pas ».",
	"Et ce mot dont ils ont fait une insulte, « pirate »… il désignait ceux qu'ils avaient rayés. Ceux qui demandent encore."]
const CROYANCES := {"pierre": "Tu as presque toujours cru la pierre plutôt que le papier. Moi aussi. C'est pour ça qu'on nous a radiés tous les deux.",
	"registre": "Tu as souvent cru le papier plutôt que la pierre. Je ne t'en veux pas : il est très bien écrit. C'est même à ça qu'on le reconnaît.",
	"doute": "Tu as cru tantôt la pierre, tantôt le papier. C'est inconfortable. Ça s'appelle réfléchir."}
const QUESTION := "Alors, capitaine ? Qu'est-ce qu'on fait d'une vérité pareille ?"
const DECISIONS := ["La crier dans tous les ports", "Retrouver le Livre avant eux", "La garder, le temps d'être sûrs"]
const DRAPEAUX_DECISION := ["verite_criee", "livre_cherche", "verite_gardee"]
const REPONSES := [
	["Dans tous les ports ? J'ai la voix fragile. Mais je connais une copiste, un colporteur, et onze mouettes très bavardes.",
		"Demain, ils sauront. Et après-demain, le Registre saura que c'est toi."],
	["« Il a été déménagé. » Un livre grand comme une place, ça laisse forcément des traces de roues.",
		"Il nous faudra des alliés. De vrais alliés, avec des murs et des gens derrière. Des royaumes, par exemple."],
	["Sage. Une vérité à moitié prouvée, c'est un cadeau pour les menteurs.",
		"Je recopie tout en trois exemplaires. Un pour toi, un pour moi, et un que même moi je ne retrouverai pas."]]
## La lettre qui arrive ensuite : la première fois que le Grand Registre s'adresse au joueur.
const LETTRE := ["(Une enveloppe grise est posée sur ta selle de marin. Personne n'a vu qui l'a déposée. Le sceau : un œil fermé sur un livre.)",
	"« Capitaine. Nous avons pris connaissance de vos lectures. Elles sont inexactes, puisqu'elles ne figurent pas chez nous. »",
	"« Une page à votre nom est prête. Il suffirait de la signer pour que tout devienne simple : un titre, une île, le silence. »",
	"« Dans le cas contraire, nous serions au regret de constater que vous n'avez jamais existé. Bien à vous. Le Registre. »"]


static func etat() -> Dictionary:
	if not GameState.drapeaux.has("fouilles"):
		GameState.drapeaux["fouilles"] = {}
	var f: Dictionary = GameState.drapeaux["fouilles"]
	for cle in ["traces", "fils", "portes"]:
		if not f.has(cle):
			f[cle] = []
	if not f.has("pages"):
		f["pages"] = {}
	return f


static func a_la_page(ile: String) -> bool:
	return GameState.drapeaux.has("fouilles") and etat()["pages"].has(ile)


static func nombre_de_pages() -> int:
	return etat()["pages"].size() if GameState.drapeaux.has("fouilles") else 0


static func pages_de(age: int) -> Array:
	return SITES.keys().filter(func(i: String) -> bool: return SITES[i]["age"] == age and a_la_page(i))


static func age_complet(age: int) -> bool:
	return pages_de(age).size() >= PAGES_PAR_AGE


static func signes_connus() -> Array:
	return SITES.keys().filter(a_la_page).map(func(i: String) -> String: return SITES[i]["signe"][0])


static func sens(signe: String) -> String:
	for i: String in SITES:
		if SITES[i]["signe"][0] == signe:
			return SITES[i]["signe"][1]
	return ""


## Place d'un signe sur la planche signes.png (5 colonnes, 3 rangées ; même ordre que SIGNES dans outils/fresques.py).
const PLANCHE := ["demander", "mer", "porter", "vent", "chant", "partage", "temps", "livre", "fermer", "feu", "chemin", "silence", "pavillon", "ami", "nom"]


static func image_signe(signe: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = load("res://assets/textures/fresques/signes.png")
	var k := PLANCHE.find(signe)
	t.region = Rect2(256 * (k % 5), 256 * int(k / 5.0), 256, 256)
	return t


## Avantages des âges reconstitués, ajoutés à GameState.stat().
static func bonus(stat: String) -> float:
	if not GameState.drapeaux.has("fouilles"):
		return 0.0
	var total := 0.0
	for k in AGES.size():
		if AGES[k]["stat"][0] == stat and age_complet(k):
			total += AGES[k]["stat"][1]
	return total


## Les indices épinglables au mur : pages lues et traces ramassées, dans l'ordre où on les a trouvés.
static func indices() -> Array:
	return etat()["pages"].keys() + etat()["traces"]


static func nom_indice(id: String) -> String:
	return SITES[id]["nom"] if SITES.has(id) else TRACES[id]["nom"]


## Le fil qui relie ces deux indices ("" s'ils n'ont rien à voir).
static func fil_entre(a: String, b: String) -> String:
	for id: String in FILS:
		var e: Array = FILS[id]["entre"]
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return id
	return ""


## Fils qu'on pourrait tendre avec ce qu'on a déjà trouvé.
static func fils_possibles() -> Array:
	var tous := indices()
	return FILS.keys().filter(func(id: String) -> bool:
		return not etat()["fils"].has(id) and tous.has(FILS[id]["entre"][0]) and tous.has(FILS[id]["entre"][1]))


## « pierre », « registre » ou « doute », d'après les témoins crus.
static func croyance() -> String:
	var pierre := 0
	var papier := 0
	for i in etat()["pages"]:
		match int(etat()["pages"][i]):
			0: pierre += 1
			1: papier += 1
	if pierre >= papier + 2:
		return "pierre"
	return "registre" if papier >= pierre + 2 else "doute"


## Les endroits à garder libres sur une île : [où, rayon].
static func places(ile: String) -> Array:
	var liste := []
	if SITES.has(ile):
		liste.append([SITES[ile]["ou"], 3.4])
	for id: String in PORTES:
		if PORTES[id]["ile"] == ile:
			liste.append([PORTES[id]["ou"], 5.0])
	return liste


## Vrai si ce point du monde est sur un chantier de fouille ou devant une porte (rien à ramasser là).
static func occupe(point: Vector3) -> bool:
	var iles: Dictionary = load("res://scripts/iles.gd").ILES
	for ile: String in SITES:
		var centre: Vector2 = iles[ile]["position"]
		var ici := Vector2(point.x, point.z) - centre
		if ici.length() > 260.0:
			continue
		for chose: Array in places(ile):
			var ou: Vector2 = chose[0] if chose[0] is Vector2 else load("res://scripts/lieux.gd")._direction(ile, chose[0][0]) * float(chose[0][1])
			if ici.distance_to(ou) < float(chose[1]) + 1.2:
				return true
	return false
