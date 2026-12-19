# Contenu de l'encyclopédie HydroPocket — partie 3 (automatismes, barrages, lecture de schémas).
from encyclo_1 import fiche

fiche(id="sequences-demarrage-arret", domaine="Automatismes", titre="Les séquences de démarrage et d'arrêt",
 resume="Un groupe démarre et s'arrête selon une séquence automatique : une suite d'étapes, chacune conditionnée par la bonne fin de la précédente. Si une condition n'arrive pas à temps, la séquence s'arrête et signale le défaut.",
 essentiel=[
  "Démarrage type : auxiliaires (huile, refroidissement) → ouverture de l'organe de garde → ouverture du vannage → montée en vitesse → excitation → synchronisation → couplage. L'ordre exact varie selon les groupes.",
  "Arrêt normal type : délestage → découplage → désexcitation → fermeture du vannage → freinage → arrêt des auxiliaires.",
  "Chaque étape attend des confirmations (positions, pressions, vitesses).",
  "Un temps maximal est associé à chaque étape : au-delà, la séquence passe en défaut.",
  "Les arrêts d'urgence ont des séquences plus courtes et plus directes."],
 comprendre=[
  "La séquence est une check-list automatique : « je ne passe à l'étape suivante que si la précédente est confirmée ». C'est ce qui permet de démarrer un groupe de façon répétable et sûre.",
  "Quand une séquence se bloque, l'étape en cours et la condition manquante sont la meilleure piste : un fin de course mal réglé, une pression qui n'arrive pas, une vitesse qui ne monte pas.",
  "L'arrêt normal est progressif pour éviter les chocs (survitesse, coup de bélier) ; l'arrêt d'urgence privilégie la mise en sécurité rapide."],
 ordres=["Durée d'un démarrage jusqu'au couplage : de l'ordre de quelques minutes (selon le groupe)."],
 vigilance=["L'ordre réel des étapes et les conditions sont ceux de l'automatisme du site : cette fiche décrit une séquence générique."],
 questions=[
  {"q":"Que se passe-t-il si une condition d'étape n'arrive pas dans le temps imparti ?","r":"La séquence s'arrête et signale le défaut d'étape."},
  {"q":"Pourquoi l'arrêt normal est-il progressif ?","r":"Pour éviter les chocs : survitesse, coup de bélier, contraintes mécaniques."}],
 outils=[], liees=["logique-securites","couplage-synchronisation","freinage-groupe"])

fiche(id="logique-securites", domaine="Automatismes", titre="Sécurité positive et contacts",
 resume="Une chaîne de sécurité est conçue pour qu'une panne la mette en sécurité : un fil coupé ou une alimentation perdue doivent provoquer l'arrêt, jamais l'empêcher. C'est la sécurité positive.",
 essentiel=[
  "Contact NO (normalement ouvert) : fermé seulement quand l'organe est actionné.",
  "Contact NF (normalement fermé) : ouvert quand l'organe est actionné.",
  "Une boucle de sécurité est en général parcourue en permanence par un courant (à manque de tension).",
  "Ouverture de la boucle = déclenchement : un fil coupé déclenche aussi.",
  "Les schémas représentent les contacts au repos (organe non actionné, hors tension)."],
 comprendre=[
  "Si un arrêt d'urgence fonctionnait en envoyant du courant pour déclencher, un fil coupé le rendrait muet sans que personne ne le sache. En le câblant en contacts NF dans une boucle alimentée en permanence, toute coupure, voulue ou accidentelle, provoque l'arrêt.",
  "C'est aussi pourquoi certaines bobines de déclenchement sont surveillées : on vérifie en continu que le circuit qui doit agir est intact.",
  "Lire un schéma demande donc de bien savoir dans quel état il est dessiné : au repos. Un contact dessiné fermé peut très bien être ouvert en fonctionnement normal si son organe est actionné."],
 ordres=[],
 vigilance=["Shunter ou ponter une sécurité est interdit hors des cas prévus par les consignes et dûment autorisés."],
 questions=[
  {"q":"Qu'est-ce que la sécurité positive ?","r":"Une conception où une panne (fil coupé, perte d'alimentation) provoque la mise en sécurité."},
  {"q":"Dans quel état les contacts sont-ils dessinés sur un schéma ?","r":"Au repos : organe non actionné, circuit hors tension."}],
 outils=[], liees=["symboles-electriques","sequences-demarrage-arret","automate-es"])

