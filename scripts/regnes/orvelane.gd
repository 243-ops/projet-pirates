extends RefCounted
## Gouverner Orvelane, tout en données : les ouvrages à bâtir, les voisins, les découvertes, les audiences.
## Lu par scripts/regne.gd (les règles) et scenes/ui/table_royaume.gd (l'écran). Un autre royaume = un fichier comme celui-ci.
##
## Un ouvrage : "cout" (or du trésor), "jour" = ce qu'il rapporte chaque jour, "moral" / "defense" = gagnés une fois pour toutes,
##  "ou" [x, z] = place souhaitée (repère du lieu ; royaume.gd trouve le terrain libre le plus proche), "rayon" = place gardée,
##  "pose" : [genre, x, z, degrés, réglages] autour de cette place (genres de ouvrages_regne.gd, batisses_royaume.gd et lieux_royaume.gd).

const NOM := "Orvelane"
const CONSEILLERE := "Maëlle"
const REGENTE := {"nom": "Maëlle d'Orvel, la régente", "tenue": "femmes/Medieval"}
## Au départ du règne, selon ce que l'on a fait de la couronne.
const DEPART := {
	"prise": {"nourriture": 20, "or": 180, "savoir": 4, "moral": 50},
	"partagee": {"nourriture": 24, "or": 140, "savoir": 8, "moral": 60},
	"rendue": {"nourriture": 28, "or": 120, "savoir": 8, "moral": 70}}
const TITRES := {"prise": "Tu portes la couronne", "partagee": "Tu règnes avec Maëlle", "rendue": "Maëlle règne, et t'écoute"}
## Ce que le pays rapporte tout seul, chaque jour.
const BASE := {"nourriture": 7, "or": 22, "savoir": 2}

## Grandes bâtisses déjà là, posées sur la maquette : [genre, x, z, degrés, réglages, taille].
const MAQUETTE := [["donjon", -196, 0, -69.4, {}, 1.0], ["fanal", 104, -121, 0, {}, 0.9], ["abbaye", -150, -318, 28.0, {}, 0.6],
	["moulin", -94, 216, 200, {}, 0.9], ["moulin", -54, 194, 200, {}, 0.9], ["moulin", -26, 252, 230, {}, 0.9]]

