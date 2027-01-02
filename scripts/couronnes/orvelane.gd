extends RefCounted
## La couronne d'Orvelane : toutes les données de la quête « Le Trône vide », jouée par scripts/couronne.gd.
## Les positions [x, z] sont dans le repère du royaume (voir scripts/orvelane.gd).
## Une voix se gagne par le cœur, par la force ou par le négoce. Genres : « ramasser », « combat », « apporter », « course ».

const ILE := "orvelane"
const NOM := "Orvelane"
const TITRE := "Le Trône vide"
## Ce qu'il faut avoir fait avant que la régente n'appelle.
const CONDITION := "mission:baron_ronce,mission:fanal_rallume"
const REGENT := "Maëlle d'Orvel, la régente"
## Où se tient le Comte, où se battent ses hommes, et la porte de la salle du trône (repère du lieu « chateau »).
const COUR := Vector2(7.5, 17.0)
const BATAILLE := Vector2(0.0, 22.0)
const PORTE := Vector3(0.0, 1.2, -4.9)

const APPEL := ["Te voilà enfin. Ferme la grille… Non, laisse. De toute façon, il est déjà dans la cour.",
	"Un homme en manteau lie-de-vin, avec des soldats sans drapeau. Le Comte Ambroise Vauclair. Il tient un acte scellé.",
	"Il y est écrit qu'Orvelane n'a jamais eu de roi. Que mon père n'a pas existé. Que je suis… une erreur de copie.",
	"Mais il reste la Vieille Loi, celle que personne n'a pu gratter : la couronne va à qui porte les quatre voix. Le Quai, la Meule, la Ruche et le Feu.",
	"Moi, mon nom est rayé. Le tien, non. Veux-tu demander ces voix, et te présenter au trône ?"]
const APPEL_CHOIX := ["Je me présente.", "Pas encore."]
const APPEL_OUI := ["Alors va les voir : Eudes au port, Perrine aux moulins, Tobias aux ruches, Solène au fanal.",
	"Chacun te demandera quelque chose. Tu peux y mettre du cœur, tes poings ou ta bourse. Orvelane s'en souviendra."]
const ATTENTE := ["Il te manque encore des voix. Je compte sur mes doigts, le soir, comme une enfant.",
	"Le Comte aussi compte. Lui, ce sont ses soldats."]

