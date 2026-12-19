# Contenu de l'encyclopédie HydroPocket — partie 1 (électrotechnique, hydraulique, mécanique, auxiliaires).
F = []
def fiche(**k): F.append(k)

fiche(id="alternateur-synchrone", domaine="Électrotechnique", titre="L'alternateur synchrone",
 resume="L'alternateur transforme la rotation de la turbine en énergie électrique. Son rotor, alimenté en courant continu, crée un champ magnétique qui tourne avec l'arbre et induit une tension dans les bobinages fixes du stator.",
 essentiel=[
  "Le rotor (inducteur) porte les pôles, alimentés en courant continu par l'excitation.",
  "Le stator (induit) porte les bobinages triphasés où naît la tension.",
  "La fréquence dépend de la vitesse et du nombre de paires de pôles : f = p × n / 60.",
  "La tension produite dépend surtout du courant d'excitation et de la vitesse.",
  "Couplé au réseau, l'alternateur tourne exactement au synchronisme : sa vitesse est imposée par la fréquence du réseau."],
 comprendre=[
  "Un aimant qui tourne devant une bobine y fait apparaître une tension : c'est l'induction. Dans l'alternateur, l'« aimant » est le rotor, transformé en électroaimant par le courant d'excitation. Les trois bobinages du stator, décalés de 120°, produisent trois tensions décalées : le triphasé.",
  "Une machine hydraulique tourne lentement comparée à une turbine à vapeur : pour obtenir 50 Hz, il faut donc beaucoup de pôles. Un groupe à 300 tr/min a 10 paires de pôles (10 × 300 / 60 = 50 Hz). C'est pour cela que les rotors hydrauliques sont de grand diamètre.",
  "Une fois couplé, l'alternateur ne choisit plus sa vitesse ni sa fréquence : le réseau les impose. Ouvrir la turbine n'accélère plus le groupe, cela augmente la puissance active fournie. Agir sur l'excitation modifie peu la tension du réseau : elle fait surtout varier la puissance réactive échangée."],
 ordres=[
  "Vitesse de synchronisme à 50 Hz : 3000 / p tr/min (p = paires de pôles) — 500 tr/min pour 6 paires, 150 tr/min pour 20 paires.",
  "Rendement d'un grand alternateur : souvent supérieur à 97 %."],
 vigilance=["Un rotor excité à l'arrêt ou un stator sous tension restent dangereux : les consignes de consignation du site s'appliquent toujours."],
 questions=[
  {"q":"Quelle relation lie fréquence, vitesse et nombre de paires de pôles ?","r":"f = p × n / 60 (f en Hz, n en tr/min, p en paires de pôles)."},
  {"q":"Groupe couplé au réseau : que provoque une augmentation de l'ouverture de la turbine ?","r":"Une augmentation de la puissance active fournie ; la vitesse reste imposée par le réseau."},
  {"q":"Pourquoi les alternateurs hydrauliques ont-ils beaucoup de pôles ?","r":"Parce qu'ils tournent lentement : il faut beaucoup de paires de pôles pour atteindre 50 Hz."}],
 outils=["synchronisme"], liees=["puissances-active-reactive","couplage-synchronisation","reglage-tension-reactif"])