const LIEUX := {
	"port": {"nom": "Les quais", "sous": true, "devise": "Ce qui arrive, ce qui repart.", "ouvrages": [
		{"id": "criee", "nom": "La criée aux poissons", "texte": "Un toit, des étals, et du maquereau pour tout le monde.", "cout": 60, "jour": {"nourriture": 4}, "ou": [2, 26], "rayon": 7.5,
			"pose": [["hangar", 0, 0, 0, {"l": 9.0, "p": 6.0}], ["etal", -2.4, 0.6, 2.4, 0], ["etal", 2.2, 0.6, 2.4, 0], ["q:Prop_Barrel", 5.4, 2.4, 1.0, 0]]},
		{"id": "entrepot", "nom": "L'entrepôt royal", "texte": "Les marchands louent la place. Les souris aussi, mais elles ne paient pas.", "cout": 90, "jour": {"or": 12}, "ou": [-2, -28], "rayon": 8.0,
			"pose": [["entrepot", 0, 0, 0, {}]]},
		{"id": "chantier", "nom": "Le chantier naval", "texte": "Une coque sur cale, et vingt familles qui mangent mieux.", "cout": 140, "jour": {"or": 10}, "defense": 2, "ou": [8, 42], "rayon": 9.5,
			"pose": [["cale_navire", 0, 0, 0, {}]]},
		{"id": "batterie", "nom": "La batterie du port", "texte": "Quatre canons face au large. Ils n'ont pas besoin de parler.", "cout": 150, "defense": 6, "ou": [4, -44], "rayon": 7.5,
			"pose": [["batterie", 0, 0, 180, {}]]},
		{"id": "capitainerie", "nom": "La maison des cartes", "texte": "Chaque capitaine y laisse une copie de sa route.", "cout": 170, "jour": {"savoir": 3, "or": 6}, "ou": [18, 8], "rayon": 7.0,
			"pose": [["ecole", 0, 0, 0, {"cloche": false}]]}]},
	"place": {"nom": "Port-Orvel", "devise": "Tout le monde y passe, tout le monde y parle.", "ouvrages": [
		{"id": "ecole", "nom": "L'école à la cloche", "texte": "Lire, compter, et ne plus signer d'une croix.", "cout": 80, "jour": {"savoir": 3}, "moral": 3, "ou": [-46, -14], "rayon": 7.5,
			"pose": [["ecole", 0, 0, 0, {"cloche": true}], ["q:Prop_Barrel", 4.9, 2.6, 1.0, 0]]},
		{"id": "marche", "nom": "Le marché couvert", "texte": "Trois allées, quarante étals, et personne sous la pluie.", "cout": 110, "jour": {"or": 14}, "ou": [-40, 22], "rayon": 9.0,
			"pose": [["halle", 0, 0, 90, {}], ["etal", -3.2, 1.0, 2.4, 90], ["etal", 3.2, 1.0, 2.4, -90]]},
		{"id": "hospice", "nom": "L'hospice des marins", "texte": "Un lit, une soupe, et quelqu'un pour écouter.", "cout": 120, "moral": 9, "ou": [30, 36], "rayon": 8.0,
			"pose": [["maison", 0, 0, 0, {"v": 3}], ["jardin", 0, 8.0, 0, {"l": 6.0, "p": 3.0}]]},
		{"id": "theatre", "nom": "Le théâtre de verdure", "texte": "Des gradins, une scène, et des acteurs qui exagèrent.", "cout": 150, "moral": 8, "jour": {"or": 4}, "ou": [-30, 46], "rayon": 9.0,
			"pose": [["theatre", 0, 0, 0, {}]]},
		{"id": "statue", "nom": "Ta statue", "texte": "Le sculpteur demande si tu peux rentrer le ventre.", "cout": 200, "moral": 10, "ou": [0, -42], "rayon": 5.0,
			"pose": [["statue", 0, 0, 0, {}]]}]},
	"chateau": {"nom": "Le château", "devise": "Les murs écoutent, les caves chantent.", "ouvrages": [
		{"id": "garde", "nom": "La caserne de la garde", "texte": "Des lits secs et des bottes à la bonne taille.", "cout": 90, "defense": 5, "ou": [16, -44], "rayon": 8.0,
			"pose": [["entrepot", 0, 0, 0, {"garde": true}], ["q:Prop_Cannon", 6.6, 3.4, 1.6, 0]]},
		{"id": "jardins", "nom": "Les jardins de la reine", "texte": "Ouverts à tous le dimanche. Et les autres jours, si on ferme les yeux.", "cout": 90, "moral": 7, "ou": [-46, 4], "rayon": 8.5,
			"pose": [["jardin", 0, 0, 0, {"l": 13.0, "p": 11.0, "fontaine": true}]]},
		{"id": "voliere", "nom": "La volière aux messagers", "texte": "Un cormoran bien dressé te trouve sur toutes les mers.", "cout": 120, "jour": {"savoir": 2}, "ou": [-44, 30], "rayon": 5.5,
			"effet": "Tu peux gouverner de partout, depuis la carte du monde.", "pose": [["voliere", 0, 0, 0, {}]]},
		{"id": "bibliotheque", "nom": "La bibliothèque ronde", "texte": "Ambroise a déjà classé les livres. Trois fois.", "cout": 160, "jour": {"savoir": 5}, "ou": [44, -20], "rayon": 8.0,
			"pose": [["rotonde", 0, 0, 0, {}]]},
		{"id": "remparts", "nom": "La tour du Lion-de-Mer", "texte": "De là-haut, on voit venir les ennuis avant eux.", "cout": 190, "defense": 8, "ou": [46, 34], "rayon": 6.0,
			"pose": [["tour_ronde", 0, 0, 0, {"haut": 17.0, "rayon": 3.8}]]}]},
	"meules": {"nom": "Les Meules", "devise": "Le pain commence ici.", "ouvrages": [
		{"id": "grenier", "nom": "Le grenier sur pilotis", "texte": "Haut perché, pour décourager les rats et les percepteurs.", "cout": 60, "jour": {"nourriture": 4}, "ou": [46, -6], "rayon": 7.0,
			"pose": [["grenier", 0, 0, 0, {}]]},
		{"id": "moulin", "nom": "Un quatrième moulin", "texte": "Perrine l'appelle déjà « le petit ». Il fait quatorze mètres.", "cout": 110, "jour": {"nourriture": 6, "or": 4}, "ou": [-52, 6], "rayon": 11.0,
			"pose": [["moulin", 0, 0, 200, {}], ["bottes", 7, 5, 30, {"nombre": 2}]]},
		{"id": "verger", "nom": "Le verger royal", "texte": "Des pommes pour l'hiver, des fleurs pour le printemps.", "cout": 80, "jour": {"nourriture": 3}, "moral": 4, "ou": [8, 52], "rayon": 9.0,
			"pose": [["verger", 0, 0, 0, {}]]},
		{"id": "canal", "nom": "La noria", "texte": "L'eau monte toute seule. Gaston cherche encore le truc.", "cout": 130, "jour": {"nourriture": 7}, "ou": [-46, 34], "rayon": 7.0,
			"pose": [["noria", 0, 0, 0, {}]]},
		{"id": "fete", "nom": "La grange aux fêtes", "texte": "Après la moisson, on danse. Avant aussi, maintenant.", "cout": 150, "moral": 9, "jour": {"or": 4}, "ou": [42, -36], "rayon": 9.0,
			"pose": [["entrepot", 0, 0, 0, {"fete": true}], ["bottes", -6.6, 3.0, 20, {"nombre": 2}]]}]},
	"combe": {"nom": "Combe-aux-Ruches", "devise": "Travaille, et ne pique personne.", "ouvrages": [
		{"id": "ruchers", "nom": "Le grand rucher", "texte": "Douze ruches neuves. Les abeilles ont choisi la couleur.", "cout": 60, "jour": {"nourriture": 2, "or": 5}, "ou": [-46, -4], "rayon": 6.0,
			"pose": [["ruche", 0, -2, 0, {"nombre": 5}], ["ruche", 0, 2, 0, {"nombre": 5}]]},
		{"id": "ciergerie", "nom": "La ciergerie", "texte": "Des bougies qui sentent l'été. Le château en brûle cent par nuit.", "cout": 90, "jour": {"or": 11}, "ou": [40, 26], "rayon": 7.0,
			"pose": [["maison", 0, 0, 0, {"v": 2}], ["n:pot_large", 4.6, 3.6, 0.9, 0], ["n:pot_small", 5.3, 2.4, 0.7, 0]]},
		{"id": "serre", "nom": "La serre aux simples", "texte": "Sous le verre, des plantes qui guérissent presque tout.", "cout": 130, "jour": {"savoir": 3}, "moral": 5, "ou": [-38, 30], "rayon": 7.5,
			"pose": [["serre", 0, 0, 0, {}]]},
		{"id": "hydromellerie", "nom": "L'hydromellerie", "texte": "Tobias goûte chaque tonneau. Par conscience.", "cout": 140, "jour": {"or": 10}, "moral": 4, "ou": [36, -30], "rayon": 8.0,
			"pose": [["entrepot", 0, 0, 0, {"miel": true}]]},
		{"id": "kiosque", "nom": "Le kiosque à musique", "texte": "Le soir, même les abeilles se taisent.", "cout": 160, "moral": 10, "ou": [0, -44], "rayon": 5.5,
			"pose": [["kiosque", 0, 0, 0, {}]]}]},
	"fanal": {"nom": "Le Mont Veilleur", "devise": "Une lumière pour ceux qui rentrent.", "ouvrages": [
		{"id": "refuge", "nom": "Le refuge du col", "texte": "Du bois sec, une marmite, une porte jamais fermée.", "cout": 70, "moral": 6, "ou": [22, 12], "rayon": 6.5,
			"pose": [["maison", 0, 0, 0, {"v": 0}], ["n:log_stack", 5.0, 1.0, 1.4, 90]]},
		{"id": "carriere", "nom": "La carrière de pierre bleue", "texte": "La montagne a bien voulu en donner un morceau.", "cout": 100, "jour": {"or": 12}, "ou": [-30, 10], "rayon": 8.0,
			"pose": [["carriere", 0, 0, 0, {}]]},
		{"id": "observatoire", "nom": "L'observatoire", "texte": "Solène dit que les étoiles répondent. Il faut savoir demander.", "cout": 180, "jour": {"savoir": 6}, "ou": [24, -24], "rayon": 7.0,
			"pose": [["observatoire", 0, 0, 0, {}]]},
		{"id": "signaux", "nom": "Le sémaphore", "texte": "Deux bras de bois, et tout le royaume sait tout.", "cout": 110, "defense": 5, "ou": [-22, -22], "rayon": 5.0,
			"pose": [["semaphore", 0, 0, 0, {}]]},
		{"id": "sanctuaire", "nom": "Le cercle des disparus", "texte": "Une pierre par marin perdu. On y vient sans parler.", "cout": 130, "moral": 9, "ou": [4, 30], "rayon": 6.5,
			"pose": [["cercle", 0, 0, 0, {}]]}]},
}

