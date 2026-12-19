# Vérification affirmation par affirmation (étape A : PT100, statisme, cavitation).
# États : a_verifier, verifiee (1 source consultée), verifiee2 (2 sources), demontree (calcul ou
# raisonnement explicité à partir d'affirmations vérifiées), contestee.
# Une source « payante » n'a pas été consultée ici : elle ne suffit jamais seule à vérifier.

SOURCES = {
 "omega-z251": {"titre": "RTD Tables according to DIN EN 60751 for Class B and Class A (Z-251)", "auteur": "Omega Engineering (DwyerOmega)", "annee": "s. d.", "url": "https://assets.dwyeromega.com/tech-ref-legacy-pdfs/z251.pdf", "acces": "ouvert"},
 "ti-sbaa275": {"titre": "A Basic Guide to RTD Measurements (SBAA275)", "auteur": "J. Wu, Texas Instruments", "annee": "2018, rév. 2023", "url": "https://www.ti.com/lit/SBAA275", "acces": "ouvert"},
 "ti-snoaa67": {"titre": "RTD Alternative Measurement Methods in Real-Time Control Applications (SNOAA67A)", "auteur": "Texas Instruments", "annee": "2021, rév. 2022", "url": "https://www.ti.com/lit/pdf/snoaa67", "acces": "ouvert"},
 "iec-60751": {"titre": "CEI 60751 — Thermomètres à résistance de platine et capteurs thermométriques de platine industriels", "auteur": "CEI", "annee": "édition 3.0, 2022", "url": "https://webstore.iec.ch", "acces": "payant, non consulté"},
 "nist-5078": {"titre": "NISTIR 5078 — Thermodynamic Properties of Water: Tabulation from the IAPWS Formulation 1995", "auteur": "A. H. Harvey, NIST", "annee": "1998", "url": "https://nvlpubs.nist.gov/nistpubs/Legacy/IR/nistir5078.pdf", "acces": "ouvert"},
 "sei-ref-05": {"titre": "SEI REF 05 — Paramètres clés pour la sûreté des systèmes électriques insulaires", "auteur": "EDF Systèmes énergétiques insulaires (document public)", "annee": "V2, 2018", "url": "https://www.edf.gp/sites/sei_gp/files/SEI/producteurs/guadeloupe/sei_ref_05_v2.pdf", "acces": "ouvert"},
 "rte-memento": {"titre": "Mémento de la sûreté du système électrique", "auteur": "RTE", "annee": "édition 2004", "url": "https://www.rte-france.com", "acces": "ouvert, non consulté ici"},
 "rte-regles-ssy": {"titre": "Règles Services Système Fréquence", "auteur": "RTE (règles approuvées par la CRE)", "annee": "version applicable au 30 mai 2020", "url": "https://www.cre.fr/content/download/22347/file/Regles_services_systeme_frequence_V5_1.pdf", "acces": "ouvert"},
 "ets-sabourin": {"titre": "ENR811 Ingénierie hydraulique : les bases de l'ingénierie hydraulique (notes de cours, licence CC BY 4.0)", "auteur": "M. Sabourin, ÉTS Montréal", "annee": "2021", "url": "https://ena.etsmtl.ca/pluginfile.php/1365666/mod_resource/content/1/15.6_PubPapier.pdf", "acces": "ouvert"},
 "plastre-2019": {"titre": "Prédiction de l'érosion de cavitation par une méthode multi-échelle (mémoire de maîtrise)", "auteur": "L. Plastre, Polytechnique Montréal", "annee": "2019", "url": "https://publications.polymtl.ca/4030/", "acces": "ouvert"},
 "arn-1998": {"titre": "Analyse et prédiction de la baisse de rendement des turbines Francis par cavitation à bulles (thèse n° 1799)", "auteur": "C. Arn, EPFL", "annee": "1998", "url": "https://infoscience.epfl.ch/record/32276", "acces": "ouvert"},
 "umc-ms": {"titre": "Machines synchrones (support de cours)", "auteur": "Université Frères Mentouri Constantine 1", "annee": "s. d.", "url": "https://fac.umc.edu.dz/ista/pdf/cours/Machines%20synchrones.pdf", "acces": "ouvert"},
 "biskra-ms": {"titre": "Cours sur les machines synchrones triphasées (Électrotechnique fondamentale II)", "auteur": "Université de Biskra", "annee": "s. d.", "url": "https://elearning.univ-biskra.dz/moodle/mod/resource/view.php?id=176330", "acces": "ouvert"},
 "mila-ms": {"titre": "La machine synchrone (support de cours)", "auteur": "Centre universitaire de Mila", "annee": "2025", "url": "https://elearning.centre-univ-mila.dz/a2025/mod/resource/view.php?id=54705", "acces": "ouvert"},
 "mila-elt": {"titre": "Électrotechnique — Cours 9 : puissances en régime sinusoïdal", "auteur": "Centre universitaire de Mila", "annee": "2009", "url": "https://elearning.centre-univ-mila.dz/a2025/mod/resource/view.php?id=52355", "acces": "ouvert"},
 "msila-tri": {"titre": "Électrotechnique fondamentale 1, chapitre 3 : circuits et puissances en triphasé", "auteur": "S. Chaouch, Université de M'Sila", "annee": "2018-2019", "url": "https://elearning.univ-msila.dz/moodle/mod/resource/view.php?id=39314", "acces": "ouvert"},
 "lorraine-dufour": {"titre": "Alternateur synchrone (ENRS8AB, 2A Énergie)", "auteur": "S. Dufour, Université de Lorraine", "annee": "s. d.", "url": "https://arche.univ-lorraine.fr/mod/resource/view.php?id=190856", "acces": "ouvert"},
 "bejaia-hyd3": {"titre": "Hydraulique 3 (cours, L3 hydraulique urbaine)", "auteur": "A. Berreksi, Université de Béjaïa", "annee": "2015-2016", "url": "https://elearning.univ-bejaia.dz/mod/resource/view.php?id=42728", "acces": "ouvert"},
 "franc-michel": {"titre": "Fundamentals of Cavitation (ISBN 978-1-4020-2232-6)", "auteur": "J.-P. Franc, J.-M. Michel", "annee": "Kluwer, 2004", "url": "", "acces": "ouvrage, non consulté ici"},
 "avellan-2004": {"titre": "Introduction to Cavitation in Hydraulic Machinery", "auteur": "F. Avellan, EPFL", "annee": "2004", "url": "https://infoscience.epfl.ch/record/254965", "acces": "ouvert, texte intégral non consulté ici"},
}