fiche(id="puissances-active-reactive", domaine="Électrotechnique", titre="Puissance active, réactive et apparente",
 resume="La puissance active (P, en MW) est le débit d'énergie réellement converti en travail ou en chaleur ; l'énergie est cette puissance accumulée dans le temps (MWh). La puissance réactive (Q, en Mvar) entretient les champs magnétiques ; la puissance apparente (S, en MVA) combine les deux et dimensionne les matériels.",
 essentiel=[
  "S² = P² + Q², et cos φ = P / S.",
  "En triphasé : S = √3 × U × I (U tension entre phases, I courant de ligne).",
  "Sur un groupe couplé, P se règle avec la turbine (l'eau), Q avec l'excitation.",
  "Un alternateur surexcité fournit du réactif ; sous-excité, il en absorbe.",
  "Le courant, donc l'échauffement, dépend de S : on peut être limité en MVA même à P modérée."],
 comprendre=[
  "Image classique : un cheval qui tire une péniche depuis la berge. Seule la composante de l'effort dans l'axe du canal fait avancer (P) ; la composante perpendiculaire (Q) ne fait pas avancer mais le cheval doit quand même la fournir. La corde, elle, supporte l'effort total (S).",
  "Le réseau a besoin de réactif pour tenir sa tension : les moteurs, transformateurs et lignes en consomment. Les alternateurs sont des sources réglables de réactif : c'est pour cela qu'on leur demande de tenir une consigne de tension ou de réactif.",
  "Pourquoi le cos φ compte : à P égale, un cos φ faible signifie plus de courant, donc plus de pertes et d'échauffement dans le stator, le transformateur et les câbles."],
 ordres=["cos φ nominal fréquent d'un alternateur : de l'ordre de 0,85 à 0,95.", "1 MW pendant 1 h = 1 MWh."],
 vigilance=["Les limites de fonctionnement (diagramme P-Q) sont propres à chaque machine : se référer aux documents du site."],
 questions=[
  {"q":"Sur un groupe couplé, avec quoi règle-t-on la puissance active ? et la réactive ?","r":"P avec la turbine (débit d'eau) ; Q avec le courant d'excitation."},
  {"q":"Formule de la puissance apparente en triphasé ?","r":"S = √3 × U × I."},
  {"q":"À puissance active égale, qu'implique un cos φ plus faible ?","r":"Un courant plus élevé, donc plus de pertes et d'échauffement."}],
 outils=["puissances"], liees=["alternateur-synchrone","reglage-tension-reactif","transformateur-groupe"])

fiche(id="transformateur-groupe", domaine="Électrotechnique", titre="Le transformateur de groupe",
 resume="Le transformateur élève la tension de l'alternateur vers celle du réseau. Monter la tension permet de transporter la même puissance avec beaucoup moins de courant, donc moins de pertes.",
 essentiel=[
  "Rapport de transformation : U1 / U2 ≈ N1 / N2 (nombres de spires).",
  "À puissance égale, le courant est divisé dans le même rapport que la tension est multipliée.",
  "Les pertes se partagent entre le fer (à vide, quasi constantes) et le cuivre (proportionnelles au carré du courant).",
  "L'huile isole et évacue la chaleur ; le refroidissement peut être naturel ou forcé (ventilateurs, pompes).",
  "Le relais Buchholz détecte les gaz et les mouvements d'huile liés à un défaut interne."],
 comprendre=[
  "Les pertes dans une ligne sont proportionnelles à R × I². Doubler la tension divise le courant par deux et les pertes par quatre : c'est tout l'intérêt d'élever la tension avant le transport.",
  "Un défaut interne (arc, échauffement localisé) décompose l'huile et produit des gaz. Ils montent vers le conservateur et s'accumulent dans le Buchholz : petit dégagement = alarme, déplacement brusque d'huile = déclenchement.",
  "La température de l'huile et des enroulements suit la charge avec retard : un transformateur peut supporter une surcharge brève, mais pas durable."],
 ordres=["Rendement d'un grand transformateur : souvent au-delà de 99 %.", "Codes de refroidissement courants : ONAN (naturel), ONAF (air forcé), OFAF ou ODAF (huile pompée, pour les fortes puissances)."],
 vigilance=["Une alarme Buchholz n'est jamais anodine : suivre la consigne du site avant toute remise sous tension."],
 questions=[
  {"q":"Pourquoi élève-t-on la tension avant le transport ?","r":"Pour réduire le courant et donc les pertes (proportionnelles à I²)."},
  {"q":"Que détecte le relais Buchholz ?","r":"Les gaz et mouvements d'huile provoqués par un défaut interne au transformateur."},
  {"q":"Quelles pertes varient avec la charge ?","r":"Les pertes cuivre, proportionnelles au carré du courant."}],
 outils=["puissances"], liees=["puissances-active-reactive","protection-differentielle"])