const VOIX := {
	"quai": {"nom": "La voix du Quai", "qui": "Eudes, maître du port", "lieu": [-368, 40], "blason": Color(0.06, 0.16, 0.3),
		"lignes": ["La voix du Quai ? Elle est enrouée, mon ami. Regarde mon livre de bord.",
			"Les hommes du Comte ont arraché une page par marin. Plus de page, plus de nom. Plus de nom, plus de solde, plus de tombe.",
			"Ils ont même jeté leurs plaques dans les dunes. Alors, dis-moi comment tu t'y prends, toi."],
		"voies": {
			"coeur": {"choix": "Je retrouverai leurs plaques.", "genre": "ramasser", "nombre": 5, "modele": "medaillon", "libelle": "une plaque de marin", "quete": "Les plaques des marins",
				"oui": ["Cinq plaques, autour du port et le long de la route. Il y a un nom derrière chacune."],
				"places": [[-344, 76], [-330, 8], [-318, 66], [-345, -20], [-300, 84]],
				"merci": ["Jehan Le Gall… Petit-Louis… Maud la Borgne… Tu les as tous retrouvés.", "Je les recopie ce soir, à l'encre qui ne part pas. Le Quai parlera pour toi."]},
			"force": {"choix": "Je chasse ces percepteurs.", "genre": "combat", "nombre": 5, "ou": [-325, 52], "quete": "Les percepteurs du quai",
				"cri": "Percepteurs : « Ce quai n'a plus de maître. Circulez ! »",
				"oui": ["Ils sont cinq, à l'entrée du port. Ils demandent leur nom aux gens, et ils l'effacent."],
				"merci": ["J'ai entendu le plouf d'ici. Le dernier courait encore sur l'eau.", "Le Quai aime ceux qui tiennent la jetée. Tu as notre voix."]},
			"negoce": {"choix": "Je paie ce que le port doit.", "genre": "apporter", "or": 400, "quete": "La dette du port",
				"oui": ["Quatre cents pièces. C'est le prix qu'ils ont mis sur le droit d'accoster chez nous."],
				"merci": ["Payé, tamponné, encadré ! Ils ne peuvent plus fermer le port.", "Tu comptes juste et tu tiens parole. Le Quai parlera pour toi."]}}},
	"meule": {"nom": "La voix de la Meule", "qui": "Perrine, la meunière", "lieu": [-60, 232], "blason": Color(0.42, 0.27, 0.05),
		"lignes": ["Une couronne ? Ça ne se mange pas, une couronne.",
			"Les gris ont pris la moisson « pour inventaire ». Un champ qui n'est pas sur leur liste n'a pas le droit de pousser, il paraît.",
			"Trois villages attendent leur pain. Comment tu le fais lever, toi ?"],
		"voies": {
			"coeur": {"choix": "Je ramène les paniers perdus.", "genre": "ramasser", "nombre": 6, "modele": "vivres", "libelle": "un panier de vivres", "quete": "Le pain des trois villages",
				"oui": ["Leurs charrettes ont versé dans les champs, tant elles étaient pleines. Six paniers. Cherche autour des moulins."],
				"places": [[-98, 206], [-24, 214], [-110, 246], [-20, 258], [-72, 274], [-40, 190]],
				"merci": ["Tu as porté ça sur ton dos ? Toi, qu'on veut asseoir sur un trône ?", "On mangera ce soir. La Meule parlera pour toi."]},
			"force": {"choix": "Je reprends la moisson.", "genre": "combat", "nombre": 6, "ou": [-15, 200], "quete": "La moisson saisie",
				"cri": "Inventoristes : « Ce blé n'existe pas. Vous non plus. »",
				"oui": ["Ils campent sur la route, au nord-est des moulins. Ils sont six, et ils mangent NOTRE pain."],
				"merci": ["Ils ont tout laissé : les sacs, les registres, et une botte.", "Qui défend le blé mérite la table. Tu as notre voix."]},
			"negoce": {"choix": "Je t'apporte de quoi refaire les voiles.", "genre": "apporter", "materiaux": {"lin": 6, "coton": 4}, "quete": "Des voiles pour les moulins",
				"oui": ["Ils ont lacéré mes ailes. Six brassées de lin, quatre de coton, et les trois moulins tournent deux fois plus vite."],
				"merci": ["Écoute ça… Le grincement est revenu. C'est le plus beau bruit du monde.", "Tu investis dans le vent, c'est malin. La Meule parlera pour toi."]}}},
	"ruche": {"nom": "La voix de la Ruche", "qui": "Tobias, l'apiculteur", "lieu": [262, 118], "blason": Color(0.5, 0.33, 0.04),
		"lignes": ["Chut… Elles écoutent. Une ruche choisit toujours sa reine, tu savais ? Personne ne la lui impose.",
			"Les soldats du Comte ont enfumé la combe pour compter les abeilles. Compter des abeilles ! La moitié de l'essaim est partie.",
			"Comment ferais-tu revenir ce qui a eu peur ?"],
		"voies": {
			"coeur": {"choix": "Avec des fleurs, et de la patience.", "genre": "ramasser", "nombre": 5, "modele": "herbe_lune", "libelle": "une fleur de lune", "quete": "L'essaim effrayé",
				"oui": ["Cinq fleurs de lune. Elles poussent aux lisières de la combe. Posées près des ruches, elles rassurent."],
				"places": [[226, 92], [298, 96], [300, 140], [238, 156], [270, 78]],
				"merci": ["Là… Tu les entends ? Elles rentrent. Elles te frôlent, et pas une ne pique.", "Elles ont choisi. La Ruche parlera pour toi."]},
			"force": {"choix": "En chassant ce qui fait peur.", "genre": "combat", "nombre": 6, "ou": [222, 150], "quete": "Les enfumeurs",
				"cri": "Enfumeurs : « Cent douze mille quatre cent… Oh non. Il faut tout recompter ! »",
				"oui": ["Les enfumeurs sont à l'ouest de la combe, avec leurs torches et leurs carnets. Ils sont six."],
				"merci": ["Elles t'ont suivi pendant le combat. Une vraie garde royale.", "Une reine protège sa ruche. Tu as notre voix."]},
			"negoce": {"choix": "Avec de meilleures ruches.", "genre": "apporter", "materiaux": {"fer": 4, "cuir": 3}, "quete": "Des ruches neuves",
				"oui": ["Quatre morceaux de fer pour les cercles, trois de cuir pour les volets. Je bâtis le reste."],
				"merci": ["Des portes qui ferment, contre la fumée. Ton miel sera gratuit jusqu'à ta mort.", "Du travail solide, comme j'aime. La Ruche parlera pour toi."]}}},
	"feu": {"nom": "La voix du Feu", "qui": "Solène, la veilleuse", "lieu": [104, -118], "blason": Color(0.38, 0.05, 0.03),
		"lignes": ["Autrefois, la nuit où l'on choisissait un roi, la flamme du fanal descendait jusqu'au château. À la main.",
			"Le Comte a posté des hommes au col pour que plus aucun feu ne descende. Sans flamme, pas de couronnement.",
			"Alors, comment le feu arrivera-t-il dans la cour ?"],
		"voies": {
			"coeur": {"choix": "Dans mes mains, en courant.", "genre": "course", "nombre": 1, "temps": 110, "ou": [108, -106], "quete": "La flamme du couronnement", "libelle": "la flamme du fanal",
				"oui": ["Une mèche ne tient pas deux minutes dans ce vent. La flamme est là, près de la tour : prends-la et cours au château."],
				"merci": ["J'ai vu la cour s'allumer d'ici. J'ai pleuré, un peu. Ne le dis à personne.", "Le Feu a marché avec toi. Il parlera pour toi."]},
			"force": {"choix": "Par le col, que je vais ouvrir.", "genre": "combat", "nombre": 6, "ou": [58, -84], "quete": "Le col du fanal",
				"cri": "Gardes du col : « Aucune lumière ne passe ! Soufflez-moi ça ! »",
				"oui": ["Ils tiennent le chemin en contrebas, vers le carrefour. Six hommes, et pas une lampe allumée."],
				"merci": ["Le col est libre. Deux gamins ont déjà descendu une torche en chantant.", "Le Feu respecte qui ouvre la route. Tu as notre voix."]},
			"negoce": {"choix": "Je finance cent lanternes.", "genre": "apporter", "or": 450, "quete": "Cent lanternes",
				"oui": ["Cent lanternes, une par maison : ils ne pourront pas toutes les souffler. Il y en a pour quatre cent cinquante pièces."],
				"merci": ["Cette nuit, d'ici, on croirait que le ciel est tombé dans la vallée.", "Tu as allumé cent fenêtres. Le Feu parlera pour toi."]}}},
}

