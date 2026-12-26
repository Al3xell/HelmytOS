// Assemble la page du simulateur interactif dans outils/sortie/simulateur (à ouvrir dans un navigateur).
const fs = require('fs'), path = require('path');
const racine = path.join(__dirname, '..'), but = path.join(__dirname, 'sortie', 'simulateur'), lire = (p) => fs.readFileSync(path.join(racine, p), 'utf8');
fs.mkdirSync(but, { recursive: true });
const disque = {};
(function voir(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) voir(p); else disque['/' + path.relative(path.join(racine, 'disque'), p).replace(/\\/g, '/')] = fs.readFileSync(p, 'utf8'); } })(path.join(racine, 'disque'));
const autres = { eeprom: lire('eeprom/ficsitos.lua'), sim: lire('tests/sim.lua'), pont: lire('simulateur/pont.lua'), exemple: lire('docs/exemples/rotors.lua') };
fs.writeFileSync(path.join(but, 'os.js'), '// Produit par outils/simulateur.js : ne pas modifier ici.\nconst OS = ' + JSON.stringify({ disque, autres }, null, 1) + ';\n');
const w = path.join(__dirname, 'node_modules/wasmoon/dist');
fs.writeFileSync(path.join(but, 'lua.js'), '// wasmoon 1.16.0 (Lua 5.4 en WebAssembly, licence MIT)\nconst LUA_WASM = "' + fs.readFileSync(path.join(w, 'glue.wasm')).toString('base64') + '";\n' + fs.readFileSync(path.join(w, 'index.js'), 'utf8').replace(/\n\/\/# sourceMappingURL.*/, ''));
for (const f of ['index.html', 'app.js']) fs.copyFileSync(path.join(racine, 'simulateur', f), path.join(but, f));
console.log(path.join(but, 'index.html'));