## Les voisins : une place au bord de la table ("bord" : angle en degrés, 0 = nord, sens des aiguilles d'une montre), une amitié de 0 à 100.
const VOISINS := {
	"escale": {"nom": "Escale des Mille Quais", "court": "Mille Quais", "bord": 285.0, "amitie": 35, "image": "voisin_escale",
		"mot": "« Ici, tout s'achète. Même l'amitié, si elle est bien emballée. »"},
	"givre": {"nom": "Le peuple de Dent-de-Givre", "court": "Dent-de-Givre", "bord": 25.0, "amitie": 20, "image": "voisin_givre",
		"mot": "« Vous avez du grain. Nous avons de la patience. »"},
	"braise": {"nom": "Les forgerons de Braisebec", "court": "Braisebec", "bord": 95.0, "amitie": 25, "image": "voisin_braise",
		"mot": "« Le feu ne ment pas. Les ambassadeurs, ça dépend. »"},
	"amiraute": {"nom": "L'Amirauté d'Airain", "court": "L'Amirauté", "bord": 200.0, "amitie": 0, "ennemi": true, "image": "voisin_amiraute",
		"mot": "« Un royaume sans registre n'existe pas. Nous allons corriger cela. »"}}
## Ce que l'on peut faire avec un voisin. "de" / "a" = amitié nécessaire, "amitie" = ce qu'on y gagne, "une_fois" = une seule fois par voisin.
const ACTIONS := {
	"ambassade": {"nom": "Envoyer une ambassade", "texte": "Un sourire, trois cadeaux, et surtout pas de discours.", "cout": 30, "amitie": 20, "a": 99},
	"route": {"nom": "Ouvrir une route marchande", "texte": "Leurs bateaux chez nous, les nôtres chez eux.", "cout": 60, "de": 40, "amitie": 10, "jour": {"or": 9}, "une_fois": true},
	"savants": {"nom": "Échanger des savants", "texte": "Ils repartent avec nos livres. Nous gardons leurs questions.", "cout": 50, "de": 55, "amitie": 10, "jour": {"savoir": 3}, "une_fois": true},
	"alliance": {"nom": "Sceller une alliance", "texte": "Deux pavillons au même mât, devant tout le monde.", "cout": 100, "de": 75, "moral": 5, "defense": 4, "une_fois": true, "alliance": true}}
