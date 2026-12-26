---
id: "HEL-NR2Y"
title: "Déplacer le PRD à la racine et réserver les artefacts au design"
status: "done"
priority: "normal"
created: "2026-12-26T15:51:57.558Z"
updated: "2026-12-26T16:04:53.596Z"
---

Demande de l'utilisateur : les artefacts ne contiennent que les maquettes et documents de design ; le PRD est le fichier `PRD.md` à la racine.

Fini quand : `PRD.md` est à la racine, tous les liens suivent, la règle des livrables de CLAUDE.md est corrigée, et les artefacts hors design sont supprimés avec l'accord de l'utilisateur.

<!-- gpc:journal -->
## Journal

<!-- gpc:entry {"at":"2026-12-26T15:51:57.558Z","by":"agent","status":"todo"} -->
### 2026-12-26 15:51 UTC, agent, À faire

<!-- gpc:entry {"at":"2026-12-26T15:52:09.378Z","by":"agent","status":"doing"} -->
### 2026-12-26 15:52 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T15:52:31.035Z","by":"agent","status":"blocked"} -->
### 2026-12-26 15:52 UTC, agent, Bloqué

Fait : PRD.md est à la racine, les liens, la règle des livrables de CLAUDE.md et README.md suivent, les tests du simulateur passent ; rien n'est commité. Question : supprimer définitivement les artefacts « Plan de travail FicsitOS » et « PRD FicsitOS » ? Et garder l'artefact « Simulateur FicsitOS » (gardé par défaut) ou le supprimer aussi ?

<!-- gpc:entry {"at":"2026-12-26T15:59:12.178Z","by":"agent","status":"doing"} -->
### 2026-12-26 15:59 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T15:59:15.817Z","by":"agent","status":"review"} -->
### 2026-12-26 15:59 UTC, agent, À valider

**Fait**

PRD.md est à la racine, liens et règle des livrables corrigés. Réponse de l'utilisateur : garder juste le design. Les artefacts « Plan de travail FicsitOS », « PRD FicsitOS » et « Simulateur FicsitOS » sont supprimés ; il reste « Design FicsitOS ». Le simulateur reste dans le dépôt (node simulateur.js). Tests du simulateur passés après le déplacement du PRD.

**À contrôler**

Ouvrir PRD.md à la racine et vérifier que seul l'artefact de design reste pour ce projet.

<!-- gpc:entry {"at":"2026-12-26T16:04:53.596Z","by":"human","status":"done"} -->
### 2026-12-26 16:04 UTC, utilisateur, Terminé