fiche(id="turbine-francis", domaine="Hydraulique", titre="La turbine Francis",
 resume="La turbine Francis est la plus répandue pour les moyennes chutes. L'eau sous pression traverse une bâche spirale, est orientée par les directrices, cède son énergie à la roue, puis ressort par l'aspirateur.",
 essentiel=[
  "Bâche spirale : répartit l'eau tout autour de la roue.",
  "Directrices (vannage) : règlent le débit et orientent l'eau vers les aubes.",
  "Roue : l'eau change de direction et de vitesse et transmet un couple à l'arbre.",
  "Aspirateur : ralentit l'eau en sortie et récupère une partie de son énergie.",
  "Puissance hydraulique : P = ρ × g × Q × H ; la puissance utile tient compte du rendement."],
 comprendre=[
  "L'eau arrive avec une énergie de pression liée à la chute. Les directrices la mettent en rotation, puis la roue la « redresse » : en changeant la vitesse de l'eau, les aubes subissent une force, d'où le couple.",
  "L'aspirateur est un conduit qui s'élargit : l'eau y ralentit et la pression sous la roue baisse. On récupère ainsi une partie de l'énergie de sortie qui serait sinon perdue. La hauteur de la roue par rapport au niveau aval (calage) est fixée par la marge à la cavitation : les grandes Francis sont souvent calées sous le niveau aval.",
  "Le rendement est maximal près du point de fonctionnement nominal. À charge partielle, l'écoulement sous la roue devient tourbillonnaire (torche), source de vibrations et de pulsations de pression."],
 ordres=["Chutes typiques : de quelques dizaines à plusieurs centaines de mètres.", "Rendement au meilleur point : souvent supérieur à 90 %.", "1 m³/s sous 100 m de chute : 0,98 MW de puissance hydraulique, avant rendement."],
 vigilance=["Les plages de fonctionnement à éviter (vibrations, cavitation) sont définies pour chaque groupe : les consignes du site prévalent."],
 questions=[
  {"q":"Quel organe règle le débit d'une turbine Francis ?","r":"Le vannage, c'est-à-dire les directrices."},
  {"q":"À quoi sert l'aspirateur ?","r":"À ralentir l'eau en sortie de roue pour récupérer une partie de son énergie."},
  {"q":"Formule de la puissance hydraulique ?","r":"P = ρ × g × Q × H (ρ ≈ 1000 kg/m³, g ≈ 9,81 m/s²)."}],
 outils=["hydraulique"], liees=["cavitation","coup-de-belier","vibrations-groupe"])

fiche(id="cavitation", domaine="Hydraulique", titre="La cavitation",
 resume="Quand la pression de l'eau descend sous sa pression de vapeur, des bulles se forment, puis implosent violemment dès que la pression remonte. Ces implosions arrachent le métal des aubes et provoquent bruit et vibrations.",
 essentiel=[
  "Elle apparaît là où la vitesse est élevée et la pression basse : sortie de roue, faces des aubes.",
  "Signes : bruit de « gravier », vibrations, baisse de rendement, érosion en « nid d'abeille ».",
  "Facteurs aggravants : niveau aval bas, fonctionnement hors du point nominal, forte charge.",
  "Le calage de la roue par rapport au niveau aval est choisi pour l'éviter.",
  "L'injection d'air sous la roue vise surtout la torche de charge partielle ; son effet sur la cavitation reste secondaire."],
 comprendre=[
  "L'eau bout à 100 °C sous pression atmosphérique, mais à température ambiante si la pression est très basse. Dans une turbine, une accélération locale fait chuter la pression : l'eau se vaporise sans apport de chaleur, par simple baisse de pression, et forme des bulles de vapeur.",
  "Le problème n'est pas la formation des bulles mais leur implosion. En quelques microsecondes, l'eau se referme sur la bulle et produit des micro-jets et des ondes de pression qui, répétés des millions de fois, arrachent la surface du métal.",
  "C'est pourquoi le niveau aval compte : plus il est bas, plus la pression sous la roue baisse, et plus la marge avant cavitation se réduit."],
 ordres=["Pression de vapeur de l'eau à 20 °C : environ 2,3 kPa absolus, soit environ 0,23 m (23 cm) de colonne d'eau."],
 vigilance=["Un bruit inhabituel ou une hausse de vibrations doit être signalé selon les consignes du site."],
 questions=[
  {"q":"Qu'est-ce qui détruit le métal : la formation des bulles ou leur implosion ?","r":"Leur implosion, qui crée des micro-jets et des ondes de pression."},
  {"q":"Pourquoi un niveau aval bas favorise-t-il la cavitation ?","r":"Il abaisse la pression sous la roue et réduit la marge avant vaporisation."},
  {"q":"Citer deux signes de cavitation.","r":"Bruit de gravier, vibrations, érosion en nid d'abeille, baisse de rendement."}],
 outils=["pressions"], liees=["turbine-francis","vibrations-groupe"])