## Le surnom que l'on garde, selon la manière la plus employée.
const SURNOMS := {"coeur": "Cœur-Ouvert", "force": "Poing-Levé", "negoce": "Parole-d'Or"}
const COMMENTAIRES := {
	"coeur": "Ils disent « Cœur-Ouvert », dans les villages. On ne leur a rien soufflé.",
	"force": "Ils disent « Poing-Levé », dans les villages. Avec un peu de crainte, et beaucoup de fierté.",
	"negoce": "Ils disent « Parole-d'Or », dans les villages. Personne n'a eu à recompter."}

const COMTE := {"nom": "Le Comte Ambroise Vauclair", "chef": "vauclair", "vie": 900, "degats": 25,
	"lignes": ["Ah, notre pirate ! Comte Vauclair, pour vous servir. Enfin, pour servir ceux qui écrivent.",
		"Comprenez-moi : un royaume sans roi est un royaume bien rangé. Je ne vole rien. Je range.",
		"Mille pièces d'or, et vous reprenez la mer ce soir. Personne ne saura. Tout s'efface, vous savez."],
	"choix": ["Garde ton or.", "Et toi, qui t'effacera ?"],
	"reponses": [["Quel dommage. J'avais déjà préparé la gomme."],
		["…", "Voilà une question qu'on ne pose pas. Bonsoir."]]}