const ACTIONS_ENNEMI := {
	"espions": {"nom": "Glisser un espion", "texte": "Il est cuisinier. Ils parlent beaucoup, à table.", "cout": 50, "jour": {"savoir": 2}, "defense": 3, "une_fois": true},
	"papiers": {"nom": "Brûler leurs registres", "texte": "Trois barques, une nuit sans lune, et beaucoup de papier.", "cout": 80, "conquete": 1, "moral": 5, "une_fois": true},
	"defi": {"nom": "Les défier devant le château", "texte": "Qu'ils viennent. La grille sera ouverte, exprès.", "cout": 0, "bataille": 7},
	"treve": {"nom": "Payer une trêve", "texte": "Dix jours de calme. On appelle ça de la diplomatie.", "cout": 90, "treve": 10}}

## Découvertes : trois chemins de trois pas, payés en savoir. "pages" = pages de pierre à avoir lues (scripts/fouilles.gd).
const DECOUVERTES := [
	{"chemin": "La terre", "pas": [
		{"id": "assolement", "nom": "Laisser dormir un champ sur trois", "texte": "La terre aussi a droit à ses dimanches.", "savoir": 12, "jour": {"nourriture": 5}},
		{"id": "route_pavee", "nom": "Les pavés d'Aubemer", "texte": "On sait maintenant comment les Anciens posaient leurs routes.", "savoir": 30, "jour": {"or": 12}, "pages": 2},
		{"id": "chantepierre", "nom": "La pierre qui chante", "texte": "Un mur bien accordé ne tombe jamais.", "savoir": 60, "rabais": 0.25, "pages": 5}]},
	{"chemin": "La mer", "pas": [
		{"id": "sel", "nom": "Le poisson salé", "texte": "Il tient trois mois. Le goût, un peu plus.", "savoir": 12, "jour": {"nourriture": 3, "or": 4}},
		{"id": "pavillons", "nom": "Le langage des pavillons", "texte": "Un drapeau vaut mieux qu'un long voyage.", "savoir": 30, "amitie": 12, "defense": 4},
		{"id": "maree", "nom": "Lire les marées anciennes", "texte": "La mer tient un journal. Il suffisait de tourner la page.", "savoir": 60, "jour": {"or": 16}, "pages": 4}]},
	{"chemin": "Les gens", "pas": [
		{"id": "veillees", "nom": "Les veillées du soir", "texte": "On raconte, on répare, on se dispute moins.", "savoir": 12, "moral": 8},
		{"id": "doleances", "nom": "Le cahier ouvert", "texte": "Chacun y écrit ce qui ne va pas. Personne n'est puni.", "savoir": 30, "calme": 1},
		{"id": "vrai_registre", "nom": "Le registre des vivants", "texte": "Le contraire du Grand Registre : on n'y est inscrit que si on le demande.", "savoir": 60, "moral": 15, "pages": 7}]}]