fiche(id="coup-de-belier", domaine="Hydraulique", titre="Le coup de bélier",
 resume="Quand on arrête brusquement l'eau dans une conduite, son énergie de mouvement se transforme en surpression. Une onde de pression parcourt alors la conduite dans les deux sens et peut l'endommager.",
 essentiel=[
  "Cause : variation rapide du débit (fermeture ou ouverture brusque, déclenchement).",
  "Surpression maximale (fermeture instantanée) : ΔP = ρ × a × Δv (formule de Joukowsky).",
  "La célérité a de l'onde est de l'ordre de 1000 m/s dans une conduite métallique.",
  "Une fermeture plus lente que l'aller-retour de l'onde (2L/a) réduit fortement la surpression.",
  "Protections : lois de fermeture du vannage, cheminée d'équilibre, soupapes."],
 comprendre=[
  "Une colonne d'eau de plusieurs centaines de mètres en mouvement représente une énorme quantité de mouvement. Si on la stoppe d'un coup, elle se « tasse » contre l'obstacle : la pression monte, l'onde remonte vers l'amont, se réfléchit, et revient.",
  "Tout est question de temps : si la fermeture dure moins qu'un aller-retour de l'onde, on subit la surpression maximale. Si elle est plus lente, l'onde réfléchie revient atténuer la montée de pression. C'est pourquoi les vannages se ferment selon une loi réglée.",
  "Au déclenchement d'un groupe, la turbine ne transmet plus son couple au réseau : le vannage doit fermer assez vite pour limiter la survitesse, mais assez lentement pour limiter le coup de bélier. La loi de fermeture est un compromis."],
 ordres=["Un arrêt instantané de 1 m/s dans une conduite métallique : environ 10 bar de surpression (ρ × a × Δv ≈ 1000 × 1000 × 1 Pa).", "Aller-retour de l'onde dans 1 km de conduite : environ 2 s."],
 vigilance=["Les temps de manœuvre du vannage et des robinets sont réglés pour l'ouvrage : ne jamais les contourner."],
 questions=[
  {"q":"Formule de la surpression maximale (Joukowsky) ?","r":"ΔP = ρ × a × Δv (masse volumique × célérité × variation de vitesse)."},
  {"q":"Pourquoi ferme-t-on le vannage selon une loi lente au déclenchement ?","r":"Pour limiter la surpression du coup de bélier, tout en maîtrisant la survitesse."},
  {"q":"Ordre de grandeur de la célérité de l'onde dans une conduite métallique ?","r":"Environ 1000 m/s."}],
 outils=["belier","pressions"], liees=["turbine-francis","sequences-demarrage-arret"])

