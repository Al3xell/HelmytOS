---
id: "HEL-AX27"
title: "Ajouter l'alerte et le widget de planification"
status: "review"
priority: "normal"
created: "2026-12-26T16:13:55.721Z"
updated: "2026-12-26T16:18:04.226Z"
---

Suite de l'application Planification.

Fini quand : un objectif non tenu pendant un délai déclenche une alerte, un écart bref n'en déclenche pas, et un widget d'accueil montre les objectifs et leur écart ; tests du simulateur passés.

<!-- gpc:journal -->
## Journal

<!-- gpc:entry {"at":"2026-12-26T16:13:55.721Z","by":"agent","status":"todo"} -->
### 2026-12-26 16:13 UTC, agent, À faire

<!-- gpc:entry {"at":"2026-12-26T16:17:59.546Z","by":"agent","status":"doing"} -->
### 2026-12-26 16:17 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T16:18:04.226Z","by":"agent","status":"review"} -->
### 2026-12-26 16:18 UTC, agent, À valider

**Fait**

Alerte après une minute d'objectif non tenu, annulée par un retour à la normale, muette quand le total est incomplet, sans doublon entre ordinateurs. Elle ouvre l'application sur l'objet concerné. Widget Planification en trois tailles (petit, moyen, large). Tests du simulateur passés ; jamais essayé en jeu. Le widget n'est pas ajouté aux dispositions fournies.

**À contrôler**

Personnaliser l'accueil, ajouter le widget Planification, puis fixer un objectif trop haut et attendre une minute : l'alerte doit apparaître.