def A(texte, type, etat, *refs):
    return {"t": texte, "type": type, "etat": etat, "refs": [{"src": r[0], "loc": r[1]} for r in refs]}

# Textes modifiés lors de la vérification (remplacements exacts dans les fiches générées).
CORRECTIONS = {
 "cavitation": {
  "Elle apparaît là où la vitesse est élevée et la pression basse : sortie de roue, faces des aubes.": "Elle apparaît là où la pression locale est la plus basse : par exemple au bord d'attaque ou à la sortie des aubes de la roue, et dans les tourbillons sous la roue.",
  "Signes : bruit de « gravier », vibrations, baisse de rendement, érosion en « nid d'abeille ».": "Signes : bruit, vibrations, baisse de rendement, érosion du métal.",
  "Facteurs aggravants : niveau aval bas, fonctionnement hors du point nominal, forte charge.": "Facteurs aggravants : niveau aval bas, fonctionnement loin du point nominal.",
  "L'injection d'air sous la roue vise surtout la torche de charge partielle ; son effet sur la cavitation reste secondaire.": "L'admission d'air près de la roue, par effet venturi, est un moyen passif de limiter la cavitation ; elle coûte un peu de rendement.",
  "En quelques microsecondes, l'eau se referme sur la bulle et produit des micro-jets et des ondes de pression qui, répétés des millions de fois, arrachent la surface du métal.": "Près d'une paroi, la bulle s'écrase de façon dissymétrique : un micro-jet la traverse, puis une onde de pression suit. Répétées sans cesse, ces implosions arrachent la surface du métal.",
  "Bruit de crépitement ou de gravier dans la roue ou l'aspirateur.": "Bruit ou vibrations qui augmentent quand le niveau aval baisse.",
  "Érosion en « éponge » des aubes repérée en inspection.": "Érosion du métal des aubes constatée lors d'une inspection.",
  "Bruit de gravier, vibrations, érosion en nid d'abeille, baisse de rendement.": "Bruit, vibrations, érosion du métal, baisse de rendement.",
 },
 "turbine-francis": {
  "les grandes Francis sont souvent calées sous le niveau aval.": "une roue plus noyée sous le niveau aval cavite moins, au prix de travaux de génie civil plus importants.",
 },
 "pt100": {
  "Environ 0,385 Ω par °C autour de la température ambiante.": "Environ 0,39 Ω par °C autour de 20 °C (0,385 Ω/°C en moyenne entre 0 et 100 °C).",
  "Pour vérifier une sonde, on la déconnecte et on mesure sa résistance à l'ohmmètre, puis on la convertit en température avec la table ou le calculateur.": "Le principe du contrôle d'une sonde est de comparer sa résistance à la table de la norme : le calculateur PT100 fait cette conversion. La façon d'intervenir sur une sonde en service relève des consignes du site.",
  "Environ 0,385 Ω/°C.": "Environ 0,39 Ω/°C (0,385 Ω/°C en moyenne entre 0 et 100 °C).",
 },
 "statisme": {
  "C'est le réglage primaire de fréquence, automatique et rapide.": "C'est le réglage primaire de fréquence : automatique, il agit en premier.",
  "Le réglage secondaire ramène ensuite la fréquence à 50 Hz.": "Le réglage secondaire, centralisé, ramène ensuite la fréquence à sa valeur de consigne et les échanges aux frontières à leur programme.",
  "c'est le réglage secondaire, plus lent, qui l'annule en déplaçant les consignes de puissance.": "c'est le réglage secondaire, automatique et centralisé au dispatching national, qui l'annule ensuite.",
  "Définition : s = (Δf / fn) / (ΔP / Pn).": "Définition : s = − (Δf / fn) / (ΔP / Pn) ; le signe moins traduit qu'une baisse de fréquence entraîne une hausse de puissance.",
  "Valeurs de statisme courantes : quelques pour cent (souvent 4 à 6 %).": "Valeurs de statisme : quelques pour cent ; un référentiel public d'EDF SEI fixe par exemple une plage contractuelle de 3 à 10 %, et 4 % est une valeur souvent prise en exemple.",
 },
}