fiche(id="paliers-hydrodynamiques", domaine="Mécanique", titre="Les paliers à film d'huile",
 resume="Les paliers guident l'arbre du groupe. En rotation, l'arbre entraîne l'huile et crée un film sous pression qui le sépare du métal : on dit que le palier est hydrodynamique.",
 essentiel=[
  "Le film d'huile ne se forme qu'avec une vitesse suffisante : démarrages et arrêts sont les phases délicates.",
  "Le métal antifriction (régule, à base d'étain) protège l'arbre en cas de contact.",
  "La température des patins et de l'huile est le premier indicateur de santé.",
  "L'huile est refroidie par un circuit d'eau de réfrigération.",
  "Une température qui monte sans raison apparente est un signal à prendre au sérieux."],
 comprendre=[
  "Comme un pneu qui fait de l'aquaplaning, l'arbre en rotation entraîne l'huile dans un coin qui se rétrécit : la pression y monte assez pour soulever l'arbre. À l'arrêt, plus de vitesse donc plus de portance : le métal se pose sur le métal.",
  "C'est pour cela qu'on limite le temps passé à basse vitesse (freinage en fin d'arrêt) et que certains paliers de butée reçoivent une injection d'huile haute pression au démarrage.",
  "L'échauffement d'un palier vient du cisaillement de l'huile. Il augmente si l'huile manque, se dégrade, si la réfrigération faiblit, ou si l'alignement ou la charge changent."],
 ordres=["Épaisseur du film d'huile : quelques dizaines de micromètres.", "Seuils d'alarme de température : propres à chaque machine (voir les réglages du site)."],
 vigilance=["Une dérive de température doit être comparée à l'historique : tendance et vitesse de montée comptent autant que la valeur."],
 questions=[
  {"q":"Pourquoi les phases de démarrage et d'arrêt sont-elles délicates pour un palier ?","r":"À basse vitesse, le film d'huile ne se forme pas : risque de contact métal sur métal."},
  {"q":"Quel est le premier indicateur de santé d'un palier ?","r":"Sa température (patins, huile), comparée à l'historique."},
  {"q":"D'où vient l'échauffement d'un palier ?","r":"Du cisaillement du film d'huile."}],
 outils=["pt100"], liees=["pivot-butee","refroidissement","freinage-groupe"])

fiche(id="pivot-butee", domaine="Mécanique", titre="Le pivot (palier de butée)",
 resume="Sur un groupe vertical, le pivot porte tout le poids des parties tournantes et la poussée axiale de l'eau sur la roue. Il repose sur des patins qui flottent sur un film d'huile.",
 essentiel=[
  "Charge portée : rotor de l'alternateur + arbre + roue + poussée hydraulique.",
  "Les patins basculent légèrement pour créer le coin d'huile porteur.",
  "Au démarrage et à l'arrêt, une injection d'huile sous pression soulève l'arbre (si le groupe en est équipé).",
  "La température des patins de pivot est surveillée en continu.",
  "La poussée hydraulique varie avec la charge et les conditions d'écoulement."],
 comprendre=[
  "Le pivot fonctionne comme les paliers radiaux, mais à plat : chaque patin, monté sur un point d'appui décalé, s'incline et forme un coin où l'huile entraînée par la rotation crée la portance.",
  "Avec plusieurs centaines de tonnes posées dessus, le démarrage à vide de film est la phase la plus agressive. L'injection haute pression crée le film avant que la vitesse le fasse, et le maintient en fin d'arrêt.",
  "La poussée de l'eau sur la roue s'ajoute au poids. Elle dépend des fuites par les labyrinthes et des équilibrages de pression : une évolution peut traduire une usure."],
 ordres=["Charge sur un pivot de grand groupe : de quelques centaines à plus de mille tonnes."],
 vigilance=["Un défaut d'injection d'huile au démarrage doit bloquer la séquence : ces verrouillages ne se contournent pas."],
 questions=[
  {"q":"Que porte le pivot d'un groupe vertical ?","r":"Le poids des parties tournantes et la poussée hydraulique sur la roue."},
  {"q":"À quoi sert l'injection d'huile haute pression ?","r":"À soulever l'arbre et créer le film d'huile au démarrage et en fin d'arrêt."}],
 outils=["pt100"], liees=["paliers-hydrodynamiques","sequences-demarrage-arret"])

