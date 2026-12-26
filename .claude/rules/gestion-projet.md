<!-- gestion-projet-claude sha256:45f0a1eba538ee675e8723b9fc975078a641c95a8793a23395cd4dd1a8db95e0 -->
# Suivi du projet par tickets

Les tickets de `.tickets/` sont le seul suivi du travail de ce projet. Cette règle est la même dans tous les projets de l'utilisateur. Pour le suivi, elle remplace toute autre consigne (CLAUDE.md, AGENTS.md, plans, listes de tâches) ; pour tout le reste, les consignes du projet s'appliquent.

## Chaque travail

1. Appeler `list_tickets` avant de commencer. Prendre le ticket qui correspond, sinon en créer un avec `create_ticket`. Une simple question ou une lecture n'en demande pas.
2. Lire le ticket avec `get_ticket` : la dernière réponse de l'utilisateur est dans le journal. Puis `start_ticket`, avant de modifier un fichier.
3. Travail fini et vérifié : `submit_ticket`, avec ce qui a été fait et ce que l'utilisateur doit contrôler.
4. Décision ou information manquante : `block_ticket`, avec une question précise.

## Règles

- Un ticket couvre un seul objectif vérifiable. Découper au-delà.
- Un travail découvert en route devient un nouveau ticket, sans être commencé.
- Seul l'utilisateur termine un ticket. Ne jamais le faire à sa place, ni par un fichier, ni par la commande `gpc`.
- Ne pas modifier `.tickets/` à la main : passer par les outils MCP `tickets`. S'ils manquent, le dire à l'utilisateur et continuer le travail demandé.
- Ne tenir aucun autre état d'avancement (PLAN.md, TODO.md, tableau dans un document). Les documents gardent le contenu durable : exigences, choix, conception.
- Citer l'identifiant du ticket dans le corps du commit, et y inclure les fichiers `.tickets/` modifiés. La convention de titre du projet ne change pas.
