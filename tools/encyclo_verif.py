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
 "franc-michel": {"titre": "Fundamentals of Cavitation (ISBN 978-1-4020-2232-6)", "auteur": "J.-P. Franc, J.-M. Michel", "annee": "Kluwer, 2004", "url": "", "acces": "ouvrage, non consulté ici"},
 "avellan-2004": {"titre": "Introduction to Cavitation in Hydraulic Machinery", "auteur": "F. Avellan, EPFL", "annee": "2004", "url": "https://infoscience.epfl.ch/record/254965", "acces": "ouvert, texte intégral non consulté ici"},
}

def A(texte, type, etat, *refs):
    return {"t": texte, "type": type, "etat": etat, "refs": [{"src": r[0], "loc": r[1]} for r in refs]}

# Textes modifiés lors de la vérification (remplacements exacts dans les fiches générées).
CORRECTIONS = {
 "pt100": {
  "Environ 0,385 Ω par °C autour de la température ambiante.": "Environ 0,39 Ω par °C autour de 20 °C (0,385 Ω/°C en moyenne entre 0 et 100 °C).",
  "Pour vérifier une sonde, on la déconnecte et on mesure sa résistance à l'ohmmètre, puis on la convertit en température avec la table ou le calculateur.": "Le principe du contrôle d'une sonde est de comparer sa résistance à la table de la norme : le calculateur PT100 fait cette conversion. La façon d'intervenir sur une sonde en service relève des consignes du site.",
  "Environ 0,385 Ω/°C.": "Environ 0,39 Ω/°C (0,385 Ω/°C en moyenne entre 0 et 100 °C).",
 },
 "statisme": {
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
  A("Exemple : 100 MW, 4 %, −0,1 Hz donnent +5 MW ; 6 MW, 4 %, −0,1 Hz donnent +0,30 MW.", "valeur", "demontree", ("sei-ref-05", "calcul avec la définition § 3.2 ; testé dans l'appli")),
  A("Un référentiel public fixe une plage contractuelle de 3 à 10 %, avec 4 % cité en exemple.", "valeur", "verifiee", ("sei-ref-05", "§ 3.2 p. 6 (3 à 10 %) ; § 6.2 p. 16, nota 1 (4 %)")),
  A("Plus le statisme est faible, plus le groupe varie sa puissance pour un même écart de fréquence.", "relation", "demontree", ("sei-ref-05", "conséquence directe de la définition § 3.2")),
  A("À statisme égal, les groupes se répartissent les variations au prorata de leur puissance de référence.", "relation", "demontree", ("sei-ref-05", "conséquence de la définition § 3.2 appliquée à chaque groupe")),
  A("Le réglage primaire est automatique et rapide ; le réglage secondaire, plus lent, ramène la fréquence à sa valeur de consigne.", "fonctionnement", "a_verifier", ("rte-memento", "chapitre sur le réglage fréquence-puissance, à localiser")),
 ],
 "cavitation": [
  A("Pression de vapeur saturante de l'eau à 20 °C : 2,339 kPa (absolus).", "valeur", "verifiee", ("nist-5078", "Table 1, p. 4 : 0,0023393 MPa à 20 °C")),
  A("2,3 kPa correspondent à environ 0,23 m de colonne d'eau.", "valeur", "demontree", ("nist-5078", "h = p / (ρ·g) ; testé dans l'appli")),
  A("La vaporisation se produit quand la pression locale descend sous la pression de vapeur, sans apport de chaleur.", "fonctionnement", "a_verifier", ("franc-michel", "chapitre 1, à localiser")),
  A("L'érosion vient de l'implosion des bulles près des parois (micro-jets, ondes de pression).", "fonctionnement", "a_verifier", ("franc-michel", "chapitres sur l'implosion et l'érosion, à localiser")),
  A("Un niveau aval plus bas réduit la marge avant cavitation (coefficient de Thoma plus faible).", "relation", "a_verifier", ("avellan-2004", "définition du nombre de Thoma, à localiser")),
  A("Signes : bruit de gravier, vibrations, baisse de rendement, érosion des aubes.", "fonctionnement", "a_verifier", ("avellan-2004", "effets sur rendement et intégrité, à localiser")),
  A("L'injection d'air vise surtout la torche de charge partielle ; son effet sur la cavitation reste secondaire.", "fonctionnement", "a_verifier"),
 ],
}
