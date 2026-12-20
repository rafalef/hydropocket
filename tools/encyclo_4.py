# Contenu de l'encyclopédie HydroPocket — partie 4 (débit réservé, code de Gray, synoptique des protections).
# Uniquement des sources publiques ; exemples fictifs.
from encyclo_1 import fiche

def V(sym, nom, unite):
    return {"s": sym, "nom": nom, "u": unite}

fiche(id="debit-reserve", domaine="Hydraulique", titre="Le débit réservé", niveau="F",
 resume="Le débit réservé est le débit minimal qu'un ouvrage doit laisser en permanence dans le cours d'eau, en aval, pour garantir la vie, la circulation et la reproduction des espèces. La loi fixe un plancher exprimé en fraction du module.",
 role="Il fixe le débit minimal à restituer au cours d'eau en aval d'une prise d'eau ou d'un barrage.",
 essentiel=[
  "Base légale : article L214-18 du code de l'environnement, issu de la loi sur l'eau du 30 décembre 2006.",
  "Plancher général : un dixième du module, c'est-à-dire du débit moyen interannuel du cours d'eau en aval immédiat ou au droit de l'ouvrage.",
  "Plancher abaissé au vingtième du module pour les cours d'eau dont le module dépasse 80 m³/s et pour les ouvrages hydroélectriques de pointe listés par décret.",
  "Ce sont des planchers : le débit réservé retenu est la plus forte valeur entre le débit minimum biologique et le plancher.",
  "Un débit modulé dans l'année est possible si sa moyenne reste au moins égale au plancher et qu'il ne descend jamais sous la moitié de celui-ci."],
 comprendre=[
  "Un cours d'eau court-circuité par une dérivation garde un débit minimal pour que la vie aquatique s'y maintienne. Le module sert de référence parce qu'il résume le régime naturel moyen de la rivière.",
  "La valeur à respecter pour un ouvrage donné figure dans son acte administratif : elle peut être supérieure au plancher légal, et varier selon la saison lorsque l'acte le prévoit."],
 ordres=["1 m³/s = 1 000 L/s.", "Exemple fictif : module 3 m³/s → plancher au dixième de 0,3 m³/s, soit 300 L/s."],
 vigilance=["La valeur et le mode de contrôle applicables sont ceux de l'acte administratif et des consignes de l'ouvrage."],
 terrain=["Lecture de contrôle qui s'approche de la valeur à respecter : à signaler selon les consignes."],
 erreurs=["Prendre le dixième du module pour une valeur cible : c'est un plancher, la valeur fixée peut être plus élevée.", "Confondre le module (débit moyen interannuel) avec le débit d'étiage."],
 formules=[{"f": "Q réservé ≥ module / 10", "v": [V("Q réservé", "débit réservé", "m³/s"), V("module", "débit moyen interannuel", "m³/s")], "ex": "module 3 m³/s → au moins 0,3 m³/s (300 L/s)"}],
 questions=[
  {"q": "Quel est le plancher général du débit réservé ?", "r": "Un dixième du module, débit moyen interannuel du cours d'eau."},
  {"q": "Dans quels cas le plancher peut-il être le vingtième du module ?", "r": "Cours d'eau dont le module dépasse 80 m³/s, et ouvrages hydroélectriques de pointe listés par décret."},
  {"q": "Le dixième du module est-il la valeur à respecter ?", "r": "C'est un plancher : la valeur fixée par l'acte de l'ouvrage peut être plus élevée."}],
 outils=[], liees=["turbine-francis"], sources=["Article L214-18 du code de l'environnement"], prerequis=[])