const CONSEIL := ["Quatre voix. Je n'osais plus y croire.", "%s",
	"Le Comte a compris, lui aussi : ses hommes ferment la cour. Il ne partira pas sans qu'on l'y pousse.",
	"C'est toi qui te présentes. Dis-moi comment tu veux en finir."]
const CONSEIL_CHOIX := ["Devant tout le monde : au vote !", "En duel, lui et moi.", "Je vais prouver que son acte est faux."]
const CONSEIL_REPONSES := [
	["Quai, Meule, Ruche, Feu : quatre voix pour toi, zéro pour lui. Il va très mal le prendre. Prépare-toi."],
	["Il se croit la plus fine lame des sept mers. Méfie-toi : il ne frappe jamais là où il regarde."],
	["Les Cinq Signatures ! Notre page de pierre… Elle porte la marque de mon aïeul, à côté des quatre autres rois.", "Ses soldats savent lire, tu sais. Regarde-les : ils posent leurs armes. Il est tout seul, maintenant."]]
const SANS_PREUVE := ["Je te crois, mais il nous faut une pierre, pas une parole. Il dort une fresque près d'ici, à l'ouest du royaume.",
	"Philomène Strate, sur l'île du Départ, sait réveiller ces pierres-là. Sinon, choisis le vote ou l'épée."]
const VAGUES := [5, 6]
const CRI := "Le Comte Vauclair : « Un vote ? Messieurs, comptez les voix. Puis supprimez-les. »"
const CRI_DUEL := "Le Comte Vauclair : « Enfin une conversation entre gens bien élevés. En garde ! »"

const JUGEMENT := ["Assez… assez ! Ma lame, tenez. Elle n'a jamais été à moi, de toute façon.",
	"Vous voulez savoir qui m'envoie ? Une main gantée, une page blanche, ma signature au bas. Je n'ai jamais vu de visage.",
	"Le Grand Registre ne perd pas les royaumes. Il les range. Vingt couronnes, vingt tiroirs. Le vôtre vient de s'ouvrir.",
	"Alors… qu'écrivez-vous, pour moi ?"]
const JUGEMENT_CHOIX := ["Tu recopieras chaque nom effacé.", "Quitte ce royaume, et vite."]
const JUGEMENT_REPONSES := [["Recopier ? Tous ? … C'est long. C'est juste. Donnez-moi une plume."],
	["Je pars. Mais gardez une bougie allumée : ils reviendront avec une encre plus noire."]]
const JUGEMENT_FAITS := ["vauclair_copiste", "vauclair_banni"]

const TRONE := ["Entre, je t'en prie. Pousse la grande porte. Toute la salle t'attend.", "Et respire. Ça grince un peu, un trône qui n'a pas servi."]
const SALLE := ["Le Quai est là. La Meule est là. La Ruche est là. Le Feu est là. Quatre voix, et la tienne.",
	"Cette couronne a dormi trente ans sous un drap. Elle est plus légère qu'on ne croit, et plus lourde qu'elle n'en a l'air.",
	"La Vieille Loi dit : « Qui l'a gagnée en fait ce qu'il veut. » Alors, qu'en fais-tu ?"]
