# Contenu de l'encyclopédie HydroPocket — partie 2 (protections, régulation, instrumentation).
from encyclo_1 import fiche

fiche(id="protection-differentielle", domaine="Protections électriques", titre="La protection différentielle (87)",
 resume="La protection différentielle compare le courant qui entre dans une zone (alternateur, transformateur) à celui qui en sort. S'ils diffèrent, c'est qu'il y a une fuite de courant dans la zone : un défaut interne.",
 essentiel=[
  "Principe : en fonctionnement normal, courant entrant = courant sortant.",
  "Elle ne voit que les défauts situés entre ses deux jeux de transformateurs de courant.",
  "Très rapide et sélective : elle ne réagit pas aux défauts extérieurs.",
  "Sur un transformateur, elle compense le rapport de transformation et le couplage.",
  "Son fonctionnement entraîne en général un arrêt immédiat du groupe."],
 comprendre=[
  "Image : des compteurs à l'entrée et à la sortie d'une salle. Si 100 personnes entrent et 100 sortent, tout va bien. Si 100 entrent et 90 sortent, 10 sont restées à l'intérieur : quelque chose s'y passe. Le courant qui « manque » part dans le défaut.",
  "Un court-circuit à l'extérieur de la zone fait circuler un fort courant, mais il traverse la zone de bout en bout : entrée = sortie, la protection ne bouge pas. C'est ce qui la rend sélective.",
  "Elle est réglée en pourcentage du courant traversant (pente) pour ne pas déclencher à tort sur les petites erreurs des transformateurs de courant lors d'un fort défaut extérieur."],
 ordres=["Temps de fonctionnement : quelques dizaines de millisecondes."],
 vigilance=["Les réglages et la logique de déclenchement sont propres au site : cette fiche décrit le principe, pas les réglages."],
 questions=[
  {"q":"Que compare une protection différentielle ?","r":"Le courant entrant et le courant sortant d'une zone protégée."},
  {"q":"Pourquoi ne déclenche-t-elle pas sur un court-circuit extérieur ?","r":"Le courant de défaut traverse la zone : il entre et sort en même quantité."}],
 outils=[], liees=["transformateur-groupe","symboles-electriques","perte-excitation"])

fiche(id="perte-excitation", domaine="Protections électriques", titre="La protection perte d'excitation (40)",
 resume="Si l'alternateur perd son excitation alors qu'il est couplé, il continue de tourner mais absorbe du réactif au réseau et peut perdre le synchronisme. La protection détecte cette situation et sépare le groupe.",
 essentiel=[
  "Causes : défaut de l'excitatrice, de son alimentation, coupure du circuit rotor, erreur de régulation.",
  "Conséquence : le groupe absorbe fortement du réactif et le réseau voit sa tension baisser.",
  "Risque : échauffement du rotor et du stator, perte de synchronisme.",
  "Détection : mesure d'impédance vue depuis les bornes de l'alternateur (zone dans le plan R-X).",
  "Elle agit souvent avec une temporisation pour éviter les déclenchements sur oscillation."],
 comprendre=[
  "Sans excitation, l'alternateur ne crée plus lui-même son champ : il « emprunte » le champ au réseau en absorbant du réactif. Il fonctionne alors comme une machine asynchrone, avec des courants induits qui chauffent les parties massives du rotor.",
  "Vu des transformateurs de mesure, la tension baisse et le courant devient fortement réactif absorbé : l'impédance mesurée se déplace dans une zone caractéristique. C'est cette zone que surveille le relais ; sa forme exacte dépend du relais et de ses réglages.",
  "Cette protection est étroitement liée aux limites de sous-excitation de la régulation de tension, qui doivent agir avant elle."],
 ordres=["Temporisations typiques : de l'ordre de la seconde (selon le site)."],
 vigilance=["Fiche de principe : réglages et conduite à tenir sont définis par le site."],
 questions=[
  {"q":"Que fait un alternateur couplé qui perd son excitation ?","r":"Il absorbe du réactif au réseau et risque la perte de synchronisme et l'échauffement."},
  {"q":"Quelle grandeur la protection 40 surveille-t-elle ?","r":"L'impédance vue depuis les bornes de l'alternateur."}],
 outils=["puissances"], liees=["reglage-tension-reactif","alternateur-synchrone","retour-puissance"])