## Ceux qui viennent parler au trône. Chaque réponse : [texte, effets immédiats, ce qu'il en reste].
const AUDIENCES := [
	{"id": "vache", "qui": "Gaston, le faucheur", "tenue": "hommes/Farmer", "texte": "Ma vache a mangé le chapeau du percepteur. Il veut la vache. Moi, je veux la vache aussi.",
		"reponses": [["Offrir un chapeau neuf", {"or": -15, "moral": 4}, "Le percepteur a un plus beau chapeau. La vache le regarde déjà."],
			["La vache est innocente", {"moral": 3}, "Acquittée. Elle a mâché pendant tout le procès."], ["Le percepteur garde la vache", {"or": 25, "moral": -5}, "La vache a mangé l'autre chapeau."]]},
	{"id": "naufrages", "qui": "Sidonie, la poissonnière", "tenue": "femmes/Worker", "texte": "Trente naufragés sur la plage. Ils ont faim, et ils savent travailler.",
		"reponses": [["Les accueillir à table", {"nourriture": -10, "moral": 7}, "Trente assiettes de plus. Et trente sourires."],
			["Leur donner du travail", {"or": 30, "nourriture": -5}, "Ils ont reconstruit le quai en une semaine."], ["Leur offrir un bateau", {"or": -40, "moral": 3, "savoir": 5}, "Ils ont laissé leurs cartes en remerciement."]]},
	{"id": "ours", "qui": "Écuyère du château", "tenue": "femmes/Adventurer", "texte": "Un ours dort dans la chapelle. Il ronfle plus juste que le chœur.",
		"reponses": [["Le laisser dormir", {"moral": 5}, "L'ours est parti au printemps. Le chœur le regrette."],
			["L'appâter avec du miel", {"nourriture": -4, "moral": 3}, "Tobias l'a suivi jusqu'au bois. Ils s'entendent bien."], ["Faire payer l'entrée", {"or": 35, "moral": -2}, "L'ours n'a rien touché sur les recettes."]]},
	{"id": "impots", "qui": "Ambroise, copiste", "tenue": "hommes/Suit", "texte": "Les caisses peuvent se remplir plus vite. Il suffit d'une petite taxe sur les fenêtres.",
		"reponses": [["Non. Le jour est gratuit", {"moral": 7}, "Ce soir-là, tout le monde a ouvert ses volets."],
			["Seulement au château", {"or": 20, "moral": 1}, "Tu as quarante-deux fenêtres. Tu l'apprends aujourd'hui."], ["D'accord pour la taxe", {"or": 70, "moral": -10}, "On a muré des fenêtres. Le pays s'est assombri."]]},
	{"id": "savant", "qui": "Un savant mouillé", "tenue": "hommes/Casual_2", "texte": "J'ai trouvé comment voler ! Il me manque de l'or, une falaise et quelqu'un de courageux.",
		"reponses": [["Payer la machine", {"or": -45, "savoir": 14}, "Il a volé onze secondes. Il en parle encore."],
			["Payer la falaise seulement", {"or": -10, "savoir": 5}, "Il a beaucoup appris. Surtout en bas."], ["Lui offrir une serviette", {"moral": 2}, "Il est parti sec, et vexé."]]},
	{"id": "mariage", "qui": "Lisette et Colas", "tenue": "femmes/Casual", "texte": "On se marie ! Les Meules veulent la noce, Combe aussi. Il y a déjà eu des coups de tarte.",
		"reponses": [["Deux noces, un jour chacune", {"nourriture": -10, "moral": 9}, "On a dansé deux jours. Les tartes ont survécu."],
			["La noce au château", {"or": -25, "moral": 7}, "Maëlle a dansé. Personne ne doit le répéter."], ["À vous de trancher", {"moral": -3}, "Ils se sont mariés en barque, à égale distance."]]},
	{"id": "disette", "qui": "Perrine, la meunière", "tenue": "femmes/Worker", "texte": "La pluie a couché la moitié des blés. Il faudra choisir qui mange d'abord.",
		"reponses": [["Ouvrir les réserves", {"nourriture": -14, "moral": 6}, "Personne n'a eu faim. On s'en souviendra."],
			["Acheter du grain au large", {"or": -50}, "Trois navires pleins. Le pain avait un goût de voyage."], ["Chacun se débrouille", {"moral": -12}, "On s'est débrouillé. On t'en veut."]]},
	{"id": "chanson", "qui": "Le crieur", "tenue": "hommes/Punk", "texte": "Il y a une chanson sur toi. Elle est drôle. Elle n'est pas gentille.",
		"reponses": [["La chanter avec eux", {"moral": 8}, "Tu chantes faux. Ils t'adorent."],
			["Commander le couplet suivant", {"or": -12, "moral": 5}, "Le couplet suivant est gentil. On l'oublie déjà."], ["L'interdire", {"moral": -9, "or": 10}, "Maintenant, tout le royaume la connaît."]]},
	{"id": "pierre", "qui": "Solène, la veilleuse", "tenue": "femmes/Witch", "texte": "L'orage a ouvert la montagne. Dedans, il y a des signes. Et un drôle de silence.",
		"reponses": [["Recopier les signes", {"savoir": 12}, "Philomène Strate a pleuré en voyant les copies. De joie."],
			["Refermer la montagne", {"moral": 4}, "Certaines portes ont le droit de rester fermées."], ["Vendre les pierres", {"or": 60, "moral": -5}, "Elles ornent une cheminée, très loin. Elles n'y chantent plus."]]},
	{"id": "enfants", "qui": "Une classe entière", "tenue": "femmes/Casual_cascade", "texte": "On voudrait être roi, nous aussi. Juste une journée.",
		"reponses": [["Une journée, c'est promis", {"moral": 9, "nourriture": -5}, "Dessert obligatoire, sieste interdite. Le meilleur édit de l'année."],
			["Leur montrer les comptes", {"savoir": 6}, "L'une d'elles a trouvé une erreur d'Ambroise."], ["Le trône n'est pas un jouet", {"moral": -3}, "Ils ont demandé pourquoi il avait des roulettes, alors."]]}]

