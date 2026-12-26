# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## État du projet

Version 0.1.0. L'avancement est suivi uniquement dans les tickets (`.tickets/`). Ne pas présenter un test du simulateur comme une validation en jeu.

## Commandes

Dans `outils/` (après `npm install`) :

- `node tester.js` : tous les tests ; `node tester.js "réseau"` : ceux dont le nom contient ce texte.
- `sh capturer.sh` : convertit en PNG les images produites par les tests (`outils/sortie/`).
- `node simulateur.js` : assemble le simulateur interactif (`simulateur/`) dans `outils/sortie/simulateur/index.html`. À relancer après un changement dans `disque/`, `eeprom/` ou `tests/sim.lua`.
- `node manifeste.js` : à relancer après toute modification dans `disque/`, sinon un test échoue.

- `PRODUCT.md` : vérité produit (utilisateurs, contraintes, principes).
- `PRD.md` : exigences numérotées (SYS, BUR, WID, SUP, PLA, CTL, NET, DEV), risques et décisions ouvertes.
- `docs/ESSAIS_EN_JEU.md` : points à contrôler en jeu, cités par les tickets.
- `DESIGN.md` : direction artistique (mosaïque holographique), provisoire jusqu'au premier rendu en jeu. Maquette : `docs/design/bureau.html`.

## Cible d'exécution

FicsitOS est écrit en Lua et tourne dans Satisfactory, sur un ordinateur du mod FicsIt-Networks (référence lue : 1.3.0). Ce n'est pas un environnement Lua standard : bibliothèques `math`, `table`, `string` et une partie de `debug`, plus les API du mod (`computer`, `component`, `event`, `filesystem`, `future`, `classes`, `structs`).

- Documentation : https://docs.ficsit.app/ficsit-networks/latest/index.html
- Source du mod : https://github.com/Panakotta00/FicsIt-Networks (`docs/modules/ROOT/pages/reflection/classes/` pour les signatures exactes). En cas de désaccord avec la documentation, vérifier le code C++.

## Pièges de la plateforme

- Une boucle sans fin fige l'ordinateur ; un dépassement de RAM le fait planter.
- Un `Future` n'avance que si on appelle `poll()` ; `canGet()` ne fait que lire l'état.
- `event.pull` seulement dans la boucle principale (`systeme.lua`) ; ailleurs, `noyau.dormir`.
- La classe `Factory` couvre aussi pompes, gares et générateurs.
- GPU T2 : `flush` affiche les dessins en attente puis vide le tampon ; chaque image doit être redessinée en entier. Polices fixes : une normale, une monospace (Fira Code), sans gras ni flou.
- GPU T1 : grille de caractères, 120 × 30 par défaut. Le code accepte 300 × 100, la documentation annonce 150 × 50.
- Les événements souris T1 donnent des cellules (`x`, `y`), ceux du T2 un `Vector2D`.
- Messages entre ordinateurs (`NetworkCard`) : 7 valeurs simples au plus, ni table ni référence. La file garde 1000 signaux, le reste est perdu.

## Architecture

- `eeprom/ficsitos.lua` monte le disque, installe ou restaure une version, puis lance `disque/boot/init.lua`, qui fournit `require` et `charger`.
- `lib/systeme.lua` assemble tout (globale `systeme`) et contient la boucle principale. `lib/noyau.lua` : processus, coroutines, isolation des erreurs.
- Rendu : les applications remplissent une `surface` (ordres en cellules de texte) ; `ecran_t1.lua` et `ecran_t2.lua` exécutent ces ordres. Une application n'appelle jamais le GPU.
- `lib/usine.lua` lit et commande ; `lib/vue.lua` donne la même interface pour un relevé local, distant ou global ; `lib/reseau.lua` échange les relevés, relus par `donnees.lire` (jamais `load` sur un contenu reçu).
- `lib/plan.lua` : objectifs de production, comparés aux débits de `vue.flux()` et fusionnés entre ordinateurs associés.
- `lib/bureau.lua` : fenêtres, dialogues, entrées. `lib/widgets.lua` : grille et dispositions.
- Textes : `L("français")`, traduits dans `usr/langues/en.lua` (un test signale les oublis).
- `tests/sim.lua` imite l'API du mod de façon stricte. Toute nouvelle méthode du mod s'y ajoute après lecture de son code C++. L'accueil est fait de widgets : un fichier Lua par widget, avec `lire` et `dessiner` séparés, sans accès au GPU (PRD, WID-1 à WID-10).

## Branches et commits

- `main` reste stable : une branche n'y est fusionnée qu'après validation en jeu par l'utilisateur.
- Un commit porte sur un seul sujet, avec un message en français.

## Livrables

Seuls les maquettes et les documents de design sont aussi mis dans un artefact Claude, en plus du fichier du dépôt. Le PRD, les rapports et le suivi restent dans le dépôt. Mettre à jour l'artefact existant plutôt qu'en créer un autre, et relire l'artefact avant : il a pu être modifié à la main.

- Design (`DESIGN.md`, `docs/design/`) : https://claude.ai/artifact/2S11v1DsyohXReQqq2Wxd3
