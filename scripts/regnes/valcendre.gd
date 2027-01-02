extends RefCounted
## Gouverner Valcendre, tout en données (même format que scripts/regnes/orvelane.gd). Les bâtiments propres au pays des forgerons sont
## dessinés par scripts/ouvrages_valcendre.gd. "IMAGES" = les photos des découvertes et des voisins (outils/photographier_ouvrages.gd).

const NOM := "Valcendre"
const CONSEILLERE := "Honorine"
const REGENTE := {"nom": "Honorine Braseval, la doyenne", "tenue": "femmes/Medieval"}
const DEPART := {
	"prise": {"nourriture": 16, "or": 210, "savoir": 4, "moral": 48},
	"partagee": {"nourriture": 20, "or": 170, "savoir": 8, "moral": 58},
	"rendue": {"nourriture": 24, "or": 140, "savoir": 10, "moral": 68}}
const TITRES := {"prise": "Tu portes la couronne", "partagee": "Tu règnes avec Honorine", "rendue": "Les Maîtres règnent, et t'écoutent"}
## Un pays riche en fer et pauvre en pain.
const BASE := {"nourriture": 5, "or": 26, "savoir": 2}

const MAQUETTE := [["forge_royale", -116, -30, -90, {}, 0.9], ["jacquemart", -245, -40, -90, {}, 1.0], ["thermes", 248, 234, 0, {}, 0.9],
	["pressoir", -119, 162, 0, {}, 1.0], ["noria", 32, 206, 0, {}, 1.2], ["noria", -14, 230, 0, {}, 1.2], ["haut_fourneau", 62, -104, 0, {}, 0.9]]