fiche(id="retour-puissance", domaine="Protections électriques", titre="Le retour de puissance (32) : marche en moteur",
 resume="Si la turbine ne fournit plus de couple alors que le groupe reste couplé, l'alternateur tire de la puissance active sur le réseau pour continuer de tourner : il fonctionne en moteur. La protection 32 le détecte et découple.",
 essentiel=[
  "Cause typique : vannage fermé (ou débit insuffisant) avec disjoncteur fermé.",
  "Signe : puissance active négative (le groupe consomme).",
  "Risques côté turbine : fonctionnement sans débit, échauffements, cavitation, vibrations.",
  "La protection mesure le sens de la puissance active, avec un seuil faible et une temporisation.",
  "Elle sert souvent aussi à découpler proprement lors d'un arrêt normal."],
 comprendre=[
  "Un alternateur couplé reste accroché au réseau. Si on lui retire l'eau, il ne s'arrête pas : le réseau l'entraîne et la machine devient un moteur qui fait tourner la turbine dans l'eau, en consommant de l'énergie.",
  "En exploitation, on attend souvent que la puissance devienne légèrement négative avant d'ouvrir le disjoncteur : on est ainsi sûr que la turbine est bien fermée et qu'aucune survitesse ne suivra le découplage.",
  "La temporisation évite de déclencher sur les brèves oscillations de puissance autour de zéro."],
 ordres=["Seuil de détection : quelques pour cent de la puissance nominale (selon le site)."],
 vigilance=["Fiche de principe : la conduite à tenir reste celle des consignes du site."],
 questions=[
  {"q":"Quel est le signe d'une marche en moteur ?","r":"Une puissance active négative : le groupe consomme sur le réseau."},
  {"q":"Pourquoi attend-on souvent une puissance légèrement négative avant de découpler ?","r":"Pour être sûr que la turbine est fermée et éviter une survitesse après découplage."}],
 outils=["puissances"], liees=["perte-excitation","sequences-demarrage-arret","couplage-synchronisation"])

fiche(id="statisme", domaine="Régulation et réseau", titre="Le statisme",
 resume="Le statisme fixe comment un groupe répartit sa participation au réglage de fréquence. Il relie la variation de fréquence à la variation de puissance : plus il est faible, plus le groupe réagit fort.",
 essentiel=[
  "Définition : s = (Δf / fn) / (ΔP / Pn).",
  "Avec s = 4 %, une baisse de fréquence de 4 % ferait varier la puissance de 100 % de Pn.",
  "À statisme égal, les groupes se partagent les variations de charge au prorata de leur puissance nominale (en général : proportionnellement à Pn / s).",
  "C'est le réglage primaire de fréquence, automatique et rapide.",
  "Le réglage secondaire ramène ensuite la fréquence à 50 Hz."],
 comprendre=[
  "Si chaque groupe cherchait à tenir exactement 50 Hz seul, ils se disputeraient la charge. Le statisme donne une règle commune : « je fournis un peu plus quand la fréquence baisse, un peu moins quand elle monte », selon une pente identique pour tous.",
  "Exemple : un groupe de 100 MW à 4 % de statisme. La fréquence baisse de 0,1 Hz, soit 0,2 % de 50 Hz. La puissance augmente de 0,2 / 4 = 5 % de Pn, soit 5 MW.",
  "Le statisme laisse un petit écart de fréquence après une perturbation : c'est le réglage secondaire, plus lent, qui l'annule en déplaçant les consignes de puissance."],
 ordres=["Valeurs de statisme courantes : quelques pour cent (souvent 4 à 6 %)."],
 vigilance=["Les valeurs de réglage et les participations sont définies par le gestionnaire et le site."],
 questions=[
  {"q":"Groupe de 100 MW, statisme 4 %, fréquence en baisse de 0,1 Hz : variation de puissance ?","r":"+5 MW (0,2 % / 4 % = 5 % de Pn)."},
  {"q":"Quel réglage ramène la fréquence à 50 Hz après une perturbation ?","r":"Le réglage secondaire."}],
 outils=["statisme"], liees=["couplage-synchronisation","alternateur-synchrone"])