fiche(id="code-gray", domaine="Instrumentation", titre="Le code de Gray", niveau="I",
 resume="Le code de Gray est un codage binaire où un seul bit change d'une valeur à la suivante. Les codeurs de position, par exemple de niveau, l'utilisent pour éviter les lectures fausses pendant les transitions.",
 role="Il transmet une position ou un niveau sous forme de bits, sans risque de grosse erreur au moment d'une transition.",
 essentiel=[
  "Entre deux valeurs consécutives, un seul bit change.",
  "Intérêt : si plusieurs bits changeaient en même temps, une lecture pendant la transition pourrait donner une valeur très fausse.",
  "Décodage : le premier bit binaire est le premier bit de Gray ; ensuite, chaque bit binaire reste égal au précédent si le bit de Gray vaut 0, et s'inverse s'il vaut 1.",
  "Méthode équivalente des poids alternés : du poids fort vers le poids faible, chaque bit à 1 vaut 2^k − 1 (k = rang depuis la droite), compté alternativement + et −.",
  "La valeur entière obtenue se convertit en grandeur avec la résolution du codeur et sa valeur de référence (talon)."],
 comprendre=[
  "En binaire naturel, passer de 7 (0111) à 8 (1000) fait changer quatre bits. Si un capteur lit pendant ce basculement, il peut voir n'importe quelle combinaison intermédiaire. En Gray, 7 s'écrit 0100 et 8 s'écrit 1100 : un seul bit change, la lecture ne peut se tromper que d'une unité.",
  "Exemple fictif sur 12 bits : 000110101101. Les bits à 1 ont les poids 511, 255, 63, 15, 7 et 1 : 511 − 255 + 63 − 15 + 7 − 1 = 310. Avec une résolution de 0,01 m et un talon fictif de 100 m, la grandeur vaut 103,10 m.",
  "Les deux méthodes donnent toujours le même résultat : HydroPocket le vérifie sur les 4 096 codes de 12 bits."],
 ordres=["12 bits : 4 096 valeurs (0 à 4 095).", "Avec une résolution de 1 cm, 12 bits couvrent un peu plus de 40 m."],
 vigilance=["La résolution, le talon et le sens de lecture d'un codeur réel sont ceux de sa documentation."],
 terrain=["Valeur qui saute brutalement de plusieurs mètres : bit défaillant ou câblage à contrôler, plutôt qu'une vraie variation."],
 erreurs=["Lire un code de Gray comme du binaire naturel : 0100 vaut 7 en Gray, pas 4.", "Commencer le décodage par le poids faible."],
 formules=[{"f": "b(i) = b(i−1) ⊕ g(i)", "v": [V("b(i)", "bit binaire de rang i (depuis le poids fort)", "—"), V("g(i)", "bit de Gray de rang i", "—"), V("⊕", "OU exclusif", "—")], "ex": "Gray 0100 → binaire 0111 = 7"}],
 questions=[
  {"q": "Quelle propriété définit le code de Gray ?", "r": "Un seul bit change entre deux valeurs consécutives."},
  {"q": "Pourquoi l'utilise-t-on sur les codeurs de position ?", "r": "Pour qu'une lecture pendant une transition ne se trompe que d'une unité au plus."},
  {"q": "Que vaut le code de Gray 0100 ?", "r": "7 (binaire 0111)."}],
 outils=["codegray"], liees=["automate-es", "capteurs-pression-niveau"], sources=["Code de Gray"], prerequis=["automate-es"])

fiche(id="protections-synoptique", domaine="Protections électriques", titre="Synoptique type des protections d'un groupe", niveau="I",
 resume="Autour d'un groupe et de son transformateur, chaque protection surveille une grandeur précise : courants, tensions, fréquence, isolement, échauffement. Un code normalisé identifie sa fonction, quel que soit le constructeur.",
 role="Il montre quelle protection surveille quelle partie de l'installation, du rotor jusqu'au réseau.",
 essentiel=[
  "Alternateur : différentielle (87G), masse stator (64), masse rotor (64R ou 64F), perte d'excitation (40), perte de synchronisme (78), déséquilibre (46), retour de puissance (32), maximum de courant (50/51), maximum de courant continu du rotor (76).",
  "Transformateur : différentielle (87T), Buchholz, protection thermique (49).",
  "Côté réseau : minimum et maximum de tension (27, 59), fréquence (81), surexcitation V/Hz (24).",
  "Les numéros viennent de la norme IEEE C37.2 ; un même relais numérique regroupe souvent plusieurs fonctions.",
  "Chaque protection voit la zone délimitée par ses transformateurs de mesure."],
 comprendre=[
  "Le synoptique se lit comme un unifilaire auquel on ajoute, pour chaque transformateur de courant ou de tension, les fonctions qu'il alimente. On repère ainsi quelle protection peut voir un défaut à un endroit donné.",
  "Certaines protections sont rapides et sélectives, comme les différentielles, qui ne voient que leur zone. D'autres, comme le maximum de courant, voient plus large et servent aussi de secours.",
  "Les réglages, les temporisations et les actions déclenchées par chaque protection sont propres à chaque installation : ils ne figurent pas dans cette fiche."],
 ordres=[],
 vigilance=["Ce synoptique est générique : seuls les schémas et consignes en vigueur du site décrivent les protections réelles et la conduite à tenir."],
 terrain=["Une alarme ou un déclenchement indique une fonction : le code aide à savoir quelle grandeur a été vue anormale."],
 erreurs=["Croire qu'une différentielle voit les défauts extérieurs à sa zone.", "Confondre masse stator (isolement des enroulements du stator) et masse rotor (isolement du circuit d'excitation)."],
 formules=[],
 questions=[
  {"q": "Que désigne le code 46 ?", "r": "La protection de déséquilibre (courants statoriques déséquilibrés)."},
  {"q": "Quelle fonction porte le code 78 ?", "r": "La perte de synchronisme."},
  {"q": "Qu'est-ce qui délimite la zone d'une protection différentielle ?", "r": "La position de ses transformateurs de courant."}],
 outils=[], liees=["protection-differentielle", "perte-excitation", "retour-puissance", "symboles-electriques", "schema-unifilaire"], sources=["IEEE C37.2"], schema="protections",
 prerequis=["schema-unifilaire", "symboles-electriques"])