fiche(id="automate-es", domaine="Automatismes", titre="L'automate et ses entrées-sorties",
 resume="Un automate programmable lit ses entrées, exécute son programme, puis écrit ses sorties, en boucle, des dizaines de fois par seconde. Comprendre ce cycle aide à lire un défaut ou un forçage.",
 essentiel=[
  "Entrées TOR (tout ou rien) : contacts, fins de course.",
  "Entrées analogiques : 4–20 mA, sondes PT100, tensions.",
  "Sorties TOR : relais, bobines ; sorties analogiques : consignes.",
  "Cycle : lecture des entrées → traitement → écriture des sorties.",
  "Un forçage impose une valeur à la place de la réalité : à utiliser avec la plus grande prudence."],
 comprendre=[
  "L'automate ne « voit » le monde qu'au travers de ses entrées. Si un capteur ment, l'automate agit sur une fausse information. Vérifier l'état réel d'une entrée (voyant de la carte, mesure) est souvent la première étape d'un diagnostic.",
  "Un forçage court-circuite cette lecture : l'automate croit ce qu'on lui impose. C'est utile en essai, mais un forçage oublié est une cause classique d'incident, d'où leur traçabilité obligatoire.",
  "Les automates de sécurité sont distincts ou doublés, et leurs défauts conduisent à la mise en sécurité."],
 ordres=["Temps de cycle : de quelques millisecondes à quelques dizaines de millisecondes."],
 vigilance=["Aucun forçage hors du cadre des consignes et des autorisations du site."],
 questions=[
  {"q":"Quelles sont les trois phases du cycle d'un automate ?","r":"Lecture des entrées, traitement du programme, écriture des sorties."},
  {"q":"Pourquoi un forçage est-il dangereux ?","r":"L'automate agit sur une valeur imposée et non sur la réalité ; un forçage oublié peut provoquer un incident."}],
 outils=["boucle420"], liees=["boucle-4-20","logique-securites"])

fiche(id="auscultation-principes", domaine="Barrages et auscultation", titre="Pourquoi ausculter un barrage",
 resume="L'auscultation suit dans le temps le comportement d'un barrage : déplacements, pressions d'eau dans les fondations, débits de fuite. On ne cherche pas une valeur isolée, mais une évolution anormale par rapport au comportement habituel.",
 essentiel=[
  "Grandeurs suivies : déplacements, sous-pressions et pressions interstitielles, débits de drainage et de fuite.",
  "Les mesures dépendent fortement de la cote de la retenue et de la température (saison).",
  "L'analyse compare chaque mesure à ce que le modèle de comportement prévoit pour ces conditions.",
  "La régularité des mesures (mêmes conditions, même méthode) fait la qualité de l'auscultation.",
  "Toute valeur inhabituelle se vérifie (nouvelle mesure) avant d'être interprétée."],
 comprendre=[
  "Un barrage « respire » : il se déplace vers l'aval quand la retenue monte, et se dilate ou se contracte avec les saisons. Une mesure seule ne dit rien ; c'est la comparaison avec les mesures passées dans les mêmes conditions qui révèle une dérive.",
  "C'est pourquoi on note toujours la cote de retenue, la date et les conditions particulières (pluies, travaux). Elles servent à séparer les effets normaux de l'éventuelle évolution lente qui, elle, intéresse les spécialistes.",
  "Le releveur est le premier maillon : une mesure soignée, refaite en cas de doute, et des observations visuelles notées (suintements, fissures, eau trouble) valent beaucoup."],
 ordres=["Fréquences de relevé : de quelques jours à quelques mois selon l'appareil et l'ouvrage."],
 vigilance=["Interprétation et seuils relèvent des spécialistes et des consignes de l'ouvrage : le releveur signale, il ne conclut pas seul."],
 questions=[
  {"q":"Pourquoi note-t-on toujours la cote de retenue avec une mesure d'auscultation ?","r":"Parce que les mesures dépendent de la charge d'eau : on compare à conditions comparables."},
  {"q":"Que faire face à une valeur inhabituelle ?","r":"Refaire la mesure, noter les conditions et signaler selon la consigne, sans conclure seul."}],
 outils=["pressions"], liees=["piezometres","pendules"])