fiche(id="couplage-synchronisation", domaine="Régulation et réseau", titre="Le couplage au réseau",
 resume="Avant de fermer le disjoncteur, l'alternateur doit être synchronisé avec le réseau : même tension, même fréquence, même phase et même ordre des phases. Un couplage hors de ces conditions provoque un choc violent.",
 essentiel=[
  "Écart de tension faible (quelques pour cent).",
  "Écart de fréquence faible : le groupe légèrement plus rapide que le réseau, souvent.",
  "Écart de phase proche de zéro au moment de la fermeture.",
  "Ordre des phases identique (vérifié à la mise en service).",
  "Le synchroniseur automatique anticipe le temps de fermeture du disjoncteur."],
 comprendre=[
  "Deux tensions alternatives qui ne sont pas parfaitement en phase ont une différence instantanée : au moment de la fermeture, cette différence crée un courant d'égalisation et un couple brutal sur l'arbre, d'autant plus fort que l'écart est grand.",
  "On couple souvent avec le groupe un peu plus rapide que le réseau : à la fermeture, il prend tout de suite une petite charge active au lieu d'être entraîné en moteur.",
  "Le disjoncteur met un certain temps à fermer après l'ordre : le synchroniseur envoie donc l'ordre un peu en avance, pour que les contacts se ferment exactement au passage en phase."],
 ordres=["Temps de fermeture d'un disjoncteur : de l'ordre de quelques dizaines à une centaine de millisecondes."],
 vigilance=["Le couplage manuel, s'il existe, suit strictement les consignes du site."],
 questions=[
  {"q":"Quelles sont les quatre conditions de couplage ?","r":"Même tension, même fréquence, même phase, même ordre des phases."},
  {"q":"Pourquoi le synchroniseur envoie-t-il l'ordre de fermeture en avance ?","r":"Pour compenser le temps de fermeture du disjoncteur et fermer exactement en phase."},
  {"q":"Pourquoi coupler avec le groupe légèrement plus rapide que le réseau ?","r":"Pour qu'il prenne une petite charge active plutôt que d'être entraîné en moteur."}],
 outils=["synchronisme"], liees=["alternateur-synchrone","statisme","retour-puissance"])

fiche(id="reglage-tension-reactif", domaine="Régulation et réseau", titre="Le réglage de tension et de réactif",
 resume="Le régulateur de tension agit sur le courant d'excitation. Groupe isolé, il règle la tension ; couplé au réseau, il fait varier la puissance réactive échangée, dans les limites de la machine.",
 essentiel=[
  "Plus d'excitation : le groupe fournit du réactif (surexcité).",
  "Moins d'excitation : le groupe absorbe du réactif (sous-excité).",
  "Des limiteurs protègent la machine : courant rotor maximal, courant stator, sous-excitation.",
  "Le diagramme P-Q résume les limites de fonctionnement.",
  "Le réseau demande du réactif pour tenir sa tension, surtout en forte charge."],
 comprendre=[
  "Groupe isolé, augmenter l'excitation augmente la tension aux bornes. Couplé, la tension est tenue par le réseau : l'excitation supplémentaire se traduit surtout par un courant réactif fourni.",
  "Le limiteur de sous-excitation est important : une machine trop sous-excitée devient moins stable vis-à-vis du réseau et ses extrémités de stator chauffent. Il agit avant la protection perte d'excitation.",
  "Le limiteur de courant rotor protège le bobinage d'excitation de l'échauffement, en tolérant une surcharge temporaire utile lors des creux de tension du réseau."],
 ordres=["Plages de tension usuelles aux bornes : ± 5 % autour de la tension nominale (selon le site)."],
 vigilance=["Les consignes de tension ou de réactif sont fixées par le site et le gestionnaire de réseau."],
 questions=[
  {"q":"Groupe couplé : que provoque une augmentation de l'excitation ?","r":"Une augmentation du réactif fourni au réseau."},
  {"q":"Pourquoi limite-t-on la sous-excitation ?","r":"Pour garder la stabilité et éviter l'échauffement des extrémités du stator."}],
 outils=["puissances"], liees=["puissances-active-reactive","perte-excitation","alternateur-synchrone"])

fiche(id="boucle-4-20", domaine="Instrumentation", titre="La boucle 4–20 mA",
 resume="Un transmetteur convertit une mesure (pression, niveau, température) en un courant entre 4 et 20 mA. Le courant est le même partout dans la boucle, ce qui le rend insensible à la longueur des câbles.",
 essentiel=[
  "4 mA = début d'échelle ; 20 mA = fin d'échelle.",
  "Grandeur = début + (I − 4) / 16 × étendue.",
  "Le « zéro vivant » à 4 mA permet de détecter une rupture de câble (0 mA).",
  "Selon NAMUR NE 43 : 3,8 à 20,5 mA = plage de mesure étendue ; 3,6 mA ou moins, 21 mA ou plus = signal de défaut.",
  "Mesure du courant : ampèremètre en série, ou tension aux bornes d'une résistance connue."],
 comprendre=[
  "Une tension s'affaiblit dans un long câble ; un courant, non : dans une boucle série, il est identique en tout point. C'est la raison du choix du courant pour transmettre des mesures sur des centaines de mètres.",
  "Pourquoi 4 et pas 0 ? À 0 mA, on ne saurait pas distinguer « mesure au minimum » de « câble coupé ». Avec 4 mA au minimum, un courant nul signifie forcément un défaut.",
  "Exemple : capteur 0–10 bar. À 12 mA, on est à (12 − 4) / 16 = 50 % de l'échelle, soit 5 bar."],
 ordres=["Résistance de mesure de 250 Ω : 4–20 mA donnent 1–5 V."],
 vigilance=["Intervenir sur une boucle peut fausser une mesure utilisée par l'automatisme : suivre les consignes (forçage, information du poste de conduite)."],
 questions=[
  {"q":"Capteur 0–10 bar, courant 12 mA : quelle pression ?","r":"5 bar (50 % de l'échelle)."},
  {"q":"Pourquoi le début d'échelle est-il à 4 mA et non 0 mA ?","r":"Pour détecter une rupture de boucle : 0 mA signale alors forcément un défaut."}],
 outils=["boucle420"], liees=["capteurs-pression-niveau","pt100","automate-es"])

