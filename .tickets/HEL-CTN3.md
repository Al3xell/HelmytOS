---
id: "HEL-CTN3"
title: "Créer l'application Planification de production"
status: "review"
priority: "high"
created: "2026-12-26T16:13:55.631Z"
updated: "2026-12-26T16:17:59.446Z"
---

Objectif par objet, en unités par minute, pour toute l'usine, comparé en direct à la production de tous les ordinateurs associés. Décisions de l'utilisateur : objectifs partagés (la dernière modification l'emporte), « suffisant » jugé sur le net après consommation interne, brut affiché à côté.

Fini quand : toutes les entrées et sorties des recettes sont comptées ; l'application affiche objectif, produit, consommé, net, écart et cause du manque ; un ordinateur muet rend le total incomplet ; les objectifs se propagent entre ordinateurs associés ; PRD.md contient les exigences ; les tests du simulateur passent.

<!-- gpc:journal -->
## Journal

<!-- gpc:entry {"at":"2026-12-26T16:13:55.631Z","by":"agent","status":"todo"} -->
### 2026-12-26 16:13 UTC, agent, À faire

<!-- gpc:entry {"at":"2026-12-26T16:14:26.178Z","by":"agent","status":"doing"} -->
### 2026-12-26 16:14 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T16:17:59.446Z","by":"agent","status":"review"} -->
### 2026-12-26 16:17 UTC, agent, À valider

**Fait**

Application Planification : objectifs par objet, produit, consommé, net, écart, capacité et cause du manque (machines ralenties, en veille, trop peu nombreuses, absentes). Toutes les entrées et sorties des recettes sont comptées. Objectifs partagés entre ordinateurs associés, retrait compris ; total marqué incomplet si un ordinateur est muet. Exigences PLA-1 à PLA-6 dans PRD.md. Tous les tests du simulateur passent, dont 8 nouveaux. Jamais essayé en jeu. Limite : le minerai des foreuses n'est pas compté (pas de recette).

**À contrôler**

Dans le simulateur ou en jeu : Menu, Planification, ajouter un objectif et vérifier que le net, l'écart et la cause affichés sont justes.