fiche(id="vibrations-groupe", domaine="Mécanique", titre="Les vibrations d'un groupe",
 resume="Les vibrations sont le langage de la machine. Leur niveau et surtout leur fréquence renseignent sur l'origine : mécanique, hydraulique ou électrique.",
 essentiel=[
  "Balourd : vibration à la fréquence de rotation (1 × n).",
  "Désalignement, frottement : harmoniques de la rotation (2 ×, 3 ×…).",
  "Hydraulique : torche à charge partielle, passage des aubes devant les directrices.",
  "Électrique : déséquilibre magnétique, souvent lié à l'excitation ou à l'entrefer.",
  "On mesure en déplacement relatif d'arbre (µm) ou en vitesse vibratoire du palier (mm/s)."],
 comprendre=[
  "Pour trouver la cause, on regarde quand la vibration varie. Si elle suit la vitesse même à vide non excité : origine mécanique. Si elle apparaît à l'excitation : origine électrique. Si elle change avec la charge et l'ouverture : origine hydraulique.",
  "La torche de charge partielle est un tourbillon sous la roue qui tourne à une fraction de la vitesse du groupe : elle crée des pulsations basse fréquence, parfois audibles, qui disparaissent quand on s'éloigne de cette plage.",
  "Une vibration stable et connue est souvent tolérable ; une vibration qui évolue sans changement de conditions est un signal d'alerte."],
 ordres=["Fréquence de rotation d'un groupe à 300 tr/min : 5 Hz.", "Seuils d'alarme : propres à chaque groupe."],
 vigilance=["Toute évolution brutale de vibration se signale immédiatement selon les consignes."],
 questions=[
  {"q":"À quelle fréquence se manifeste un balourd ?","r":"À la fréquence de rotation (1 × n)."},
  {"q":"Comment distinguer une vibration d'origine électrique ?","r":"Elle apparaît ou varie avec l'excitation, indépendamment de la vitesse."},
  {"q":"Qu'est-ce que la torche de charge partielle ?","r":"Un tourbillon sous la roue, source de pulsations basse fréquence à charge partielle."}],
 outils=["synchronisme"], liees=["turbine-francis","cavitation","paliers-hydrodynamiques"])

fiche(id="centrale-huile-regulation", domaine="Auxiliaires", titre="La centrale d'huile de régulation",
 resume="La centrale d'huile fournit la pression qui actionne le vannage et les organes de commande. Un accumulateur oléopneumatique garde en réserve l'énergie nécessaire pour fermer, même si les pompes s'arrêtent.",
 essentiel=[
  "Pompes : remplissent l'accumulateur et maintiennent la pression entre deux seuils.",
  "Accumulateur : réserve d'huile sous pression, poussée par un gaz (azote) ou de l'air.",
  "Servomoteurs : vérins qui manœuvrent le cercle de vannage.",
  "Distributeurs : orientent l'huile selon les ordres de la régulation.",
  "Les seuils de pression basse déclenchent alarmes puis arrêt d'urgence."],
 comprendre=[
  "L'accumulateur fonctionne comme un ressort : le gaz comprimé pousse l'huile. Il permet de fournir un gros débit d'un coup (manœuvre rapide) sans pompe surdimensionnée, et surtout de fermer le vannage même en cas de perte d'alimentation.",
  "C'est pourquoi le niveau et la pression de l'accumulateur sont surveillés : une réserve insuffisante ne garantirait plus la fermeture en sécurité. Avant ce point, l'automatisme arrête le groupe.",
  "La propreté de l'huile est vitale : les distributeurs ont des jeux très faibles et une particule peut bloquer un tiroir."],
 ordres=["Pressions de service courantes : quelques dizaines de bar (40 à 160 bar selon les installations)."],
 vigilance=["Un circuit hydraulique sous pression reste dangereux après l'arrêt des pompes : l'accumulateur doit être isolé et déchargé selon la consigne."],
 questions=[
  {"q":"Pourquoi utilise-t-on un accumulateur sur une centrale d'huile ?","r":"Pour disposer d'une réserve d'énergie permettant de fermer le vannage même sans les pompes, et de fournir un gros débit ponctuel."},
  {"q":"Pourquoi la propreté de l'huile est-elle essentielle ?","r":"Les distributeurs ont des jeux très faibles : une particule peut bloquer un tiroir."}],
 outils=["pressions"], liees=["schema-hydraulique","sequences-demarrage-arret","logique-securites"])

