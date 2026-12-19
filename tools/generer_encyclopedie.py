# Assemble l'encyclopédie embarquée (assets/savoir/encyclopedie.json) et contrôle sa structure.
import json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import encyclo_1, encyclo_2, encyclo_3  # noqa
from encyclo_1 import F

DOMAINES = ['Électrotechnique','Hydraulique','Mécanique','Auxiliaires','Protections électriques',
            'Régulation et réseau','Instrumentation','Automatismes','Barrages et auscultation','Lecture de schémas']
ids = [f['id'] for f in F]
assert len(ids) == len(set(ids)), 'identifiants en double'
for f in F:
    assert f['domaine'] in DOMAINES, f['id']
    for l in f['liees']:
        assert l in ids, (f['id'], l)
    assert len(f['questions']) >= 2 and len(f['essentiel']) >= 3 and f['resume'], f['id']
for d in DOMAINES:
    n = sum(1 for f in F if f['domaine'] == d)
    assert n >= 3, d
out = {'format': 'hydropocket-encyclopedie', 'version': 1, 'date': '2026-12-19',
       'statut': 'redige_a_relire',
       'avertissement': "Contenu pédagogique générique. Il ne remplace ni les procédures, ni les consignes, ni la documentation du site.",
       'fiches': F}
chemin = os.path.join(os.path.dirname(__file__), '..', 'assets', 'savoir', 'encyclopedie.json')
json.dump(out, open(chemin, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(len(F), 'fiches,', os.path.getsize(chemin), 'octets')