fiche(id="pt100", domaine="Instrumentation", titre="La sonde PT100",
 resume="Une PT100 est une résistance de platine qui vaut 100 Ω à 0 °C et augmente avec la température. On mesure sa résistance pour en déduire la température.",
 essentiel=[
  "100 Ω à 0 °C ; environ 138,5 Ω à 100 °C (norme CEI 60751).",
  "Environ 0,385 Ω par °C autour de la température ambiante.",
  "Montage 2 fils : la résistance des câbles fausse la mesure.",
  "Montage 3 ou 4 fils : la résistance des câbles est compensée.",
  "Une sonde coupée donne une résistance infinie ; un court-circuit, une résistance nulle."],
 comprendre=[
  "Le platine a une résistance qui varie de façon très reproductible avec la température. En mesurant la résistance, on lit donc la température avec une bonne précision.",
  "En 2 fils, l'appareil mesure la sonde plus les deux câbles. Comme 0,385 Ω valent environ 1 °C, quelques ohms de câble faussent la mesure de plusieurs degrés. Le montage 3 fils mesure la résistance d'un câble et la retranche ; le 4 fils sépare complètement courant et mesure.",
  "Pour vérifier une sonde, on la déconnecte et on mesure sa résistance à l'ohmmètre, puis on la convertit en température avec la table ou le calculateur."],
 ordres=["À 20 °C : environ 107,8 Ω. À 50 °C : environ 119,4 Ω."],
 vigilance=["Déconnecter une sonde peut provoquer une alarme ou une action automatique : suivre les consignes."],
 questions=[
  {"q":"Combien vaut une PT100 à 0 °C ?","r":"100 Ω."},
  {"q":"Pourquoi préfère-t-on le montage 3 ou 4 fils ?","r":"Pour compenser la résistance des câbles, qui fausse la mesure en 2 fils."},
  {"q":"Quelle variation de résistance par degré autour de l'ambiante ?","r":"Environ 0,385 Ω/°C."}],
 outils=["pt100"], liees=["boucle-4-20","paliers-hydrodynamiques"])

fiche(id="capteurs-pression-niveau", domaine="Instrumentation", titre="Pression et niveau",
 resume="Beaucoup de niveaux se mesurent par une pression : le poids d'une colonne d'eau. Un mètre d'eau correspond à environ 0,098 bar. Encore faut-il savoir si la pression mesurée est relative ou absolue.",
 essentiel=[
  "Pression hydrostatique : P = ρ × g × h.",
  "1 bar ≈ 10,2 mCE ; 1 mCE ≈ 0,098 bar.",
  "Pression relative : par rapport à l'atmosphère. Pression absolue : par rapport au vide.",
  "Pression absolue = pression relative + pression atmosphérique (≈ 1 bar).",
  "Un capteur de niveau doit être référencé à une cote connue (cote du capteur)."],
 comprendre=[
  "Au fond d'une colonne d'eau de 10 m, la pression relative vaut environ 1 bar. Un capteur immergé ou piqué en bas d'un réservoir lit donc directement la hauteur d'eau au-dessus de lui.",
  "Pour obtenir une cote (niveau NGF), on ajoute la cote d'implantation du capteur à la hauteur mesurée. Une erreur sur la cote de référence décale toutes les lectures.",
  "La pression atmosphérique varie avec la météo et l'altitude : un capteur absolu utilisé pour un niveau doit en être corrigé, un capteur relatif l'est naturellement."],
 ordres=["Pression atmosphérique : environ 1 013 hPa au niveau de la mer, plus faible en altitude."],
 vigilance=["Une conversion de niveau utilisée en exploitation se vérifie sur les documents du site (cote du capteur, étalonnage)."],
 questions=[
  {"q":"À combien de mètres de colonne d'eau correspond 1 bar ?","r":"Environ 10,2 mCE."},
  {"q":"Quelle différence entre pression relative et absolue ?","r":"La relative est mesurée par rapport à l'atmosphère, l'absolue par rapport au vide."}],
 outils=["pressions","boucle420"], liees=["boucle-4-20","piezometres","coup-de-belier"])