fiche(id="refroidissement", domaine="Auxiliaires", titre="Les circuits d'eau de réfrigération",
 resume="Les pertes de l'alternateur, des paliers et du transformateur se transforment en chaleur. Des circuits d'eau, souvent prise dans la conduite ou en aval, évacuent cette chaleur par des échangeurs.",
 essentiel=[
  "Consommateurs : réfrigérants d'air de l'alternateur, réfrigérants d'huile des paliers, parfois le transformateur.",
  "Filtres : retiennent débris et sédiments ; leur colmatage réduit le débit.",
  "Débitmètres ou contrôleurs de circulation surveillent le débit.",
  "Un défaut de débit se traduit d'abord par une hausse des températures.",
  "La qualité de l'eau (sédiments, eau chargée en crue) influe sur l'encrassement."],
 comprendre=[
  "Un alternateur perd typiquement 1,5 à 2 % de sa puissance en chaleur : pour un groupe de 50 MW, c'est près d'un mégawatt à évacuer en continu, d'où des débits d'eau importants.",
  "Le circuit est souvent la première victime d'une crue : l'eau chargée colmate les filtres. Le débit baisse, les températures montent progressivement, et l'alarme de débit ou de température prévient avant l'arrêt.",
  "Lire ensemble débit et températures permet de distinguer un problème d'eau (débit en baisse) d'un problème de machine (débit normal, température en hausse)."],
 ordres=["Échauffement de l'eau à la traversée d'un réfrigérant : souvent de quelques degrés."],
 vigilance=["Un changement de filtre ou une permutation se fait selon la consigne, en surveillant les températures."],
 questions=[
  {"q":"Pourquoi le circuit de réfrigération est-il sensible aux crues ?","r":"L'eau chargée colmate les filtres et fait baisser le débit."},
  {"q":"Débit normal mais température de palier en hausse : vers quelle origine s'oriente-t-on ?","r":"Plutôt la machine (palier, huile) que le circuit d'eau."}],
 outils=["pt100"], liees=["paliers-hydrodynamiques","transformateur-groupe"])

fiche(id="freinage-groupe", domaine="Auxiliaires", titre="Le freinage du groupe",
 resume="À l'arrêt, un groupe hydraulique ralentit très lentement à cause de sa grande inertie. Les freins, souvent pneumatiques, l'arrêtent en fin de course pour limiter le temps passé à basse vitesse, mauvais pour les paliers.",
 essentiel=[
  "Les freins s'appliquent sous une vitesse seuil propre à chaque groupe (ordre de grandeur courant : 15 à 30 % de la vitesse nominale).",
  "Ils agissent sur une piste de freinage du rotor.",
  "Freiner trop tôt chaufferait et userait excessivement les garnitures.",
  "À basse vitesse, le film d'huile des paliers devient insuffisant.",
  "Certains groupes utilisent aussi un freinage électrique."],
 comprendre=[
  "Le rotor de l'alternateur est un énorme volant d'inertie : sans frein, la descente des derniers tours peut durer de longues minutes. Or c'est précisément à basse vitesse que les paliers sont le moins bien lubrifiés.",
  "Freiner à pleine vitesse dissiperait une énergie colossale dans les garnitures : on attend donc que la vitesse soit basse, que le vannage soit fermé et que l'eau ne pousse plus la roue.",
  "Les freins servent aussi à maintenir le rotor immobile, ou de vérins de levage sur certains groupes : un usage encadré par les consignes."],
 ordres=["Air comprimé des freins : souvent quelques bar (de l'ordre de 6 à 8 bar)."],
 vigilance=["L'application des freins sur un groupe à vitesse élevée est interdite par les verrouillages : ne pas les contourner."],
 questions=[
  {"q":"Pourquoi ne freine-t-on qu'à basse vitesse ?","r":"Pour éviter de dissiper une énergie énorme dans les garnitures (échauffement, usure)."},
  {"q":"Pourquoi freiner plutôt que laisser le groupe s'arrêter seul ?","r":"Pour limiter le temps passé à basse vitesse, où le film d'huile des paliers est insuffisant."}],
 outils=["synchronisme"], liees=["paliers-hydrodynamiques","sequences-demarrage-arret"])