AFFIRMATIONS = {
 "pt100": [
  A("Une PT100 vaut 100 Ω à 0 °C.", "valeur", "verifiee", ("omega-z251", "p. 1, R0 = 100 Ω"), ("iec-60751", "§ 4.2")),
  A("Au-dessus de 0 °C : R(t) = R0 (1 + A·t + B·t²), A = 3,9083 × 10^−3 par °C, B = −5,775 × 10^−7 par °C².", "relation", "verifiee2", ("omega-z251", "p. 1, équation t ≥ 0 °C"), ("ti-sbaa275", "§ 1.1, équation de Callendar–Van Dusen")),
  A("R(100 °C) ≈ 138,51 Ω ; R(20 °C) ≈ 107,79 Ω ; R(50 °C) ≈ 119,40 Ω.", "valeur", "demontree", ("omega-z251", "calcul avec l'équation p. 1 ; testé dans l'appli")),
  A("Coefficient moyen α = 0,00385 par °C entre 0 et 100 °C, soit 0,385 Ω/°C pour une PT100 ; pente d'environ 0,39 Ω/°C vers 20 °C.", "valeur", "verifiee", ("omega-z251", "p. 1, α = 0,00385 ; pente calculée par dérivation")),
  A("En montage 2 fils, la résistance des conducteurs s'ajoute à celle de la sonde et ne peut pas en être séparée.", "fonctionnement", "verifiee2", ("ti-snoaa67", "§ 1.3, Figure 1-1"), ("ti-sbaa275", "§ 1.3, Figure 1-3")),
  A("Les montages 3 et 4 fils compensent ou éliminent la résistance des conducteurs.", "fonctionnement", "verifiee", ("ti-sbaa275", "§ 1.3 et § 1.4.1 (Lead Resistance Cancellation)")),
  A("Une sonde coupée se lit comme une résistance infinie ; un court-circuit comme une résistance quasi nulle.", "fonctionnement", "demontree", ("ti-sbaa275", "raisonnement à partir de la mesure ratiométrique, § 1.4")),
 ],
 "statisme": [
  A("Le statisme relie l'écart de fréquence relatif à la variation de puissance relative, rapportée à la puissance maximale.", "relation", "verifiee", ("sei-ref-05", "§ 3.2, p. 6–7 (Δf/f0 et ΔP/Pbrute max)")),
  A("Exemples : 100 MW, 4 %, −0,1 Hz donnent +5 MW ; 6 MW, 4 %, −0,1 Hz donnent +0,30 MW ; une baisse de 4 % de la fréquence ferait varier la puissance de 100 % de Pn.", "valeur", "demontree", ("sei-ref-05", "calcul avec la définition § 3.2 ; testé dans l'appli")),
  A("Un référentiel public fixe une plage contractuelle de 3 à 10 %, avec 4 % cité en exemple.", "valeur", "verifiee", ("sei-ref-05", "§ 3.2 p. 6 (3 à 10 %) ; § 6.2 p. 16, nota 1 (4 %)")),
  A("Plus le statisme est faible, plus le groupe varie sa puissance pour un même écart de fréquence.", "relation", "demontree", ("sei-ref-05", "conséquence directe de la définition § 3.2")),
  A("À statisme égal, les groupes se répartissent les variations au prorata de leur puissance de référence.", "relation", "demontree", ("sei-ref-05", "conséquence de la définition § 3.2 appliquée à chaque groupe")),
  A("Le réglage primaire est automatique et agit en premier ; le réglage secondaire, automatique et centralisé au dispatching national, rétablit ensuite la fréquence à sa consigne et les échanges à leur programme.", "fonctionnement", "verifiee", ("rte-regles-ssy", "article 2 (principes) et article 3.3 (définitions)")),
 ],
 "cavitation": [
  A("Pression de vapeur saturante de l'eau à 20 °C : 2,339 kPa (absolus).", "valeur", "verifiee", ("nist-5078", "Table 1, p. 4 : 0,0023393 MPa à 20 °C")),
  A("2,3 kPa correspondent à environ 0,23 m de colonne d'eau.", "valeur", "demontree", ("nist-5078", "h = p / (ρ·g) ; testé dans l'appli")),
  A("La vaporisation vient d'une chute de pression sous la pression de vapeur, sans changement de température ; c'est la pression absolue qui compte.", "fonctionnement", "verifiee2", ("plastre-2019", "chapitre 1, p. 1"), ("ets-sabourin", "p. 11, définition du σ par la pression statique absolue moins la pression de vapeur")),
  A("Près d'une paroi, l'implosion dissymétrique d'une bulle produit un micro-jet puis une onde de pression ; répétées, elles érodent le métal.", "fonctionnement", "verifiee", ("plastre-2019", "chapitre 1, p. 5")),
  A("Elle apparaît aux points de plus basse pression : bord d'attaque des aubes de la roue, sortie de roue, tourbillons sous la roue.", "fonctionnement", "verifiee2", ("plastre-2019", "chapitre 1, p. 3 (bord d'attaque des aubes de roue Francis)"), ("ets-sabourin", "p. 8 et p. 10 (torche, vortex de charge partielle)")),
  A("Un niveau aval plus bas réduit le coefficient de Thoma σ, donc la marge avant cavitation ; noyer davantage la roue la réduit, au prix d'un génie civil plus coûteux.", "relation", "verifiee", ("ets-sabourin", "p. 11–12 : σ = (hatm + hf − hs − hv) / H, hs = zr − zaval")),
  A("Les phénomènes de cavitation dépendent du point de fonctionnement (torche et vortex de charge partielle notamment).", "fonctionnement", "verifiee", ("ets-sabourin", "p. 8 (colline de rendement) et p. 10")),
  A("Effets : vibrations, bruit, érosion, baisse de rendement.", "fonctionnement", "verifiee2", ("ets-sabourin", "p. 9"), ("plastre-2019", "p. 3 ; voir aussi la thèse d'Arn (EPFL, 1998), résumé, sur la baisse de rendement en fonction de σ")),
  A("L'admission d'air près de la roue, par effet venturi, est un moyen passif de limiter la cavitation, avec une petite perte de rendement.", "fonctionnement", "verifiee", ("ets-sabourin", "p. 23–24")),
 ],
 "puissances-active-reactive": [
  A("P = U·I·cos φ, Q = U·I·sin φ, S = U·I, cos φ = P / S et Q = √(S² − P²) (par phase).", "relation", "verifiee", ("mila-elt", "§ c et d, puissances apparente et réactive")),
  A("En triphasé équilibré, U = √3·V et S = √3·U·I.", "relation", "demontree", ("msila-tri", "§ 3.3 (U = √3 V) et § 3.4 (théorème de Boucherot)")),
  A("Un alternateur surexcité fournit du réactif au réseau ; sous-excité, il en absorbe.", "fonctionnement", "verifiee", ("mila-ms", "p. 12–13")),
  A("La puissance active fournie vient de la puissance mécanique de la turbine (aux pertes près) ; le réactif dépend du courant d'excitation.", "relation", "verifiee2", ("lorraine-dufour", "diapositive « Alternateur synchrone : puissances », Pa = Pm − PJs"), ("mila-ms", "p. 12–13")),
  A("À P égale, un cos φ plus faible impose un courant plus élevé, donc plus de pertes (proportionnelles à I²).", "relation", "demontree", ("mila-elt", "P = U·I·cos φ, d'où I = P / (U·cos φ)")),
  A("Énergie = puissance × durée : 1 MW pendant 1 h = 1 MWh.", "relation", "demontree"),
  A("cos φ nominal fréquent d'un alternateur : de l'ordre de 0,85 à 0,95.", "valeur", "a_verifier"),
  A("Moteurs, transformateurs et lignes consomment du réactif ; le réseau en a besoin pour tenir sa tension.", "fonctionnement", "a_verifier"),
 ],
 "alternateur-synchrone": [
  A("f = p·n / 60 (f en Hz, n en tr/min, p en paires de pôles).", "relation", "verifiee2", ("umc-ms", "« Relation entre vitesse de rotation et fréquence »"), ("biskra-ms", "§ 2.1, équation (1)")),
  A("Le stator porte trois enroulements décalés de 120° ; le rotor est alimenté en courant continu.", "fonctionnement", "verifiee", ("umc-ms", "sections « Stator » et « Rotor »")),
  A("Les alternateurs hydrauliques tournent lentement et ont beaucoup de pôles (exemple : p = 40 à 75 tr/min).", "valeur", "verifiee2", ("umc-ms", "« Remarques »"), ("biskra-ms", "§ 1 (jusqu'à 60 pôles à 100 tr/min)")),
  A("La vitesse de rotation est liée à la fréquence : couplé, l'alternateur tourne au synchronisme imposé par le réseau.", "relation", "verifiee", ("lorraine-dufour", "diapositive « Polarité » : Ω = ω / p")),
  A("Ouvrir la turbine augmente la puissance active fournie ; l'excitation agit surtout sur le réactif.", "relation", "verifiee2", ("lorraine-dufour", "Pa = Pm − PJs"), ("mila-ms", "p. 12–13")),
  A("Rendement d'un grand alternateur : souvent supérieur à 97 %.", "valeur", "a_verifier"),
  A("La tension produite dépend surtout du courant d'excitation et de la vitesse.", "relation", "a_verifier", ("biskra-ms", "expression de la f.é.m., à relire")),
 ],
 "coup-de-belier": [
  A("Fermeture brusque (T < 2L/a) : surpression maximale b = a·u0 / g, soit Δp = ρ·a·Δv.", "relation", "verifiee", ("bejaia-hyd3", "§ 3.9.1, équation (20)")),
  A("Fermeture lente (T > 2L/a) : surpression réduite, b = 2·u0·L / (g·T) (Michaud).", "relation", "verifiee", ("bejaia-hyd3", "§ 3.9.2, équation (22)")),
  A("La célérité de l'onde dans une conduite en acier est de l'ordre de 1 000 m/s.", "valeur", "demontree", ("bejaia-hyd3", "§ 3.7, formule d'Allievi, équation (13), avec K = 0,5 pour l'acier et D/e ≈ 100")),
  A("Protections : loi de fermeture des organes, soupapes de décharge, cheminées d'équilibre.", "fonctionnement", "verifiee", ("bejaia-hyd3", "§ 3.5 et 3.9 (durée de fermeture), § 4.3 (soupapes), § 4.7 (cheminées)")),
  A("1 m/s arrêté instantanément : environ 10 bar ; aller-retour de l'onde dans 1 km : environ 2 s.", "valeur", "demontree", ("bejaia-hyd3", "calculs avec les équations (20) et 2L/a ; testés dans l'appli")),
  A("Au déclenchement, la loi de fermeture du vannage est un compromis entre survitesse et coup de bélier.", "fonctionnement", "a_verifier"),
 ],
 "turbine-francis": [
  A("Puissance hydraulique : P = ρ·g·Q·H.", "relation", "verifiee", ("ets-sabourin", "p. 3 (E = g·H) et p. 5 (Ph = ρ·Q·E)")),
  A("L'ouverture des directrices fixe la configuration de la machine, donc son débit.", "fonctionnement", "verifiee", ("ets-sabourin", "p. 7")),
  A("Le calage de la roue par rapport au niveau aval fixe la marge à la cavitation ; une roue plus noyée cavite moins mais coûte plus en génie civil.", "relation", "verifiee", ("ets-sabourin", "p. 11–12")),
  A("À charge partielle apparaissent une torche et des vortex sous la roue.", "fonctionnement", "verifiee", ("ets-sabourin", "p. 8 et p. 10")),
  A("1 m³/s sous 100 m : 0,98 MW avant rendement.", "valeur", "demontree", ("ets-sabourin", "calcul avec P = ρ·g·Q·H ; testé dans l'appli")),
  A("L'aspirateur ralentit l'eau et récupère une partie de son énergie cinétique.", "fonctionnement", "a_verifier"),
  A("Rendement au meilleur point souvent supérieur à 90 % ; turbine des moyennes chutes, de quelques dizaines à plusieurs centaines de mètres.", "valeur", "a_verifier", ("ets-sabourin", "p. 48 : exemple à 92–94 %, insuffisant pour une généralité")),
 ],

}
