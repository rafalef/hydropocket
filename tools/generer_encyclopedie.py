# Assemble l'encyclopédie embarquée (assets/savoir/encyclopedie.json) et contrôle sa structure.
import json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import encyclo_1, encyclo_2, encyclo_3  # noqa
from encyclo_1 import F
from encyclo_complements import C

assert set(C) == {f['id'] for f in F}, 'compléments incomplets'
for f in F:
    c = C[f['id']]
    f.update(c)
    f.setdefault('prerequis', [])
    # Statut technique : rédigée, relue par l'audit du 19/12/2026, pas encore vérifiée sur sources par un tiers.
    f['statut'] = 'a_verifier'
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
out = {'format': 'hydropocket-encyclopedie', 'version': 2, 'date': '2026-12-19',
       'audit': '2026-12-19',
       'avertissement': "Contenu pédagogique générique. Il ne remplace ni les procédures, ni les consignes, ni la documentation du site.",
       'fiches': F}
chemin = os.path.join(os.path.dirname(__file__), '..', 'assets', 'savoir', 'encyclopedie.json')
json.dump(out, open(chemin, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(len(F), 'fiches,', os.path.getsize(chemin), 'octets')