const LIEUX := {
	"port": {"nom": "Port-Tison", "sous": true, "devise": "L'eau siffle, l'acier part.", "ouvrages": [
		{"id": "criee", "nom": "La criée fumante", "texte": "Le poisson arrive cru. Il ne le reste pas longtemps.", "cout": 60, "jour": {"nourriture": 4}, "ou": [2, 28], "rayon": 7.0,
			"pose": [["hangar", 0, 0, -90, {"l": 9.0, "p": 6.0}], ["etal", -0.6, -2.4, 2.4, -90], ["etal", -0.6, 2.2, 2.4, -90], ["q:Prop_Barrel", -2.4, 5.4, 1.0, 0]]},
		{"id": "comptoir", "nom": "Le comptoir de l'acier", "texte": "On y pèse tout. Même les promesses.", "cout": 90, "jour": {"or": 12}, "ou": [12, -32], "rayon": 8.0,
			"pose": [["entrepot", 0, 0, -90, {}]]},
		{"id": "ancrerie", "nom": "La fonderie d'ancres", "texte": "La moitié des bateaux du monde tient à une ancre d'ici.", "cout": 140, "jour": {"or": 15}, "ou": [6, 44], "rayon": 8.5,
			"pose": [["ancrerie", 0, 0, -90, {}], ["n:log_stack", 2.0, 7.2, 1.3, 0]]},
		{"id": "batterie", "nom": "La batterie basse", "texte": "Des canons fondus à dix pas. Livraison comprise.", "cout": 140, "defense": 6, "ou": [0, -46], "rayon": 7.5,
			"pose": [["batterie", 0, 0, 90, {}]]},
		{"id": "signal", "nom": "Le grand sémaphore", "texte": "Deux bras de fer rouge. On les lit même dans la fumée.", "cout": 110, "defense": 4, "jour": {"savoir": 1}, "ou": [22, 30], "rayon": 5.0,
			"pose": [["semaphore", 0, 0, -90, {}]]}]},
	"place": {"nom": "Enclumont", "devise": "On se lève au marteau, on se couche au marteau.", "ouvrages": [
		{"id": "ecole", "nom": "L'école des apprentis", "texte": "Nuée a choisi le premier banc. Et le deuxième.", "cout": 80, "jour": {"savoir": 3}, "moral": 3, "ou": [-4, -48], "rayon": 7.5,
			"pose": [["ecole", 0, 0, -90, {"cloche": true}]]},
		{"id": "soufflet", "nom": "Le grand soufflet", "texte": "Deux poumons de cuir. Tout le quartier respire avec lui.", "cout": 100, "jour": {"or": 13}, "ou": [-8, 46], "rayon": 6.5,
			"pose": [["grand_soufflet", 0, 0, -90, {}]]},
		{"id": "orgue", "nom": "L'orgue à vapeur", "texte": "Accordé sur le volcan. Il ne joue jamais deux fois pareil.", "cout": 150, "moral": 9, "ou": [40, -40], "rayon": 6.5,
			"pose": [["orgue_vapeur", 0, 0, -90, {}]]},
		{"id": "hospice", "nom": "La maison des brûlés", "texte": "De l'ombre, du baume, et un lit côté jardin.", "cout": 120, "moral": 8, "ou": [38, 42], "rayon": 8.0,
			"pose": [["maison", 0, 0, -90, {"v": 3}], ["jardin", -8.0, 0, 90, {"l": 6.0, "p": 3.0}]]},
		{"id": "statue", "nom": "Ta statue", "texte": "Coulée d'un seul jet. Ferréol a refait le nez deux fois.", "cout": 200, "moral": 10, "ou": [-40, 22], "rayon": 5.0,
			"pose": [["statue", 0, 0, -90, {}]]}]},
	"chateau": {"nom": "Le palais-forge", "devise": "Le feu n'y dort jamais.", "ouvrages": [
		{"id": "garde", "nom": "La caserne des Casques Noirs", "texte": "Des lits secs, des boucliers chauds, une soupe épaisse.", "cout": 90, "defense": 5, "ou": [46, -20], "rayon": 8.0,
			"pose": [["entrepot", 0, 0, 0, {"garde": true}], ["q:Prop_Cannon", 6.6, 3.4, 1.6, 0]]},
		{"id": "moules", "nom": "La rotonde des moules", "texte": "Cent ans de formes, rangées par âge. Honorine en a la clé.", "cout": 160, "jour": {"savoir": 5}, "ou": [-46, -12], "rayon": 8.0,
			"pose": [["rotonde", 0, 0, 0, {}]]},
		{"id": "voliere", "nom": "La volière aux messagers", "texte": "Des cormorans couleur de suie. Ils te trouvent sur toutes les mers.", "cout": 120, "jour": {"savoir": 2}, "ou": [-44, 20], "rayon": 5.5,
			"effet": "Tu peux gouverner de partout, depuis la carte du monde.", "pose": [["voliere", 0, 0, 0, {}]]},
		{"id": "martinet", "nom": "Le marteau à eau", "texte": "Il frappe comme dix forgerons, et ne réclame jamais à boire.", "cout": 150, "jour": {"or": 15}, "ou": [-21, -72], "rayon": 7.0,
			"pose": [["martinet", 0, 0, 0, {}]]},
		{"id": "coupe_feu", "nom": "Le mur coupe-feu", "texte": "Il détourne la lave. Et les gens mal intentionnés.", "cout": 190, "defense": 8, "ou": [4, -50], "rayon": 8.0,
			"pose": [["coupe_feu", 0, 0, 180, {}], ["q:Prop_Cannon", -2.2, 1.6, 1.6, 180], ["q:Prop_Cannon", 2.2, 1.6, 1.6, 180]]}]},
	"marches": {"nom": "Les Cent-Marches", "devise": "Chaque champ a fallu le porter.", "ouvrages": [
		{"id": "grenier", "nom": "Le grenier des terrasses", "texte": "Haut perché. Les rats comptent les marches et renoncent.", "cout": 60, "jour": {"nourriture": 4}, "ou": [12, -48], "rayon": 7.0,
			"pose": [["grenier", 0, 0, 0, {}]]},
		{"id": "canal", "nom": "La troisième noria", "texte": "Clotaire voulait s'arrêter à deux. Il n'a pas tenu.", "cout": 110, "jour": {"nourriture": 7}, "ou": [-33, -18], "rayon": 7.0,
			"pose": [["noria", 0, 0, 0, {}]]},
		{"id": "verger", "nom": "Le verger de cendre", "texte": "Des abricots énormes. Le volcan n'est pas que mauvais voisin.", "cout": 90, "jour": {"nourriture": 4}, "moral": 4, "ou": [45, -30], "rayon": 9.0,
			"pose": [["verger", 0, 0, 0, {}]]},
		{"id": "serre", "nom": "La serre tiède", "texte": "Chauffée par la montagne. Des salades en plein hiver.", "cout": 130, "jour": {"nourriture": 4, "savoir": 2}, "ou": [39, -12], "rayon": 7.5,
			"pose": [["serre", 0, 0, 0, {}]]},
		{"id": "fete", "nom": "La grange du Dernier Sac", "texte": "Qui porte le dernier sac paie à boire. Tout le monde court.", "cout": 150, "moral": 9, "jour": {"or": 4}, "ou": [-50, -50], "rayon": 9.0,
			"pose": [["entrepot", 0, 0, 0, {"fete": true}], ["bottes", -6.6, 3.0, 20, {"nombre": 2}]]}]},
	"bains": {"nom": "Les Bains de Brume", "devise": "On y entre fâché, on en sort cuit.", "ouvrages": [
		{"id": "sels", "nom": "Le pavillon des sels", "texte": "Blancs pour la peau, roses pour l'humeur.", "cout": 80, "jour": {"or": 11}, "ou": [-42, -10], "rayon": 6.0,
			"pose": [["pavillon_des_sels", 0, 0, 0, {}]]},
		{"id": "bassin", "nom": "Le bassin des anciens", "texte": "Trois cents ans de dos qui ne font plus mal.", "cout": 110, "moral": 8, "ou": [40, -12], "rayon": 7.5,
			"pose": [["bassin_chaud", 0, 0, 0, {"rayon": 4.6}], ["brasero", 6.2, 2.4, 0, {}]]},
		{"id": "etang", "nom": "L'étang aux carpes", "texte": "Vingt carpes. Dame Ondéline les appelle toutes par leur nom.", "cout": 90, "jour": {"nourriture": 3}, "moral": 4, "ou": [4, 46], "rayon": 7.0,
			"pose": [["etang", 0, 0, 0, {}]]},
		{"id": "auberge", "nom": "L'auberge des vapeurs", "texte": "On dort au chaud, même sans couverture.", "cout": 140, "jour": {"or": 14}, "ou": [-36, 34], "rayon": 7.5,
			"pose": [["maison", 0, 0, 0, {"v": 1}], ["n:pot_large", 4.6, 3.6, 0.9, 0], ["n:pot_small", 5.3, 2.4, 0.7, 0]]},
		{"id": "kiosque", "nom": "Le kiosque des bruines", "texte": "Un quatuor y joue le soir. On les entend, on les devine.", "cout": 160, "moral": 10, "ou": [38, 36], "rayon": 5.5,
			"pose": [["kiosque", 0, 0, 0, {}]]}]},
	"clos": {"nom": "Le Clos du Vieux Sarment", "devise": "La vigne pleure, le tonneau chante.", "ouvrages": [
		{"id": "chai", "nom": "Le chai voûté", "texte": "Il y fait frais toute l'année. Anthelme y dort l'été.", "cout": 90, "jour": {"or": 11}, "ou": [-34, -14], "rayon": 7.5,
			"pose": [["chai", 0, 0, 0, {}]]},
		{"id": "treilles", "nom": "Les jeunes vignes", "texte": "Plantées dans la cendre. Elles ont déjà du caractère.", "cout": 70, "jour": {"nourriture": 2, "or": 5}, "ou": [30, -12], "rayon": 8.5,
			"pose": [["vignes", 0, 0, 0, {}]]},
		{"id": "theatre", "nom": "Le théâtre du volcan", "texte": "Le décor fume tout seul. Les acteurs aussi, parfois.", "cout": 150, "moral": 8, "jour": {"or": 4}, "ou": [54, -30], "rayon": 9.0,
			"pose": [["theatre", 0, 0, 0, {}]]},
		{"id": "observatoire", "nom": "La tour du Guetteur", "texte": "On y surveille la montagne. Elle surveille aussi.", "cout": 180, "jour": {"savoir": 6}, "ou": [36, 6], "rayon": 7.0,
			"pose": [["observatoire", 0, 0, 0, {}]]},
		{"id": "sanctuaire", "nom": "Le cercle des éteints", "texte": "Une pierre par forgeron. On y pose son marteau, un instant.", "cout": 130, "moral": 9, "ou": [-38, 20], "rayon": 6.5,
			"pose": [["cercle", 0, 0, 0, {}]]}]},
}

