// Relie la page au simulateur Lua (pont.lua) : images, souris, clavier, pannes.
{
const $ = (i) => document.getElementById(i);
const NOMS = ['Accueil', 'Fonderie', 'Pétrole'];
const CLE = 'helmytos-simulateur-1';
const toile = $('ecran'), saisie = $('saisie');
let pont, ici = 0, etat = null, image = null, W = 960, H = 600, plante = null;

// Dessin ----------------------------------------------------------------------
function dessiner() {
  if (!image) return;
  const t1 = image.t1, w = t1 ? image.w * 10 : image.w, h = t1 ? image.h * 20 : image.h;
  const k = Math.min(3, Math.max(1, (toile.clientWidth / w) * (devicePixelRatio || 1)));
  if (toile.width !== Math.round(w * k) || toile.height !== Math.round(h * k)) { toile.width = Math.round(w * k); toile.height = Math.round(h * k); }
  W = w; H = h;
  const c = toile.getContext('2d');
  c.setTransform(k, 0, 0, k, 0, 0);
  c.textBaseline = 'alphabetic';
  // Chaque caractère est posé dans sa cellule : même alignement que dans le jeu.
  const ecrire = (x, y, s, av, coul) => { c.fillStyle = coul; let i = 0; for (const l of s) { if (l !== ' ') c.fillText(l, x + i * av, y); i++; } };
  if (t1) {
    c.font = '16px "Fira Code", Consolas, monospace';
    for (const [x, y, s, , f] of image.o) { c.fillStyle = f; c.fillRect(x * 10, y * 20, [...s].length * 10 + 0.5, 20.5); }
    for (const [x, y, s, a] of image.o) {
      let i = 0;
      for (const l of s) {
        const X = (x + i++) * 10, Y = y * 20;
        c.fillStyle = a;
        if (l === '█') c.fillRect(X, Y, 10.5, 20);
        else if (l === '─') c.fillRect(X, Y + 9.5, 10.5, 1.5);
        else if (l === '│') c.fillRect(X + 4.5, Y, 1.5, 20.5);
        else if (l !== ' ') c.fillText(l, X, Y + 15);
      }
    }
    return;
  }
  for (const o of image.o) {
    if (o[0] === 0) { c.fillStyle = o[5]; c.fillRect(o[1], o[2], o[3], o[4]); }
    else if (o[0] === 1) {
      const p = o[3];
      c.beginPath(); c.moveTo(p[0], p[1]);
      for (let i = 2; i < p.length; i += 2) c.lineTo(p[i], p[i + 1]);
      c.strokeStyle = o[2]; c.lineWidth = o[1]; c.stroke();
    } else { c.font = o[4] + 'px "Fira Code", Consolas, monospace'; ecrire(o[1], o[2] + o[4] * 0.923, o[3], o[6], o[5]); }
  }
}

// Panneaux --------------------------------------------------------------------
const agir = (nom, x = 0, y = 0) => { try { pont.agir(ici + 1, nom, x, y); } catch (e) { erreur(e); } montrer(); };
const bouton = (texte, f, o = {}) => {
  const b = document.createElement('button');
  b.textContent = texte; b.onclick = f;
  if (o.id) b.id = o.id;
  if (o.presse !== undefined) b.setAttribute('aria-pressed', o.presse);
  return b;
};
// Ne reconstruit un panneau que si son contenu change, pour garder le focus et les clics.
const vus = {};
function remplir(id, sig, f) { sig = JSON.stringify(sig); if (vus[id] === sig) return; vus[id] = sig; const a = document.activeElement?.id; $(id).replaceChildren(...f()); if (a && $(a) !== document.activeElement) $(a)?.focus({ preventScroll: true }); }

const alt = (code) => () => { pont.touche(ici + 1, code, 16); saisie.focus({ preventScroll: true }); };
$('raccourcis').append(...[['Menu', 68], ['Terminal', 84], ['Fermer la fenêtre', 81], ['Fenêtre suivante', 39], ['Agrandir', 70]].map(([n, c]) => bouton(n, alt(c))),
  bouton('Page en plein écran', () => $('boitier').requestFullscreen?.().then(() => saisie.focus()).catch(() => {})));

const ESSAIS = [
  ['Personnaliser l\'accueil', 'Menu, puis Personnaliser. Ajoutez Stock, choisissez un objet, enregistrez.', 'Ouvrir', () => { voir(0); ouvrir('personnaliser'); }],
  ['Trouver une panne', 'Une machine de l\'Accueil est arrêtée. Cherchez laquelle et pourquoi, puis débloquez sa sortie plus bas.', 'Voir l\'usine', () => { voir(0); ouvrir('usine'); }],
  ['Faire sauter le fusible', 'Baissez la capacité électrique, puis réarmez depuis Énergie.', 'Provoquer', () => { voir(0); capacite(10); ouvrir('energie'); }],
  ['Associer un ordinateur', 'Demandez Pétrole depuis l\'Accueil, puis changez d\'écran pour accepter.', 'Ouvrir', () => { voir(0); ouvrir('reseau'); }],
  ['Perdre un ordinateur', 'Éteignez Fonderie : l\'Accueil le signale en 20 secondes environ.', 'Éteindre Fonderie', () => { voir(1); agir('eteindre'); voir(0); ouvrir('reseau'); }],
  ['Lancer un script', 'Le fichier bonjour.lua est dans /home. Modifiez-le dans l\'éditeur, F5 le lance.', 'Ouvrir', () => { voir(0); ouvrir('editeur', '/home/bonjour.lua'); }],
  ['Mettre à jour', 'Une version 0.2.0 fictive s\'installe. Coupez le courant pendant l\'opération pour voir le retour arrière.', 'Lancer maj', () => { voir(0); agir('publier', 0); ouvrir('terminal', '', 'maj'); }],
  ['Mise à jour cassée', 'Cette 0.2.0 ne démarre pas : l\'ancienne version doit revenir seule.', 'Lancer maj', () => { voir(0); agir('publier', 1); ouvrir('terminal', '', 'maj'); }],
];
$('essais').append(...ESSAIS.map(([t, d, b, f]) => {
  const l = document.createElement('li'), g = document.createElement('div'), s = document.createElement('p');
  l.style.marginBottom = '14px'; g.textContent = t; g.style.fontWeight = 600; s.textContent = d; s.className = 'aide'; s.style.margin = '2px 0 6px';
  l.append(g, s, bouton(b, () => { f(); $('boitier').scrollIntoView({ block: 'nearest' }); saisie.focus({ preventScroll: true }); }));
  return l;
}));

function ouvrir(nom, chemin = '', commande = '') { if (!etat?.actif) agir('allumer'); pont.ouvrir(ici + 1, nom, chemin, commande); }
function capacite(v) { $('capacite').value = v; agir('capacite', +v); }
function voir(i) {
  ici = i; image = null;
  taille(); montrer(true);
  $('capacite').value = etat.cap; $('memoire').value = 0; agir('memoire', 0);
}
function montrer(force) {
  if (!pont) return;
  etat = JSON.parse(pont.etat(ici + 1));
  const s = pont.image(ici + 1, !!force);
  if (s) { image = JSON.parse(s); dessiner(); }
  remplir('postes', [ici, etat.allumes], () => NOMS.map((n, i) => { const b = bouton(n + (etat.allumes[i] ? '' : ' (éteint)'), () => voir(i), { id: 'poste' + i }); b.setAttribute('role', 'tab'); b.setAttribute('aria-selected', i === ici); return b; }));
  $('voile').hidden = etat.actif; $('rallumer').hidden = false;
  $('message').textContent = etat.fige ? 'Ordinateur figé par une boucle sans fin. En jeu, il faut aussi l\'éteindre.' : etat.erreur || 'Ordinateur éteint';
  $('titreUsine').textContent = 'Usine de ' + NOMS[ici];
  $('vCapacite').textContent = `${Math.round(etat.conso)} sur ${etat.cap} MW${etat.fusible ? ', fusible sauté' : ''}`;
  $('vMemoire').textContent = Math.round(etat.mem * 100) + ' %';
  remplir('commandes', [etat.arrivee, etat.source, ici], () => [
    bouton(etat.arrivee ? 'Couper : ' + etat.source : 'Rétablir : ' + etat.source, () => agir('arrivee'), { id: 'arrivee' }),
    bouton('Faire sauter le fusible', () => agir('fusible'), { id: 'fusible' }),
    bouton('Remettre l\'usine à neuf', () => { agir('neuve'); $('capacite').value = etat.cap; }, { id: 'neuve' })]);
  remplir('ordinateur', [etat.actif, etat.gpu, etat.perte, ici], () => [
    bouton(etat.actif ? 'Couper le courant' : 'Allumer', () => agir(etat.actif ? 'eteindre' : 'allumer'), { id: 'courant' }),
    ...['T2', 'T1'].map((g) => bouton('GPU ' + g, () => { if (etat.gpu !== g) agir('gpu', g); }, { id: 'gpu' + g, presse: etat.gpu === g })),
    bouton('Perdre 30 % des messages', () => agir('pertes', etat.perte ? 0 : 0.3), { id: 'pertes', presse: etat.perte }),
    bouton('Tout effacer', effacer, { id: 'effacer' })]);
  remplir('machines', [ici, etat.m.map((m) => ({ ...m, prod: Math.round(m.prod * 20) }))], () => etat.m.map((m, k) => {
    const d = document.createElement('div'), n = document.createElement('span'), p = document.createElement('span'), r = document.createElement('div'), t = document.createElement('small');
    d.className = 'ligne'; r.className = 'rang';
    n.textContent = m.nom; t.textContent = m.recette;
    p.textContent = m.detruit ? 'démolie' : m.veille ? 'en veille' : Math.round(m.prod * 20) * 5 + ' %';
    if (!m.detruit && !m.veille && m.prod < 0.8) p.className = 'mal';
    d.append(n, p, t);
    if (!m.detruit) {
      r.append(bouton(m.coupee ? 'Rendre l\'entrée' : 'Couper l\'entrée', () => agir('entree', k + 1), { id: 'e' + k }), bouton(m.bloquee ? 'Débloquer la sortie' : 'Bloquer la sortie', () => agir('sortie', k + 1), { id: 's' + k }), bouton('Démolir', () => agir('demolir', k + 1), { id: 'd' + k }));
      d.append(r);
    }
    return d;
  }));
}
$('capacite').oninput = (e) => agir('capacite', +e.target.value);
$('memoire').oninput = (e) => agir('memoire', e.target.value / 100);
$('rallumer').onclick = () => { if (plante) location.reload(); else { agir('allumer'); saisie.focus({ preventScroll: true }); } };
let confirme = 0;
function effacer(e) {
  if (Date.now() - confirme > 4000) { confirme = Date.now(); e.target.textContent = 'Cliquez encore : fichiers et réglages perdus'; setTimeout(() => { vus.ordinateur = ''; }, 4000); return; }
  sauver = () => {};
  try { localStorage.removeItem(CLE); } catch {}
  location.reload();
}

function taille() {
  const v = $('taille').value;
  let w, h;
  if (v === 'auto') { w = Math.max(700, Math.min(1920, Math.round(toile.clientWidth))); h = Math.round(w * 0.625); }
  else [w, h] = v.split('x').map(Number);
  toile.style.aspectRatio = etat?.gpu === 'T1' ? '2' : w + '/' + h;
  if (pont) pont.agir(ici + 1, 'taille', w, h);
}
$('taille').onchange = taille;
let minuteur;
const ro = new ResizeObserver(() => { dessiner(); clearTimeout(minuteur); minuteur = setTimeout(taille, 250); });
ro.observe(toile);

// Souris et clavier -----------------------------------------------------------
const ou = (e) => { const r = toile.getBoundingClientRect(); return [(e.clientX - r.left) * W / r.width, (e.clientY - r.top) * H / r.height]; };
toile.onpointerdown = (e) => { e.preventDefault(); toile.setPointerCapture(e.pointerId); saisie.focus({ preventScroll: true }); pont?.souris(ici + 1, 'OnMouseDown', ...ou(e), 0); };
toile.onpointerup = (e) => pont?.souris(ici + 1, 'OnMouseUp', ...ou(e), 0);
let roue = 0;
toile.addEventListener('wheel', (e) => {
  if (document.activeElement !== saisie) return;
  e.preventDefault();
  roue += e.deltaMode ? e.deltaY * 30 : e.deltaY;
  if (Math.abs(roue) >= 40) { pont?.souris(ici + 1, 'OnMouseWheel', ...ou(e), roue > 0 ? -1 : 1); roue = 0; }
}, { passive: false });
const mods = (e) => (e.ctrlKey || e.metaKey ? 4 : 0) + (e.shiftKey ? 8 : 0) + (e.altKey ? 16 : 0);
const chiffre = (e) => /^(Digit|Numpad)(\d)$/.exec(e.code)?.[2];
saisie.onkeydown = (e) => {
  if (e.key === 'Escape') { if (!document.fullscreenElement) saisie.blur(); return; }
  if (e.isComposing || e.keyCode === 229 || !pont) return;
  const m = mods(e), gr = e.getModifierState('AltGraph');
  if ((e.ctrlKey || e.metaKey) && !e.altKey && e.key.toLowerCase() === 'v') return;
  // Sur un clavier français, Alt+1 donne la touche « & » : on prend la place de la touche.
  const code = m & 16 && !gr && chiffre(e) ? 48 + +chiffre(e) : e.keyCode;
  pont.touche(ici + 1, code, m);
  if (gr || !(m & 20) && e.key.length === 1 || e.key === 'Dead') return;
  e.preventDefault();
};
const envoyer = () => {
  const t = saisie.value; saisie.value = '';
  for (const c of t.replace(/\r/g, '')) c === '\n' ? pont?.touche(ici + 1, 13, 0) : pont?.texte(ici + 1, c, 0);
};
saisie.oninput = (e) => { if (!e.isComposing) envoyer(); };
saisie.addEventListener('compositionend', () => setTimeout(envoyer));

// Marche ----------------------------------------------------------------------
function erreur(e) { plante = e; console.error(e); $('voile').hidden = false; $('rallumer').hidden = false; $('rallumer').textContent = 'Recharger'; $('message').textContent = 'Le simulateur s\'est arrêté : ' + (e?.message || e); }
let sauver = () => { try { localStorage.setItem(CLE, JSON.stringify([1, 2, 3].map((i) => pont.fichiers(i)))); } catch {} };
let avant = 0, dernier = 0, garde = 0;
function boucle(t) {
  if (plante) return;
  try {
    if (t - dernier >= 50) {
      pont.avancer(Math.min(0.25, (t - dernier) / 1000)); dernier = t;
      const s = pont.image(ici + 1, false);
      if (s) { const g = image?.t1; image = JSON.parse(s); if (g !== image.t1) toile.style.aspectRatio = image.t1 ? '2' : image.w + '/' + image.h; dessiner(); }
      if (t - avant > 400) { avant = t; montrer(); }
      if (t - garde > 5000) { garde = t; sauver(); }
    }
  } catch (e) { return erreur(e); }
  requestAnimationFrame(boucle);
}
(async () => {
  try {
    let sauves = [];
    try { sauves = JSON.parse(localStorage.getItem(CLE)) || []; } catch {}
    const octets = Uint8Array.from(atob(LUA_WASM), (c) => c.charCodeAt(0));
    const vrai = window.fetch;
    window.fetch = (u, o) => (String(u).includes('glue.wasm') ? Promise.resolve(new Response(octets, { headers: { 'Content-Type': 'application/wasm' } })) : vrai(u, o));
    const lua = await new wasmoon.LuaFactory('glue.wasm').createEngine();
    window.fetch = vrai;
    lua.global.set('_lire', (q, n) => OS[q][n]);
    lua.global.set('_noms', () => Object.keys(OS.disque).join('\n'));
    lua.global.set('_sauve', (i) => sauves[i - 1] || '');
    lua.global.set('_utc', -new Date().getTimezoneOffset() / 60);
    lua.global.set('_epoque', Math.floor(Date.now() / 1000));
    await lua.doString(`
      DISQUE = {}
      for n in _noms():gmatch("[^\\n]+") do DISQUE[n] = _lire("disque", n) end
      EEPROM, EXEMPLE = _lire("autres", "eeprom"), _lire("autres", "exemple")
      Sim = assert(load(_lire("autres", "sim"), "=sim.lua"))()
      local P = assert(load(_lire("autres", "pont"), "=pont.lua"))()
      P.demarrer({ _sauve(1), _sauve(2), _sauve(3) }, _utc, _epoque)
      for k, f in pairs(P) do if type(f) == "function" then _G["pont_" .. k] = f end end`);
    pont = {};
    for (const k of ['avancer', 'image', 'etat', 'agir', 'touche', 'texte', 'souris', 'fichiers', 'ouvrir']) pont[k] = lua.global.get('pont_' + k);
    for (let i = 0; i < 10; i++) pont.avancer(0.2);
    voir(0);
    document.fonts?.load('16px "Fira Code"').then(dessiner).catch(() => {});
    dernier = performance.now();
    requestAnimationFrame(boucle);
    addEventListener('pagehide', () => sauver());
  } catch (e) { erreur(e); }
})();
}
