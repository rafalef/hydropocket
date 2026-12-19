// HydroPocket — accès réservé : toute page demande le mot de passe (une fois par appareil).
// Le mot de passe est un secret Cloudflare Pages (HP_MOT_DE_PASSE), jamais écrit dans le code.

const PUBLICS = ['/manifest.json', '/favicon.png', '/icons/'];

async function empreinte(texte) {
  const h = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(texte));
  return [...new Uint8Array(h)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function pageConnexion(erreur) {
  const message = erreur ? '<p class="err">Mot de passe incorrect.</p>' : '';
  return new Response(`<!doctype html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="robots" content="noindex, nofollow"><meta name="theme-color" content="#081423">
<title>HydroPocket</title>
<style>
body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#081423;color:#E6F1FF;font-family:-apple-system,system-ui,sans-serif}
form{width:min(340px,88vw);display:flex;flex-direction:column;gap:14px}
h1{margin:0 0 6px;font-size:28px}
p{margin:0;color:#94A9C4;font-size:15px}
label{font-size:14px;color:#C9D8EA}
input{height:50px;border-radius:12px;border:1px solid #2A4C78;background:#0F2138;color:#E6F1FF;font-size:17px;padding:0 14px}
button{height:52px;border:0;border-radius:12px;background:#2DE2E6;color:#04202A;font-size:17px;font-weight:700}
.err{color:#FCA5A5}
</style></head><body>
<form method="post" action="/__connexion">
<h1>HydroPocket</h1><p>Accès personnel.</p>${message}
<label for="mdp">Mot de passe</label>
<input id="mdp" name="mdp" type="password" autocomplete="current-password" required autofocus>
<button type="submit">Entrer</button>
</form></body></html>`, {
    status: 401,
    headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'x-robots-tag': 'noindex, nofollow' },
  });
}

export async function onRequest({ request, env, next }) {
  const mdp = env.HP_MOT_DE_PASSE;
  if (!mdp) return new Response('Configuration incomplète.', { status: 503 });
  const url = new URL(request.url);

  if (PUBLICS.some((p) => url.pathname === p || (p.endsWith('/') && url.pathname.startsWith(p)))) {
    return next();
  }

  const jeton = await empreinte('hydropocket|' + mdp);
  const cookies = (request.headers.get('Cookie') || '').split(/;\s*/);
  if (cookies.includes('hp=' + jeton)) {
    const reponse = await next();
    const r = new Response(reponse.body, reponse);
    r.headers.set('x-robots-tag', 'noindex, nofollow');
    return r;
  }

  if (request.method === 'POST' && url.pathname === '/__connexion') {
    const formulaire = await request.formData();
    if (formulaire.get('mdp') === mdp) {
      return new Response(null, {
        status: 303,
        headers: {
          Location: '/',
          'Set-Cookie': `hp=${jeton}; Path=/; Max-Age=31536000; Secure; HttpOnly; SameSite=Lax`,
        },
      });
    }
    await new Promise((r) => setTimeout(r, 1500)); // freine les essais répétés
    return pageConnexion(true);
  }
  return pageConnexion(false);
}