const VOISINS := {
	"orvelane": {"nom": "Le royaume d'Orvelane", "court": "Orvelane", "bord": 285.0, "amitie": 35, "image": "voisin_orvelane",
		"mot": "« Du blé contre des socs. Nos grands-mères faisaient déjà ce marché. »"},
	"sablier": {"nom": "Les caravaniers de l'Île Sablier", "court": "L'Île Sablier", "bord": 25.0, "amitie": 20, "image": "voisin_sablier",
		"mot": "« Votre feu, notre soleil. L'un des deux devrait se reposer. »"},
	"mycelia": {"nom": "Les cueilleurs de Mycélia", "court": "Mycélia", "bord": 95.0, "amitie": 25, "image": "voisin_mycelia",
		"mot": "« Parlez moins fort. Les petits dorment encore sous la mousse. »"},
	"amiraute": {"nom": "L'Amirauté d'Airain", "court": "L'Amirauté", "bord": 200.0, "amitie": 0, "ennemi": true, "image": "voisin_amiraute",
		"mot": "« Vos canons portent loin. Il nous en faut la liste. »"}}
const ACTIONS := {
	"ambassade": {"nom": "Envoyer une ambassade", "texte": "Un couteau d'honneur, offert par le manche.", "cout": 30, "amitie": 20, "a": 99},
	"route": {"nom": "Ouvrir une route marchande", "texte": "Nos clous chez eux, leur pain chez nous.", "cout": 60, "de": 40, "amitie": 10, "jour": {"or": 6, "nourriture": 3}, "une_fois": true},
	"savants": {"nom": "Échanger des apprentis", "texte": "Ils reviennent avec un accent et trois idées.", "cout": 50, "de": 55, "amitie": 10, "jour": {"savoir": 3}, "une_fois": true},
	"alliance": {"nom": "Sceller une alliance", "texte": "Deux anneaux soudés. Pour les séparer, il faut le vouloir.", "cout": 100, "de": 75, "moral": 5, "defense": 4, "une_fois": true, "alliance": true}}
