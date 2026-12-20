# Assemble l'encyclopédie embarquée (assets/savoir/encyclopedie.json) et contrôle sa structure.
import json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import encyclo_1, encyclo_2, encyclo_3, encyclo_4  # noqa
from encyclo_1 import F
from encyclo_complements import C
from encyclo_verif import SOURCES, AFFIRMATIONS, CORRECTIONS

assert set(C) <= {f['id'] for f in F}, 'complément sans fiche'
for f in F:
    f.update(C.get(f['id'], {}))
    f.setdefault('prerequis', [])
    # Statut technique : rédigée, relue par l'audit du 19/12/2026, pas encore vérifiée sur sources par un tiers.
    f['statut'] = 'a_verifier'
    for avant, apres in CORRECTIONS.get(f['id'], {}).items():
        texte = json.dumps(f, ensure_ascii=False)
        assert avant in texte, (f['id'], avant)
        f.update(json.loads(texte.replace(json.dumps(avant, ensure_ascii=False)[1:-1], json.dumps(apres, ensure_ascii=False)[1:-1])))
    if f['id'] in AFFIRMATIONS:
        aff = AFFIRMATIONS[f['id']]
        for a in aff:
            assert a['etat'] in ('a_verifier', 'verifiee', 'verifiee2', 'demontree', 'contestee', 'pratique_site'), a
            for r in a['refs']:
                assert r['src'] in SOURCES, r
            if a['etat'] in ('verifiee', 'verifiee2'):
                ouvertes = [r for r in a['refs'] if SOURCES[r['src']]['acces'] == 'ouvert']
                assert len(ouvertes) >= (2 if a['etat'] == 'verifiee2' else 1), ('source ouverte consultée requise', a['t'])
        f['affirmations'] = aff
        f['sources'] = sorted({r['src'] for a in aff for r in a['refs']})
        if all(a['etat'] in ('verifiee', 'verifiee2', 'demontree', 'pratique_site') for a in aff) and any(a['etat'] in ('verifiee', 'verifiee2') for a in aff):
            f['statut'] = 'verifiee'
    assert f['niveau'] in ('F', 'I', 'A') and f['role'] and f['sources'], f['id']
    for fo in f['formules']:
        assert fo['f'] and fo['v'] and fo['ex'], f['id']

DOMAINES = ['Électrotechnique','Hydraulique','Mécanique','Auxiliaires','Protections électriques',
            'Régulation et réseau','Instrumentation','Automatismes','Barrages et auscultation','Lecture de schémas']
ids = [f['id'] for f in F]
assert len(ids) == len(set(ids)), 'identifiants en double'
for f in F:
    assert f['domaine'] in DOMAINES, f['id']
    for l in f['liees']:
        assert l in ids, (f['id'], l)
    for l in f['prerequis']:
        assert l in ids, (f['id'], l)
    assert len(f['questions']) >= 2 and len(f['essentiel']) >= 3 and f['resume'], f['id']
for d in DOMAINES:
    n = sum(1 for f in F if f['domaine'] == d)
    assert n >= 3, d
# Schémas interactifs : structure et liens.
dossier = os.path.join(os.path.dirname(__file__), '..', 'assets', 'schemas')
for f in F:
    if 'schema' in f:
        sc = json.load(open(os.path.join(dossier, f['schema'] + '.json'), encoding='utf-8'))
        zones = {z['id'] for z in sc['zones']}
        etats = {e['id'] for e in sc['etats']}
        for z in sc['zones']:
            assert z['fiche'] in ids, z
        for fo in sc['formes'] + sc['flux'] + sc['etiquettes']:
            assert fo.get('zone') is None or fo['zone'] in zones, fo
            assert set(fo.get('etats', [])) <= etats, fo
        assert os.path.getsize(os.path.join(dossier, f['schema'] + '.json')) < 60_000
for f in F:
    ILLU = {'alternateur-synchrone': ['alternateur', 'excitation'], 'reglage-tension-reactif': ['excitation'], 'turbine-francis': ['francis', 'distributeur', 'aeration'], 'turbine-kaplan': ['kaplan'], 'turbine-pelton': ['pelton'], 'transformateur-groupe': ['transformateur'],
            'centrale-huile-regulation': ['centrale-huile', 'accumulateur', 'verin'], 'pivot-butee': ['pivot'], 'sequences-demarrage-arret': ['robinet', 'papillon'], 'couplage-synchronisation': ['disjoncteur'], 'protections-synoptique': ['disjoncteur', 'tc', 'tt'], 'refroidissement': ['echangeur', 'pompe'], 'freinage-groupe': ['freinage'], 'vibrations-groupe': ['aeration'], 'capteurs-pression-niveau': ['pressostat'], 'pt100': ['pt100'], 'piezometres': ['piezometre'], 'pendules': ['pendules'], 'protection-differentielle': ['tc']}
    if f['id'] in ILLU:
        f['illustration'] = ILLU[f['id']][0]
        f['illustrations'] = ILLU[f['id']]
        for il in ILLU[f['id']]:
            assert os.path.exists(f'assets/illustrations/{il}.json') and os.path.exists(f'assets/illustrations/{il}.webp'), il
    if f['id'] == 'statisme':
        f['simulateurs'] = ['statisme']
    if f['id'] == 'centrale-huile-regulation':
        f['simulateurs'] = ['centrale-huile']
out = {'format': 'hydropocket-encyclopedie', 'version': 3, 'sources': SOURCES, 'date': '2026-12-19',
       'audit': '2026-12-19',
       'avertissement': "Contenu pédagogique générique. Il ne remplace ni les procédures, ni les consignes, ni la documentation du site.",
       'fiches': F}
chemin = os.path.join(os.path.dirname(__file__), '..', 'assets', 'savoir', 'encyclopedie.json')
json.dump(out, open(chemin, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(len(F), 'fiches,', os.path.getsize(chemin), 'octets')
