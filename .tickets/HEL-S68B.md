---
id: "HEL-S68B"
title: "Renommer FicsitOS en HelmytOS"
status: "review"
priority: "high"
created: "2026-12-27T10:30:23.633Z"
updated: "2026-12-27T10:32:56.028Z"
---

Décision de l'utilisateur du 2026-12-27 : FicsIt-OS existe déjà (projet de Panakotta00) et FICSIT appartient à l'univers de Satisfactory. Nouveau nom : HelmytOS, toujours sous cette forme complète.

Fini quand : le nom est remplacé dans le code, les tests, la licence et les documents, les tests passent et les images sont à jour. Le mod FicsIt-Networks garde son nom. Le dépôt GitHub est renommé par l'utilisateur.

<!-- gpc:journal -->
## Journal

<!-- gpc:entry {"at":"2026-12-27T10:30:23.633Z","by":"agent","status":"todo"} -->
### 2026-12-27 10:30 UTC, agent, À faire

<!-- gpc:entry {"at":"2026-12-27T10:30:33.250Z","by":"agent","status":"doing"} -->
### 2026-12-27 10:30 UTC, agent, En cours

<!-- gpc:entry {"at":"2026-12-27T10:32:56.028Z","by":"agent","status":"review"} -->
### 2026-12-27 10:32 UTC, agent, À valider

**Fait**

Nom remplacé dans le code, les tests, la licence, les documents, le simulateur, les images de maquette et l'artefact de design. Script d'EEPROM renommé eeprom/helmytos.lua, réglages dans /etc/helmytos.conf. Manifeste régénéré. Tous les tests passent au simulateur ; rien n'a été essayé en jeu. Les anciennes ébauches ignorées par Git (.impeccable/mocks) et les anciens tickets gardent l'ancien nom.

**À contrôler**

Renommer le dépôt GitHub en HelmytOS, puis mettre à jour l'adresse locale. Vérifier HelmytOS dans les bases de marques INPI et EUIPO avant publication. Recoller eeprom/helmytos.lua si l'ancien script avait déjà été installé en jeu.
