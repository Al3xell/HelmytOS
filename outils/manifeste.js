// Écrit disque/manifeste.txt : version, taille et somme de contrôle de chaque fichier. À lancer avant de publier.
const fs = require('fs'), path = require('path');
const base = path.join(__dirname, '..', 'disque');
function adler(b) { let a = 1, c = 0; for (const o of b) { a = (a + o) % 65521; c = (c + a) % 65521; } return c * 65536 + a; }
function liste(d) { return fs.readdirSync(d, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? liste(path.join(d, e.name)) : [path.join(d, e.name)])); }
const version = /version = "([^"]+)"/.exec(fs.readFileSync(path.join(base, 'lib/systeme.lua'), 'utf8'))[1];
const l = liste(base).filter((p) => p.endsWith('.lua')).map((p) => {
  const b = fs.readFileSync(p);
  if (b.includes(13)) throw new Error('fins de ligne Windows : ' + p);
  return `fichier ${b.length} ${adler(b)} ${path.relative(base, p).replace(/\\/g, '/')}`;
}).sort();
fs.writeFileSync(path.join(base, 'manifeste.txt'), `version ${version}\n${l.join('\n')}\n`);
console.log(`version ${version}, ${l.length} fichiers`);
