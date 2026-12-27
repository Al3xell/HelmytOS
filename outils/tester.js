// Lance les tests de HelmytOS hors du jeu : node tester.js [filtre sur le nom du test]
// Chaque fichier de tests/ tourne dans son propre processus, en parallèle.
const fs = require('fs'), path = require('path');
const { LuaFactory } = require('wasmoon');
const racine = path.join(__dirname, '..');
const sortie = path.join(__dirname, 'sortie');
function parcourir(d, r = []) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    e.isDirectory() ? parcourir(p, r) : r.push(p);
  }
  return r;
}
const enfant = process.env.HELMYTOS_FICHIER;
if (!enfant) {
  const { spawn } = require('child_process');
  const fichiers = fs.readdirSync(path.join(racine, 'tests')).filter((f) => /^\d.*\.lua$/.test(f)).sort();
  Promise.all(fichiers.map((f) => new Promise((fin) => {
    let s = '';
    const p = spawn(process.execPath, [__filename, ...process.argv.slice(2)], { env: { ...process.env, HELMYTOS_FICHIER: f } });
    p.stdout.on('data', (d) => (s += d)); p.stderr.on('data', (d) => (s += d));
    p.on('close', (code) => { console.log('--- ' + f + '\n' + s.trimEnd()); fin(code); });
  }))).then((codes) => { const n = codes.filter(Boolean).length; console.log(n ? n + ' fichier(s) en échec' : 'Tout est bon'); process.exit(n ? 1 : 0); });
} else (async () => {
  const lua = await new LuaFactory().createEngine();
  const disque = {};
  for (const p of parcourir(path.join(racine, 'disque'))) disque['/' + path.relative(path.join(racine, 'disque'), p).replace(/\\/g, '/')] = fs.readFileSync(p, 'utf8');
  const autres = {};
  for (const d of ['eeprom', 'tests', 'docs', 'simulateur']) for (const p of parcourir(path.join(racine, d)).filter((q) => /\.(lua|md)$/.test(q))) autres[path.relative(racine, p).replace(/\\/g, '/')] = fs.readFileSync(p, 'utf8');
  lua.global.set('_js_noms', (q) => Object.keys(q === 'disque' ? disque : autres).join('\n'));
  lua.global.set('_js_lire', (q, n) => (q === 'disque' ? disque : autres)[n]);
  lua.global.set('_js_ecrire', (n, t) => { fs.mkdirSync(sortie, { recursive: true }); fs.writeFileSync(path.join(sortie, n), t); });
  lua.global.set('FICHIER', enfant);
  lua.global.set('FILTRE', process.argv[2] || '');
  const echecs = await lua.doString(`
    local function tout(q) local r = {} for n in _js_noms(q):gmatch("[^\\n]+") do r[n] = _js_lire(q, n) end return r end
    DISQUE, SOURCES = tout("disque"), tout("autres")
    ECRIRE = _js_ecrire
    local function charge(n) return assert(load(SOURCES[n], "=" .. n)) end
    Sim = charge("tests/sim.lua")()
    return charge("tests/tests.lua")()
  `);
  process.exit(echecs ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