fiche(id="piezometres", domaine="Barrages et auscultation", titre="Piézomètres et sous-pressions",
 resume="Un piézomètre mesure la pression de l'eau dans la fondation ou le corps d'un ouvrage. Ces sous-pressions poussent le barrage vers le haut : le drainage sert justement à les maintenir basses.",
 essentiel=[
  "Piézomètre ouvert : on mesure la profondeur de l'eau dans un tube (sonde à ruban).",
  "Piézomètre fermé : un capteur de pression ou un manomètre donne directement la pression.",
  "Niveau piézométrique = cote de la tête du tube − profondeur mesurée.",
  "Les drains abaissent les sous-pressions ; leur colmatage les fait remonter.",
  "Une sous-pression se lit en regard de la cote de retenue et de la cote aval."],
 comprendre=[
  "L'eau de la retenue s'infiltre sous le barrage et exerce une poussée verticale sur sa base, qui allège l'ouvrage et réduit sa stabilité. Les voiles d'étanchéité et les drains sont là pour la limiter.",
  "Un piézomètre qui monte alors que la retenue est stable peut traduire un drain qui se colmate. Un piézomètre qui suit trop fidèlement la retenue peut signaler un chemin d'eau privilégié. D'où l'intérêt de suivre chaque appareil dans le temps.",
  "Conversion utile : 1 bar mesuré par un manomètre ≈ 10,2 m d'eau au-dessus du point de mesure."],
 ordres=["Précision d'une sonde à ruban : de l'ordre du centimètre."],
 vigilance=["Les méthodes et la conversion propres à chaque appareil sont celles des documents d'auscultation du site."],
 questions=[
  {"q":"Comment calcule-t-on le niveau piézométrique avec un piézomètre ouvert ?","r":"Cote de la tête du tube moins la profondeur mesurée de l'eau."},
  {"q":"Piézomètre en hausse à retenue stable : quelle hypothèse ?","r":"Un drain qui se colmate (à confirmer et signaler)."}],
 outils=["pressions"], liees=["auscultation-principes","capteurs-pression-niveau"])

fiche(id="pendules", domaine="Barrages et auscultation", titre="Pendules et déplacements",
 resume="Les pendules mesurent les déplacements horizontaux d'un barrage. Un fil tendu sert de verticale de référence ; on mesure la position de l'ouvrage par rapport à ce fil.",
 essentiel=[
  "Pendule direct : fil accroché en haut, lesté en bas ; il mesure le déplacement du point d'ancrage par rapport à la table de lecture.",
  "Pendule inverse : fil ancré profondément dans la fondation, tendu par un flotteur ; il donne une référence fixe.",
  "Mesures selon deux axes : amont-aval et rive droite-rive gauche.",
  "Effets normaux : poussée de la retenue (vers l'aval) et température (saisonnier).",
  "La lecture se fait au coordinomètre ou par télémesure."],
 comprendre=[
  "Un fil lesté pend toujours à la verticale : c'est un repère parfait. Si le barrage bouge, la console de lecture bouge avec lui, et l'écart avec le fil donne le déplacement.",
  "En été, le parement aval chauffe et se dilate : une voûte tend à se déplacer vers l'amont. En hiver, l'inverse. Avec la retenue haute, la poussée l'entraîne vers l'aval. La mesure est la somme de ces effets, que l'analyse sépare.",
  "Pendules direct et inverse se complètent : le direct donne le mouvement relatif dans l'ouvrage, l'inverse rattache le tout à un point fixe profond."],
 ordres=["Amplitudes saisonnières : de quelques millimètres à quelques centimètres selon l'ouvrage."],
 vigilance=["Ne pas toucher au fil ni au lest : la mesure serait faussée. Suivre la méthode du site."],
 questions=[
  {"q":"Quelle est la différence entre pendule direct et pendule inverse ?","r":"Le direct est accroché en haut et lesté en bas ; l'inverse est ancré dans la fondation et tendu par un flotteur, il sert de référence fixe."},
  {"q":"Quels sont les deux effets normaux qui font bouger un barrage ?","r":"La poussée de la retenue et la température (cycle saisonnier)."}],
 outils=[], liees=["auscultation-principes","piezometres"])

fiche(id="symboles-electriques", domaine="Lecture de schémas", titre="Lire un schéma électrique : symboles et repères",
 resume="Un schéma électrique utilise des symboles normalisés et des repères pour relier les éléments dispersés sur plusieurs folios. Savoir lire un contact, une bobine et un renvoi de folio suffit à suivre la plupart des circuits.",
 essentiel=[
  "Bobine de relais ou de contacteur : un rectangle ; ses contacts portent le même repère, parfois sur d'autres folios.",
  "Contacts dessinés au repos : NO ouvert, NF fermé.",
  "Repères de folio et de colonne : indiquent où trouver la suite d'un fil ou les contacts d'une bobine.",
  "Bornes repérées par bornier et numéro.",
  "Les fonctions de protection sont souvent identifiées par leur code ANSI (87, 40, 32…)."],
 comprendre=[
  "Un schéma développé n'est pas un plan d'implantation : la bobine d'un relais peut être dessinée au folio 12 et ses contacts aux folios 15 et 30. Les renvois sous la bobine indiquent où sont ses contacts.",
  "Méthode simple : partir de l'effet (le voyant, la bobine qui doit agir), remonter les contacts en série, et pour chacun se demander « qu'est-ce qui le fait changer d'état ? ».",
  "Les codes ANSI donnent la fonction d'une protection indépendamment du constructeur : 87 différentielle, 40 perte d'excitation, 32 retour de puissance, 50/51 surintensité, 64 défaut à la terre."],
 ordres=[],
 vigilance=["Le schéma de référence est la version en vigueur du site : une copie personnelle peut être périmée."],
 questions=[
  {"q":"Dans quel état sont dessinés les contacts ?","r":"Au repos : organe non actionné, hors tension."},
  {"q":"Que signifient les codes ANSI 87, 40 et 32 ?","r":"Différentielle, perte d'excitation, retour de puissance."}],
 outils=[], liees=["logique-securites","schema-unifilaire","protection-differentielle"])