fiche(id="turbine-kaplan", domaine="Hydraulique", titre="La turbine Kaplan", niveau="F",
 resume="La turbine Kaplan est une hélice à pales orientables, faite pour les basses chutes et les gros débits. Le réglage combiné des directrices et des pales lui garde un bon rendement sur une large plage de débit.",
 role="Elle convertit l'énergie d'une basse chute à fort débit, typiquement au fil de l'eau, en rotation de l'arbre.",
 essentiel=[
  "Turbine à réaction : la pression de l'eau baisse à la fois dans le distributeur et dans la roue.",
  "Écoulement axial : l'eau traverse la roue parallèlement à l'arbre.",
  "Roue en hélice : un moyeu et quelques grandes pales qui pivotent sur lui pendant la marche.",
  "Double réglage : on agit sur les directrices et sur l'angle des pales, liés par une loi de conjugaison.",
  "Domaine : basses chutes et grands débits."],
 comprendre=[
  "Une hélice à pales fixes n'a un bon rendement qu'à un seul débit : ailleurs, l'eau arrive mal orientée sur les pales. En orientant les pales selon le débit, la Kaplan garde un écoulement propre sur une large plage. C'est son avantage sur une Francis aux charges partielles.",
  "La loi de conjugaison associe à chaque ouverture des directrices (et à chaque chute) l'angle de pales qui donne le meilleur rendement. Une conjugaison déréglée se traduit par une baisse de rendement, des vibrations ou de la cavitation.",
  "Le mécanisme qui fait pivoter les pales est logé dans le moyeu et commandé par une tige qui passe dans l'arbre creux. Le moyeu est traditionnellement rempli d'huile ; certains constructeurs proposent désormais des moyeux sans huile, remplis d'eau.",
  "La turbine bulbe est une variante à axe horizontal où l'alternateur est enfermé dans une enveloppe profilée placée dans l'écoulement : elle sert pour les très basses chutes."],
 ordres=["Chutes : de quelques mètres à quelques dizaines de mètres (les sources donnent de 2 à 80 m selon la taille).", "Rendement au meilleur point : de l'ordre de 90 à 95 %.", "100 m³/s sous 10 m de chute : 9,8 MW de puissance hydraulique, avant rendement."],
 vigilance=["La loi de conjugaison et les plages de fonctionnement sont propres à chaque groupe : les consignes du site prévalent."],
 terrain=["Rendement qui baisse ou vibrations nouvelles à charge donnée : piste d'une conjugaison pales-directrices à contrôler.", "Trace d'huile en aval d'un groupe à moyeu huilé : possible fuite aux joints de pales, à signaler."],
 erreurs=["Croire que les directrices suffisent à régler une Kaplan : sans orientation des pales, le rendement chute hors du point nominal.", "Confondre Kaplan (pales orientables) et turbine hélice (pales fixes)."],
 formules=[{"f": "P = ρ × g × Q × H", "v": [V("P", "puissance hydraulique", "W"), V("ρ", "masse volumique de l'eau", "kg/m³"), V("g", "pesanteur", "m/s²"), V("Q", "débit", "m³/s"), V("H", "chute", "m")], "ex": "Q = 100 m³/s, H = 10 m → P ≈ 9,8 MW"}],
 questions=[
  {"q": "Qu'est-ce que le double réglage d'une Kaplan ?", "r": "Le réglage simultané des directrices et de l'angle des pales de la roue."},
  {"q": "Pourquoi la Kaplan garde-t-elle un bon rendement à charge partielle ?", "r": "Parce que ses pales s'orientent selon le débit, ce qui garde un écoulement bien orienté sur la roue."},
  {"q": "Pour quel type de site la Kaplan est-elle faite ?", "r": "Les basses chutes à gros débit."}],
 outils=["hydraulique"], liees=["turbine-francis", "turbine-pelton", "cavitation", "centrale-huile-regulation"], sources=[], prerequis=["turbine-francis"])