const ACTIONS_ENNEMI := {
	"espions": {"nom": "Glisser un espion", "texte": "Il répare leurs serrures. Il en garde les doubles.", "cout": 50, "jour": {"savoir": 2}, "defense": 3, "une_fois": true},
	"papiers": {"nom": "Brûler leurs registres", "texte": "Ici, on sait très bien faire du feu.", "cout": 80, "conquete": 1, "moral": 5, "une_fois": true},
	"defi": {"nom": "Les défier devant la forge", "texte": "Qu'ils viennent. On leur tiendra la porte, avec des gants.", "cout": 0, "bataille": 7},
	"treve": {"nom": "Payer une trêve", "texte": "Dix jours de calme. Le temps de refondre quelques canons.", "cout": 90, "treve": 10}}

const DECOUVERTES := [
	{"chemin": "Le feu", "pas": [
		{"id": "double_souffle", "nom": "Le double souffle", "texte": "Deux soufflets valent mieux qu'un forgeron essoufflé.", "savoir": 12, "jour": {"or": 7}},
		{"id": "lave_sage", "nom": "La lave domptée", "texte": "Elle coule où l'on veut, si on le demande poliment.", "savoir": 30, "rabais": 0.25, "pages": 2},
		{"id": "bronze_chantant", "nom": "Le bronze qui chante", "texte": "La recette des Anciens : du cuivre, de l'étain, et une note.", "savoir": 60, "jour": {"or": 18}, "pages": 5}]},
	{"chemin": "La terre", "pas": [
		{"id": "cendre", "nom": "Semer dans la cendre", "texte": "Ce qui brûle un jour nourrit cent ans.", "savoir": 12, "jour": {"nourriture": 5}},
		{"id": "citernes", "nom": "Les citernes profondes", "texte": "La pluie d'avril, servie fraîche en août.", "savoir": 30, "jour": {"nourriture": 4}, "moral": 5},
		{"id": "pouls", "nom": "Le pouls du volcan", "texte": "Il prévient toujours. Il fallait savoir où poser l'oreille.", "savoir": 60, "moral": 8, "defense": 8, "pages": 4}]},
	{"chemin": "Les gens", "pas": [
		{"id": "compagnonnage", "nom": "Le tour des apprentis", "texte": "Un an chez chaque maître. Et chez chaque aubergiste.", "savoir": 12, "moral": 8},
		{"id": "poincons", "nom": "Un poinçon pour chacun", "texte": "On signe ce qu'on fait. Plus personne ne bâcle.", "savoir": 30, "calme": 1},
		{"id": "livre_du_feu", "nom": "Le livre du feu", "texte": "Chacun y écrit son secret. Le voler n'a plus de sens.", "savoir": 60, "moral": 15, "pages": 7}]}]

