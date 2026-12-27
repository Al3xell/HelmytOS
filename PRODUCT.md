# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

> Valeur imposée par l'outillage. La plateforme réelle est l'écran en jeu de FicsIt-Networks (GPU T1 / GPU T2). Il n'y a ni HTML ni CSS dans le produit livré ; les maquettes HTML ne servent qu'à décider du design.

## Stack

Lua, exécuté par le Lua Processor de FicsIt-Networks. Imposé par le mod.

## Users

- **Principal :** joueurs de Satisfactory qui ne codent pas. Ils installent l'OS et pilotent leur usine par l'interface.
- **Secondaire :** joueurs qui écrivent du Lua. L'OS leur laisse la main : terminal, éditeur, scripts et applications personnelles.

## Product Purpose

HelmytOS transforme un ordinateur FicsIt-Networks en poste de pilotage prêt à l'emploi. Réussite : un joueur sans code supervise et commande ses machines sans ouvrir l'éditeur Lua du jeu.

Modèle demandé par le porteur du projet : « un vrai OS comme linux ». Bureau, fenêtres, fichiers, processus et terminal ; l'usine se pilote depuis des applications.

## Positioning

L'OS tourne dans l'usine qu'il pilote, sur un ordinateur construit en jeu et relié par câble aux vraies machines. La même version s'affiche en graphique (T2) ou en texte (T1).

## Operating Context

- Deux usages à égalité : grand écran mural, lu de loin et cliqué au viseur ; écran ouvert dans l'interface de l'ordinateur, au clavier et à la souris.
- Un ordinateur ne voit que les composants reliés à son réseau FicsIt-Networks. Plusieurs ordinateurs, chacun avec sa zone, s'associent pour offrir une supervision globale depuis n'importe lequel.
- Installation : téléchargement par Internet Card depuis GitHub ; copie manuelle documentée en secours.

## Capabilities and Constraints

- v1 : supervision d'usine, contrôle des machines, bureau et applications, terminal et éditeur, supervision globale de plusieurs ordinateurs.
- GPU T2 : rectangles, boîtes arrondies, lignes, splines, texte, images et icônes du jeu. Deux polices fixes : une normale, une monospace (Fira Code). Aucune police personnalisée.
- GPU T1 : grille de caractères, une couleur de texte et une de fond par cellule.
- Dépassement de mémoire : l'ordinateur plante. Boucle sans fin : il reste figé.
- Interface en français et en anglais.
- Licence : `GPL-3.0-only`, avec une exception pour les widgets, scripts et applications des joueurs.
- Dépôt GitHub public : `Al3xell/HelmytOS`.
- Non décidé : multijoueur.

## Brand Commitments

Nom : HelmytOS, toujours écrit sous cette forme complète. Il se lit « helm it » (prends la barre) et « helmet » (le casque du pionnier). Aucun logo ni charte existants.

## Evidence on Hand

Aucune capture, aucun test en jeu, aucun retour de joueur à ce jour. Ne pas en inventer.

## Product Principles

1. Utile sans écrire une ligne de code.
2. Le code reste accessible à qui le veut.
3. Une commande envoyée à une machine affiche son résultat réel, jamais un résultat supposé.
4. Toute fonction essentielle existe sur T1 comme sur T2.
5. L'OS ne fait pas planter l'ordinateur : une application en erreur se ferme seule.

## Accessibility & Inclusion

Lisible de loin sur écran mural. Un état n'est jamais signalé par la couleur seule.