fiche(id="turbine-pelton", domaine="Hydraulique", titre="La turbine Pelton", niveau="F",
 resume="La turbine Pelton est une turbine à action pour les hautes chutes : l'injecteur transforme toute la pression en un jet très rapide, qui frappe des augets doubles tout autour d'une roue tournant à l'air libre.",
 role="Elle convertit l'énergie d'une haute chute à débit modéré en rotation de l'arbre.",
 essentiel=[
  "Turbine à action : toute l'énergie de pression devient vitesse dans l'injecteur ; il n'y a pas de différence de pression de part et d'autre de la roue.",
  "Le pointeau, ogive mobile dans la tuyère, règle le débit du jet.",
  "Chaque auget est une double cuillère dont l'arête centrale fend le jet en deux.",
  "Le déflecteur dévie le jet hors de la roue en cas de déclenchement, sans fermer brutalement la conduite.",
  "Une turbine peut avoir de 1 à 6 injecteurs."],
 comprendre=[
  "Dans la tuyère, l'eau passe de la pression à la vitesse : le jet sort à la pression de l'air avec une vitesse proche de √(2gH). La roue tourne à l'air libre, au-dessus d'une fosse.",
  "L'arête de l'auget coupe le jet en deux nappes qui font presque demi-tour : c'est ce changement de direction qui pousse la roue. Le rendement est meilleur quand les augets vont environ deux fois moins vite que le jet : l'eau ressort alors presque sans vitesse.",
  "Fermer vite le pointeau provoquerait un coup de bélier dans la longue conduite d'une haute chute. Lors d'un déclenchement, le déflecteur coupe donc d'abord la puissance en déviant le jet, puis le pointeau se ferme lentement.",
  "Plusieurs injecteurs répartis autour de la roue augmentent le débit admissible et équilibrent les efforts sur l'arbre ; on fait varier la puissance en jouant aussi sur le nombre d'injecteurs en service."],
 ordres=["Chutes : de quelques centaines de mètres à près de 2 000 m pour les grandes machines.", "Rendement au meilleur point : supérieur à 90 %.", "Sous 400 m de chute, vitesse du jet de l'ordre de 89 m/s ; vitesse optimale des augets d'environ 44 m/s."],
 vigilance=["Les vitesses de fermeture du pointeau et la logique du déflecteur sont fixées pour chaque aménagement : les consignes du site prévalent."],
 terrain=["Jet qui s'élargit ou s'effiloche : piste d'un pointeau ou d'une tuyère usés.", "Fosse dont le niveau monte : la roue risque de barboter, ce qui freine et use les augets."],
 erreurs=["Croire que la roue Pelton est noyée comme une Francis : elle tourne à l'air libre.", "Confondre le déflecteur (dévie le jet en quelques instants) et le pointeau (règle le débit, se ferme lentement)."],
 formules=[{"f": "c ≈ √(2 × g × H)", "v": [V("c", "vitesse du jet", "m/s"), V("g", "pesanteur", "m/s²"), V("H", "chute nette", "m")], "ex": "H = 400 m → c ≈ 89 m/s"},
           {"f": "u ≈ c / 2", "v": [V("u", "vitesse optimale des augets", "m/s"), V("c", "vitesse du jet", "m/s")], "ex": "c = 89 m/s → u ≈ 44 m/s"}],
 questions=[
  {"q": "Pourquoi dit-on que la Pelton est une turbine à action ?", "r": "Parce que toute la pression devient vitesse dans l'injecteur : la roue ne reçoit qu'un jet à la pression de l'air."},
  {"q": "À quoi sert le déflecteur ?", "r": "À dévier le jet hors de la roue en cas de déclenchement, pour couper la puissance sans fermer brutalement la conduite (coup de bélier)."},
  {"q": "Quelle est la vitesse optimale des augets par rapport au jet ?", "r": "Environ la moitié de la vitesse du jet."}],
 outils=["hydraulique"], liees=["turbine-francis", "turbine-kaplan", "coup-de-belier"], sources=[], prerequis=["coup-de-belier"])