const AUDIENCES := [
	{"id": "marteau", "qui": "Ferréol, le maître-fondeur", "tenue": "hommes/Worker", "texte": "Mon voisin forge à trois heures du matin. Il dit que c'est l'inspiration.",
		"reponses": [["Forge interdite la nuit", {"moral": 4, "or": -10}, "Le silence est revenu. Les chats aussi."],
			["L'inspiration est sacrée", {"savoir": 5, "moral": -3}, "Il a inventé une charnière. Il en parle toute la nuit."], ["Vous forgerez ensemble", {"or": 25}, "Ils font deux fois plus de bruit. Et deux fois plus de casseroles."]]},
	{"id": "apprentie", "qui": "Nuée, l'apprentie", "tenue": "femmes/Casual", "texte": "J'ai cassé l'enclume du palais. Je ne savais pas que ça se pouvait.",
		"reponses": [["Lui en offrir une à elle", {"or": -30, "moral": 7}, "Elle dort à côté. Elle lui a donné un nom."],
			["Chercher la fêlure avec elle", {"savoir": 9}, "L'enclume était creuse depuis un siècle. Personne n'avait osé le dire."], ["Elle paiera en travail", {"or": 20, "moral": -4}, "Elle a fini en avance. Les Maîtres sont vexés."]]},
	{"id": "carpes", "qui": "Dame Ondéline", "tenue": "femmes/Formal", "texte": "Un marchand veut acheter l'eau de nos bains. Toute l'eau.",
		"reponses": [["Lui vendre un flacon", {"or": 35}, "Il en a fait vingt mille flacons. Nous ne demandons pas comment."],
			["L'eau n'est à personne", {"moral": 7}, "On l'a gravé à l'entrée. Les enfants s'en servent pour éclabousser."], ["Lui proposer un bain", {"moral": 3, "savoir": 4}, "Il est entré marchand. Il est ressorti jardinier."]]},
	{"id": "grele", "qui": "Basilia, la planteuse", "tenue": "femmes/Worker", "texte": "Il a plu des cailloux chauds sur la quarantième marche. Les choux sont cuits.",
		"reponses": [["Festin de choux pour tous", {"nourriture": 8, "moral": 3}, "On a mangé du chou quatre jours. On ne rit plus du chou."],
			["Payer les dégâts", {"or": -35, "moral": 6}, "Elle a replanté. Plus loin du volcan, cette fois."], ["C'est la montagne", {"moral": -8}, "La montagne a bon dos, disent-ils."]]},
	{"id": "vin", "qui": "Anthelme, le vigneron", "tenue": "hommes/Farmer", "texte": "Un tonneau a disparu. Il était plein. J'ai des soupçons sur tout le monde.",
		"reponses": [["Chercher qui chante", {"moral": 5}, "Neuf personnes chantaient. Le tonneau aussi, presque."],
			["Ouvrir un deuxième tonneau", {"or": -15, "moral": 8}, "Le premier est revenu tout seul, pour ne pas rater ça."], ["Fouiller les caves", {"or": 30, "moral": -7}, "On a trouvé trois tonneaux. Aucun n'était le sien."]]},
	{"id": "jumeau", "qui": "Bertille la pesandière", "tenue": "femmes/Medieval", "texte": "Ma balance dit que l'ancien trésorier mentait. Ma balance ne ment pas.",
		"reponses": [["Publier les vrais comptes", {"savoir": 6, "moral": 4}, "On a lu les comptes sur la place. Il y a eu des rires, puis un silence."],
			["Récupérer l'or en douce", {"or": 55, "moral": -4}, "Il était sous le plancher. Les comptes, eux, y sont encore."], ["Oublier tout cela", {"moral": -6}, "La balance penche encore, quand tu passes."]]},
	{"id": "fumee", "qui": "Lazare, le rétameur", "tenue": "hommes/Adventurer", "texte": "On ne voit plus les étoiles, avec toutes ces cheminées. Mon fils croit qu'on les a vendues.",
		"reponses": [["Une nuit sans feu par mois", {"or": -20, "moral": 9}, "Toute la ville sur les toits. Personne n'a parlé fort."],
			["Des cheminées plus hautes", {"or": -45, "savoir": 8}, "La fumée passe au-dessus. Les étoiles aussi, parfois."], ["La fumée, c'est du pain", {"or": 25, "moral": -6}, "Son fils dessine des étoiles sur les murs."]]},
	{"id": "disette", "qui": "Gaspardine l'aubergiste", "tenue": "femmes/Worker", "texte": "Le bateau de farine a coulé. Il reste du fer. Ça se mange mal.",
		"reponses": [["Ouvrir les réserves", {"nourriture": -12, "moral": 6}, "Une soupe claire, et personne sans bol."],
			["Troquer des outils", {"or": -40, "nourriture": 6}, "Orvelane a envoyé trois charrettes. Et une tarte."], ["Serrer la ceinture", {"moral": -11}, "Le forgeron a vendu beaucoup de trous de ceinture."]]},
	{"id": "statue_honorine", "qui": "Petit-Louis, le souffleur", "tenue": "hommes/Casual_2", "texte": "On a soufflé un verre si fin qu'on entend la mer dedans. Qu'en fait-on ?",
		"reponses": [["Le poser sur la place", {"moral": 7}, "On fait la queue pour l'écouter. Même les sourds."],
			["L'étudier", {"savoir": 11}, "Ce n'était pas la mer. C'était une cloche, très loin."], ["Le vendre", {"or": 60, "moral": -5}, "L'acheteur n'entend rien. Il n'ose pas l'avouer."]]},
	{"id": "enfants", "qui": "Les gamins du port", "tenue": "femmes/Casual_cascade", "texte": "On a trouvé un œuf dans la cendre. Il est tiède. On peut le garder ?",
		"reponses": [["Gardez-le au chaud", {"moral": 9}, "C'était un caillou. Ils l'aiment quand même. Il a un bonnet."],
			["Le montrer aux savants", {"savoir": 6}, "Un caillou, disent-ils. Un caillou qui a bougé."], ["Le remettre où il était", {"moral": -2}, "Le lendemain, la cendre était vide."]]}]

