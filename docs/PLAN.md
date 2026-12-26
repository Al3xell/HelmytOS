# Plan de travail : FicsitOS

Mis à jour le 26 décembre 2026. Exigences détaillées : [PRD](PRD.md). Style : [DESIGN.md](../DESIGN.md).

**État :** les lots 0 à 6 sont codés et passent les 45 tests du simulateur. **Rien n'a encore été essayé en jeu.** **Prochain :** les [essais en jeu](ESSAIS_EN_JEU.md), en commençant par le script du lot 0.

Une case cochée veut dire « codé et vérifié au simulateur ». Un lot n'est validé qu'après son essai en jeu.

## Vue d'ensemble

Chaque lot se termine par quelque chose qui se voit en jeu. Les lots ont été codés à la suite sans attendre les validations, à la demande du porteur du projet.

| Lot | Résultat en jeu | Exigences | État |
|---|---|---|---|
| 0. Prototype | L'accueil s'affiche avec de vraies données | Aucune, on mesure | Codé, à valider en jeu |
| 1. Socle | L'OS démarre depuis le disque, sur T1 et T2 | SYS-1, SYS-3 à SYS-9 | Codé, à valider en jeu |
| 2. Bureau et widgets | Fenêtres, lanceur, accueil personnalisable | BUR-1 à BUR-4, WID-1 à WID-4, WID-6 à WID-8 | Codé, à valider en jeu |
| 3a. Supervision | Machines, production, stocks, énergie, alertes | SUP-1 à SUP-5 | Codé, à valider en jeu |
| 3b. Contrôle | Veille, recettes, cadence, interrupteurs | CTL-1 à CTL-5, WID-9 | Codé, à valider en jeu |
| 4. Réseau | Toutes les zones sur un seul écran | NET-1 à NET-5 | Codé, à valider en jeu |
| 5. Terminal et éditeur | Écrire et lancer un script ou un widget en jeu | DEV-1 à DEV-3 | Codé, à valider en jeu |
| 6. Version publique | Un autre joueur installe l'OS sans aide | SYS-2 | Codé, non publié |

WID-5 (widgets de départ) se répartit ainsi : horloge, mémoire et raccourcis au lot 2 ; noyau, alertes, production, énergie et stock au lot 3a ; machine et interrupteur au lot 3b ; réseau au lot 4.

## Lot 0 : prototype

But : savoir si la direction tient en jeu avant de construire dessus. Ce code pourra être jeté.

- [x] Script unique à coller dans l'EEPROM (`eeprom/essai.lua`) : trouve le GPU et l'écran, affiche les résultats
- [x] Anneau gradué du noyau central
- [x] Widgets énergie et production, avec les vraies valeurs du réseau
- [x] Redessin seulement quand une valeur change
- [ ] Clic sur un bouton, à l'écran et dans l'interface de l'ordinateur
- [ ] Mesures relevées en jeu : mémoire, durée d'une image
- [ ] Essais séparés : erreur dans une tâche `async`, accents à l'écran et dans un fichier

**Fini quand** l'accueil réduit tourne 30 minutes sans planter et que les mesures sont notées dans le PRD, section 8.

## Lot 1 : socle

- [x] Script EEPROM : trouver le disque, le monter, lancer l'OS
- [x] Noyau : processus, événements, isolation des erreurs, journal
- [x] Rendu : une interface commune, deux moteurs (T1 et T2)
- [x] Service usine : mêmes données, qu'elles soient locales ou reçues d'un autre ordinateur
- [x] Réglages et textes en français et en anglais
- [x] Alerte avant saturation de la mémoire
- [x] Copie manuelle documentée

**Fini quand** une application qui échoue laisse l'OS et une autre application en marche, sur T1 et sur T2.

## Lot 2 : bureau et widgets

- [x] Fenêtres en mosaïque, espaces de travail, barre, lanceur
- [x] Fichiers et réglages
- [x] Grille de widgets et chargement des fichiers de `/home/widgets`
- [x] Mode Personnaliser et trois dispositions : accueil, travail, mural

**Fini quand** un joueur ajoute, règle, déplace et retire un widget sans écrire de code, puis retrouve sa disposition après un redémarrage.

## Lot 3 : supervision, puis contrôle

- [x] 3a : lecture des machines par petits groupes, production, stocks, énergie, alertes, et leurs widgets
- [x] 3b : commandes, confirmation, relecture de l'état réel, et leurs widgets

**Fini quand** les valeurs correspondent à celles du jeu sur une usine de test, et qu'une commande refusée est affichée comme telle.

## Lot 4 : réseau

- [x] Découverte, nom et association des ordinateurs
- [x] Vue globale, alertes partagées, ordinateur muet signalé

**Fini quand** trois ordinateurs apparaissent sur un écran et que l'arrêt de l'un d'eux est signalé.

## Lot 5 : terminal et éditeur

- [x] Terminal et commandes de base
- [x] Éditeur Lua avec numéro de ligne des erreurs
- [x] Documentation pour écrire une application ou un widget

**Fini quand** un widget est écrit, lancé et corrigé entièrement en jeu.

## Lot 6 : version publique

- [x] Installation et mise à jour par Internet Card, avec retour à la version précédente
- [ ] Version publiée, avec le guide d'installation déjà écrit : attend le compte GitHub et la licence

**Fini quand** une personne extérieure au projet installe l'OS avec le guide seul.

## Après la v1

SYS-10, WID-10, SUP-6 et son widget graphique, CTL-6, NET-6 à NET-8, DEV-4, DEV-5.

## Décisions à prendre

| Décision | Avant | Proposition |
|---|---|---|
| Multijoueur en v1 | Lot 2 | Le tester sans le promettre |
| Licence | Lot 6 | À choisir |
| Compte et dépôt GitHub publics | Lot 6 | À choisir |

## Qui fait quoi

- **Claude :** code, tests hors du jeu, documents, maquettes.
- **Porteur du projet :** essais en jeu, captures d'écran, mesures, validation de chaque lot.

## Règles de travail

- `main` reste stable. Chaque lot avance sur sa branche : `lot-0-prototype`, `lot-1-socle`, etc.
- Un commit porte sur un seul sujet, avec un message en français.
- Un lot rejoint `main` après validation en jeu.
- Une case n'est cochée qu'après vérification. Ce plan et son artefact sont mis à jour ensemble.