const SALLE_CHOIX := ["Je la porte.", "Je la partage avec Maëlle.", "Je la rends au Conseil."]
const DECISIONS := [
	{"cle": "prise", "fait": "couronne_orvelane_prise", "objet": "tete_6_orvelane", "message": "%s %s règne sur Orvelane !",
		"paroles": ["Alors baisse la tête. Là. Ne bouge plus.", "Peuple d'Orvelane, le trône n'est plus vide !"],
		"apres": ["Majesté… Je plaisante. Enfin, non. C'est bien ton trône.", "Je tiens les comptes, tu tiens le cap. On fera un drôle de royaume, et un bon."],
		"salut": "Le garde se redresse d'un coup : « Majesté ! »"},
	{"cle": "partagee", "fait": "couronne_orvelane_partagee", "objet": "tete_6_partagee", "message": "%s %s et Maëlle règnent ensemble sur Orvelane !",
		"paroles": ["La… partager ? Le cercle s'ouvre en deux, tu savais ? Mon père disait que c'était un défaut.", "Ce n'était pas un défaut. Peuple d'Orvelane, vous avez deux têtes dures pour le prix d'une !"],
		"apres": ["Ma moitié de couronne penche à gauche. La tienne ?", "Va, prends la mer. Je garde la maison, et toi tu gardes l'horizon."],
		"salut": "Le garde salue deux fois : « Une fois pour vous, une fois pour Dame Maëlle ! »"},
	{"cle": "rendue", "fait": "couronne_orvelane_rendue", "objet": "bijou_6_conseil", "message": "Orvelane se gouverne elle-même. %s %s siège au Conseil !",
		"paroles": ["Tu la poses… là ? Sur la table, au milieu de nous tous ?", "Alors nous serons quatre voix, et la tienne pour trancher. Prends l'anneau du Conseil : il ouvre toutes nos portes."],
		"apres": ["Le Conseil a débattu trois heures du prix du pain. C'était magnifique.", "Ta chaise reste libre. Reviens trancher, de temps en temps."],
		"salut": "Le garde sourit : « Bonjour, Conseil ! Moi aussi j'ai voté, vous savez. »"},
]
const GARDES := ["Garde du château", "Garde de la porte"]
## Qui se tient dans la salle du trône : [voix, x, z, lacet], repère de la salle.
const ASSEMBLEE := [["quai", -3.0, -3.6, 70.0], ["meule", -3.2, -1.4, 80.0], ["ruche", 3.0, -3.6, -70.0], ["feu", 3.2, -1.4, -80.0]]
## Bannières, tentures et dorures de la salle.
const COULEURS := [Color(0.05, 0.1, 0.19), Color(0.33, 0.035, 0.06), Color(0.72, 0.5, 0.2)]
const TENUES := {"Maëlle d'Orvel, la régente": "femmes/Medieval", "Eudes, maître du port": "hommes/Suit", "Perrine, la meunière": "femmes/Worker",
	"Tobias, l'apiculteur": "hommes/Farmer", "Solène, la veilleuse": "femmes/Witch"}
## Ce que chacun dit dans la salle du trône.
const DANS_LA_SALLE := {
	"Eudes, maître du port": ["J'ai mis mes bottes propres. Si, si, regarde."],
	"Perrine, la meunière": ["J'ai apporté une brioche. On ne couronne personne le ventre vide."],
	"Tobias, l'apiculteur": ["Une abeille est entrée avec toi. C'est bon signe. C'est même la loi."],
	"Solène, la veilleuse": ["Ce soir, le fanal brûlera en bleu. J'ai gardé la poudre trente ans pour ça."]}
const COPISTE := {"nom": "Ambroise, copiste", "tenue": "hommes/Suit",
	"lignes": ["Jehan Le Gall… deux « l ». Maud la Borgne… Il m'en reste quatre mille deux cent six.", "Le plus étrange ? Je crois que j'aime ça. Écrire, au lieu de gratter."]}