const RAID := {"qui": "Un Casque Noir", "tenue": "hommes/Swat", "texte": "Des voiles grises devant Port-Tison ! Ils sont %d, et ils prennent des notes.",
	"reponses": ["Je mène la défense moi-même", "Les Casques Noirs s'en chargent", "Payer leur départ"],
	"aide": ["Un vrai combat dans la cour de la forge", "Défense du royaume : %d contre %d", "−%d or du trésor"]}

const BUTS := {
	"alliance": {"nom": "Alliance", "texte": "Trois alliances scellées", "fin": "Trois anneaux soudés pendent au-dessus du port."},
	"conquete": {"nom": "Conquête", "texte": "Cinq victoires sur les hommes gris", "fin": "Ils ne viennent plus. Leurs casques font de très bons seaux."},
	"savoir": {"nom": "Savoir ancien", "texte": "Les neuf découvertes", "fin": "On traverse les mers pour lire le livre du feu."},
	"prosperite": {"nom": "Prospérité", "texte": "Vingt-cinq ouvrages bâtis", "fin": "Il n'y a plus une forge froide à Valcendre."}}

## Photos des cartes qui ne sont pas des ouvrages : ["navire", type], ["ouvrage", pose, rayon] ou ["morte", objets].
const IMAGES := {
	"voisin_orvelane": ["navire", "brick"], "voisin_sablier": ["navire", "sloop"], "voisin_mycelia": ["navire", "fregate"], "voisin_amiraute": ["navire", "vaisseau"],
	"double_souffle": ["ouvrage", [["grand_soufflet", 0, 0, 40, {}]], 6.0],
	"lave_sage": ["ouvrage", [["rigole", 0, 0, 20, {}]], 5.5],
	"bronze_chantant": ["ouvrage", [["orgue_vapeur", 0, 0, 20, {}]], 4.6],
	"cendre": ["ouvrage", [["jardin", 0, 0, 20, {"l": 9.0, "p": 7.0}]], 5.5],
	"citernes": ["ouvrage", [["noria", 0, 0, 120, {}]], 5.0],
	"pouls": ["ouvrage", [["cercle", 0, 0, 15, {}]], 5.0],
	"compagnonnage": ["morte", [["cross_pein_hammer", 0, 0.02, 0.1, 0.5, 1.6, 0], ["wooden_lantern_01", 0.45, 0, -0.1, 0, 1.0, 0], ["wicker_basket_02", -0.5, 0, -0.1, 0.6, 0.8, 0]]],
	"poincons": ["morte", [["sledgehammer_01", 0.1, 0.02, 0.1, 0.9, 0.7, 0], ["brass_pot_01", -0.5, 0, 0, 0, 1.0, 0], ["brass_goblets", 0.55, 0, 0.1, 0.3, 1.2, 0]]],
	"livre_du_feu": ["morte", [["book_encyclopedia_set_01", 0, 0, 0.1, -0.2, 1.8, 0], ["brass_candleholders", 0.5, 0, 0, 0.0, 1.3, 0], ["wooden_candlestick", -0.55, 0, 0, 0, 1.2, 0]]]}
