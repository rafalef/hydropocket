"""Génère build/web/sw.js : met en cache tous les fichiers de l'appli pour un usage hors ligne."""
import hashlib, json, os, sys

racine = sys.argv[1] if len(sys.argv) > 1 else "build/web"
exclus = ("sw.js", "flutter_service_worker.js", ".map", ".symbols")
fichiers, h = ["./"], hashlib.sha256()
for dossier, _, noms in os.walk(racine):
    for n in sorted(noms):
        chemin = os.path.relpath(os.path.join(dossier, n), racine).replace(os.sep, "/")
        # Le moteur graphique (canvaskit) n'est pas précaché : seule la variante réellement
        # chargée par l'appareil est mise en cache à la première ouverture.
        if chemin.endswith(exclus) or chemin.startswith("canvaskit/"):
            continue
        fichiers.append("./" + chemin)
        with open(os.path.join(racine, chemin), "rb") as f:
            h.update(chemin.encode()); h.update(f.read())
version = h.hexdigest()[:12]
sw = f"""const CACHE = 'hydropocket-{version}';
const FICHIERS = {json.dumps(sorted(fichiers))};
self.addEventListener('install', (e) => {{
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FICHIERS)).then(() => self.skipWaiting()));
}});
self.addEventListener('activate', (e) => {{
  e.waitUntil(caches.keys()
    .then((cles) => Promise.all(cles.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
}});
self.addEventListener('fetch', (e) => {{
  if (e.request.method !== 'GET') return;
  const u = new URL(e.request.url);
  if (u.origin !== location.origin) return;
  e.respondWith(caches.match(e.request, {{ ignoreSearch: true }}).then((r) => r || fetch(e.request).then((rep) => {{
    if (rep.ok && rep.type === 'basic') {{ const copie = rep.clone(); caches.open(CACHE).then((c) => c.put(e.request, copie)); }}
    return rep;
  }}).catch(() => caches.match('./'))));
}});
"""
with open(os.path.join(racine, "sw.js"), "w", encoding="utf-8") as f:
    f.write(sw)
taille = sum(os.path.getsize(os.path.join(racine, p[2:])) for p in fichiers if p != "./")
print(f"sw.js : {len(fichiers)} fichiers en cache, {taille / 1048576:.1f} Mo, version {version}")

for p in sorted((p for p in fichiers if p != "./"), key=lambda p: -os.path.getsize(os.path.join(racine, p[2:])))[:12]:
    print(f"  {os.path.getsize(os.path.join(racine, p[2:])) / 1048576:6.2f} Mo  {p[2:]}")
