---
id: "HEL-24Z8"
title: "Reprendre l'ancien suivi dans les tickets"
status: "done"
priority: "high"
created: "2026-12-26T15:21:52.166Z"
updated: "2026-12-26T15:59:15.919Z"
---

Le projet tenait son suivi dans `docs/PLAN.md`. Les tickets le remplacent.

1. Créer un ticket par travail restant. Ne pas en créer pour ce qui est déjà fait.
2. Dans ces documents, retirer les états d'avancement et renvoyer vers les tickets. Garder le contenu durable : exigences, critères, choix, conception.
3. Dans CLAUDE.md, AGENTS.md et les agents du projet, corriger les phrases qui demandent de tenir l'ancien suivi à jour. Ne rien changer d'autre.
4. Si un artefact reprend l'ancien suivi, le signaler dans le compte rendu.

<!-- gpc:journal -->
## Journal

<!-- gpc:entry {"at":"2026-12-26T15:21:52.166Z","by":"human","status":"todo"} -->
### 2026-12-26 15:21 UTC, utilisateur, À faire

<!-- gpc:entry {"at":"2026-12-26T15:41:01.515Z","by":"agent","status":"doing"} -->
### 2026-12-26 15:41 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T15:41:52.389Z","by":"agent","status":"review"} -->
### 2026-12-26 15:41 UTC, agent, À valider

**Fait**

Huit tickets créés pour le travail restant : HEL-QYEK, HEL-R7W3, HEL-CJPP, HEL-4S98, HEL-VKM4, HEL-5FZ6, HEL-E89V, HEL-BHPW.
docs/PLAN.md : états, cases à cocher et décisions à prendre retirés, renvoi vers les tickets ; lots, critères de fin et règles gardés. docs/ESSAIS_EN_JEU.md : cases à cocher retirées. CLAUDE.md : seule la ligne sur docs/PLAN.md est corrigée. Pas d'AGENTS.md ni d'agents dans le projet.
Artefact « Plan de travail FicsitOS » (https://claude.ai/artifact/8uexWYAPzG5r6gGvAeUpQF) : il contient encore l'ancien suivi (état, cases, décisions). Signalé, non modifié.
Différences relues. Tests du simulateur passés avant ces changements, non relancés : aucun code modifié. Rien n'est commité.

**À contrôler**

Relire les huit tickets et le nouveau docs/PLAN.md. Dire si l'artefact du plan doit être aligné.

<!-- gpc:entry {"at":"2026-12-26T15:49:22.355Z","by":"agent","status":"doing"} -->
### 2026-12-26 15:49 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-26T15:49:22.452Z","by":"agent","status":null} -->
### 2026-12-26 15:49 UTC, agent

Réponse de l'utilisateur : ne conserver que les tickets pour suivre le projet. Suite : retirer docs/PLAN.md, déplacer ses règles de travail dans CLAUDE.md, corriger les liens.

<!-- gpc:entry {"at":"2026-12-26T15:49:51.334Z","by":"agent","status":"review"} -->
### 2026-12-26 15:49 UTC, agent, À valider

**Fait**

À la demande de l'utilisateur, les tickets sont le seul suivi. docs/PLAN.md est supprimé (récupérable dans Git). Ses critères de fin sont dans les tickets de validation, ses règles de branches et de commits dans CLAUDE.md, la liste d'après v1 est déjà dans le PRD (priorité P1). État d'avancement et liens vers le plan retirés de CLAUDE.md et README.md. Tests du simulateur relancés : tous passent. Rien n'est commité.
L'artefact du plan (https://claude.ai/artifact/8uexWYAPzG5r6gGvAeUpQF) existe encore, sa suppression attend l'accord de l'utilisateur.

**À contrôler**

Vérifier que les tickets apparaissent dans l'application de gestion de projets, et décider de la suppression de l'artefact du plan.

<!-- gpc:entry {"at":"2026-12-26T15:57:36.361Z","by":"human","status":"done"} -->
### 2026-12-26 15:57 UTC, utilisateur, Terminé

<!-- gpc:entry {"at":"2026-12-26T15:59:15.919Z","by":"agent","status":null} -->
### 2026-12-26 15:59 UTC, agent

L'artefact du plan de travail est supprimé, avec l'accord de l'utilisateur.