fiche(id="schema-unifilaire", domaine="Lecture de schémas", titre="Le schéma unifilaire",
 resume="Le schéma unifilaire représente un circuit triphasé par un seul trait. Il montre l'architecture d'un poste ou d'une centrale : alternateurs, transformateurs, disjoncteurs, sectionneurs et jeux de barres.",
 essentiel=[
  "Un trait = les trois phases.",
  "Disjoncteur : coupe en charge et sur défaut.",
  "Sectionneur : isole visiblement, il ne coupe pas de courant de charge.",
  "Sectionneur de terre : relie un circuit consigné à la terre.",
  "Transformateurs de courant et de tension : alimentent mesures et protections."],
 comprendre=[
  "L'unifilaire répond à la question « qu'est-ce qui est relié à quoi ? ». C'est le document de base pour comprendre une manœuvre ou un défaut : quel disjoncteur isole quelle partie.",
  "Disjoncteur et sectionneur ne jouent pas le même rôle : le disjoncteur interrompt le courant, le sectionneur assure une coupure visible et sûre une fois le courant interrompu. D'où l'ordre classique : on ouvre le disjoncteur avant les sectionneurs.",
  "Les transformateurs de mesure sont placés à des endroits précis : leur position détermine ce que voit chaque protection, par exemple les limites de la zone d'une différentielle."],
 ordres=[],
 vigilance=["Les manœuvres suivent exclusivement les fiches et consignes de manœuvre du site."],
 questions=[
  {"q":"Quelle différence entre disjoncteur et sectionneur ?","r":"Le disjoncteur coupe le courant, y compris de défaut ; le sectionneur assure une isolation visible, sans couper de courant de charge."},
  {"q":"Que représente un seul trait sur un unifilaire ?","r":"Les trois phases d'un circuit triphasé."}],
 outils=[], liees=["symboles-electriques","protection-differentielle","transformateur-groupe"])

fiche(id="schema-hydraulique", domaine="Lecture de schémas", titre="Lire un schéma hydraulique",
 resume="Les schémas de circuits d'huile utilisent des symboles normalisés (norme ISO 1219) : pompes, distributeurs, clapets, accumulateurs, vérins. Comme en électricité, les organes sont dessinés au repos.",
 essentiel=[
  "Pompe : cercle avec un triangle plein pointé vers l'extérieur (sens de refoulement).",
  "Distributeur : cases juxtaposées, une par position ; les flèches montrent les passages.",
  "Clapet anti-retour : bille sur un siège, laisse passer dans un seul sens.",
  "Limiteur de pression : protège le circuit en renvoyant l'huile au réservoir.",
  "Accumulateur : forme oblongue verticale, séparée en deux (gaz / huile)."],
 comprendre=[
  "Un distributeur se lit case par case : la case dessinée près des raccordements est la position de repos. Pour connaître l'effet d'une commande, on « fait glisser » mentalement la case voisine en face des raccordements.",
  "Pour suivre un circuit, partir de la pompe, suivre la pression à travers distributeurs et clapets jusqu'au vérin, puis revenir par le retour au réservoir.",
  "Les liaisons en trait plein portent la pression et le retour ; les traits interrompus sont des pilotages ou des drains."],
 ordres=[],
 vigilance=["Un circuit dessiné au repos peut contenir de l'huile sous pression : accumulateurs et vérins chargés doivent être neutralisés selon la consigne."],
 questions=[
  {"q":"Comment lit-on un distributeur sur un schéma hydraulique ?","r":"Une case par position ; la case raccordée est la position de repos, on fait glisser les autres pour voir l'effet des commandes."},
  {"q":"Que représentent les traits interrompus ?","r":"Des pilotages ou des drains."}],
 outils=[], liees=["centrale-huile-regulation","symboles-electriques"])