## L'attaque des hommes gris : trois façons d'y répondre.
const RAID := {"qui": "Garde du château", "tenue": "hommes/Swat", "texte": "Des voiles grises au large ! Ils sont %d, et ils ont apporté des formulaires.",
	"reponses": ["Je mène la défense moi-même", "La garde s'en charge", "Payer leur départ"],
	"aide": ["Un vrai combat dans la cour du château", "Défense du royaume : %d contre %d", "−%d or du trésor"]}

## Quatre façons de faire un grand règne.
const BUTS := {
	"alliance": {"nom": "Alliance", "texte": "Trois alliances scellées", "fin": "Trois pavillons amis flottent sur le château. Orvelane n'est plus seule."},
	"conquete": {"nom": "Conquête", "texte": "Cinq victoires sur les hommes gris", "fin": "Ils ne viennent plus. Sur leurs cartes, Orvelane porte une croix, et un conseil : éviter."},
	"savoir": {"nom": "Savoir ancien", "texte": "Les neuf découvertes", "fin": "On vient de toutes les mers poser des questions à Orvelane. Elle répond, souvent par une autre question."},
	"prosperite": {"nom": "Prospérité", "texte": "Vingt-cinq ouvrages bâtis", "fin": "Il n'y a plus un toit qui fuit, plus une table vide. Les vieux disent qu'ils l'avaient prédit."}}
