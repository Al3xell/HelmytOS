# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## État du projet

Phase de cadrage : aucun code Lua, aucune commande de build, de lint ou de test n'existe encore. Mettre ce fichier à jour dès que l'un d'eux apparaît.

- `PRODUCT.md` : vérité produit (utilisateurs, contraintes, principes).
- `docs/PRD.md` : exigences numérotées (SYS, BUR, WID, SUP, CTL, NET, DEV), risques et décisions ouvertes.
- `docs/PLAN.md` : lots, état, critères de fin, règles de branches et de commits. À lire avant de commencer un travail, à tenir à jour après.
- `DESIGN.md` : direction artistique (mosaïque holographique), provisoire jusqu'au premier rendu en jeu. Maquette : `docs/design/bureau.html`.

## Cible d'exécution

FicsitOS est écrit en Lua et tourne dans Satisfactory, sur un ordinateur du mod FicsIt-Networks (référence lue : 1.3.0). Ce n'est pas un environnement Lua standard : bibliothèques `math`, `table`, `string` et une partie de `debug`, plus les API du mod (`computer`, `component`, `event`, `filesystem`, `future`, `classes`, `structs`).

- Documentation : https://docs.ficsit.app/ficsit-networks/latest/index.html
- Source du mod : https://github.com/Panakotta00/FicsIt-Networks (`docs/modules/ROOT/pages/reflection/classes/` pour les signatures exactes). En cas de désaccord avec la documentation, vérifier le code C++.

## Pièges de la plateforme

- Une boucle longue sans appel d'API, ou un dépassement de RAM, fait planter l'ordinateur en jeu.
- GPU T2 : `flush` affiche les dessins en attente puis vide le tampon ; chaque image doit être redessinée en entier. Polices fixes : une normale, une monospace (Fira Code), sans gras ni flou.
- GPU T1 : grille de caractères, 120 × 30 par défaut. Le code accepte 300 × 100, la documentation annonce 150 × 50.
- Les événements souris T1 donnent des cellules (`x`, `y`), ceux du T2 un `Vector2D`.
- Messages entre ordinateurs (`NetworkCard`) : 7 valeurs simples au plus, ni table ni référence. La file garde 1000 signaux, le reste est perdu.

## Architecture prévue (PRD, section 7)

Noyau, puis rendu T1/T2 derrière une interface commune, puis services (usine, alertes, réglages, réseau), puis applications. Une application n'appelle jamais le GPU directement. L'accueil est fait de widgets : un fichier Lua par widget, avec `lire` et `dessiner` séparés, sans accès au GPU (PRD, WID-1 à WID-10).

## Livrables

Tout design et tout rapport est aussi mis dans un artefact Claude, en plus du fichier du dépôt. Mettre à jour l'artefact existant plutôt qu'en créer un autre, et relire l'artefact avant : il a pu être modifié à la main.

- PRD (`docs/PRD.md`) : https://claude.ai/artifact/58BrsphwqXfaX85crRr4yR
- Plan de travail (`docs/PLAN.md`) : https://claude.ai/artifact/8uexWYAPzG5r6gGvAeUpQF
- Design (`DESIGN.md`, `docs/design/`) : https://claude.ai/artifact/2S11v1DsyohXReQqq2Wxd3
