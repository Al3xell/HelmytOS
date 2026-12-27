---
name: HelmytOS
description: Bureau Linux en mosaïque, style futuriste holographique, pour écrans en jeu
---

<!-- SEED: established with the user before implementation; re-run /impeccable document once there's code to capture the actual tokens and components. -->

# Design System: HelmytOS

## Overview

**Creative North Star: « La mosaïque holographique »**

Un Linux en mosaïque (i3, Hyprland) habillé comme une interface futuriste à la Jarvis. Les fenêtres se rangent seules côte à côte ; la lumière cyan indique ce qui est actif. Maquette de référence : [bureau.html](docs/design/bureau.html), [image](docs/design/bureau.png). Les données y sont fictives.

- Trois dispositions validées, un seul style : **accueil** (noyau central entouré de widgets), **travail** (fenêtres en mosaïque), **mural** (très gros chiffres, alerte en premier). Images : [propositions](docs/design/propositions/).
- Mosaïque sans chevauchement, espaces de travail numérotés, tout accessible au clavier et à la souris.
- Signature : l'anneau gradué. Il affiche toujours une vraie mesure (mémoire, énergie, productivité).
- Jarvis est une inspiration de style : ni nom, ni logo, ni élément repris des films.
- Mouvement : bref et lié à un changement d'état. Aucune animation permanente, chaque image étant redessinée en entier.

## Colors

Valeurs de départ, à vérifier en jeu : le mod attend des couleurs entre 0 et 1 et leur rendu à l'écran peut différer de ces codes.

| Rôle | Valeur |
|---|---|
| Fond | `#06141C` |
| Tuile | `#0B2633` |
| Trait inactif | `#28596B` |
| Texte | `#D6F3F8` |
| Texte secondaire | `#8FBAC6` |
| Actif, action principale, invite du terminal | `#5FE0F5` |
| Alerte | `#FFB347` |
| Série de l'anneau | `#5FE0F5`, `#3BA9C4`, `#A9EEF9`, `#2C7F9A` |

**La règle du cyan.** Un aplat cyan désigne la tuile active, l'espace actif ou l'action principale. Exceptions : dossiers et données de l'anneau.

**La règle de l'alerte.** L'ambre est réservé aux problèmes et toujours accompagné de `!` et d'un texte.

## Typography

Monospace du mod (Fira Code) partout. Le GPU T2 n'offre ni gras ni italique : la hiérarchie vient de la taille, de la couleur et des aplats.

Mode poste : 16 pour le texte, 36 pour la valeur d'un anneau. Mode mural : tailles à fixer après essai en jeu, à distance.

## Layout

- Barre système en haut : espaces à gauche, nom au centre, alertes et mesures à droite.
- Une tuile principale et des tuiles secondaires ; espacement constant de 12.
- Mode mural : moins de tuiles, texte et boutons plus grands.
- Accueil : grille de 12 × 8 cases, espacement de 12. À 1440 × 900, une case fait 107 × 93.
- T1 (120 × 30) : même mosaïque en caractères, titre actif en cyan inversé, anneau remplacé par une barre et un pourcentage.

## Components

**Widget.** Une tuile avec titre, une mesure principale et au plus une action. Tailles : petit 3 × 2, moyen 3 × 4, large 6 × 4 ; à part, noyau 6 × 6 et raccourcis 6 × 2. En alerte, son titre passe en ambre avec `!`.

- Un petit widget montre une seule mesure ; un moyen, une liste courte ; un large, un graphique.
- Un seul noyau par écran. Son chiffre central est celui de l'anneau extérieur.
- Mural : mêmes widgets, moins nombreux et agrandis.
- T1 : cadre en caractères, anneau remplacé par une barre et un pourcentage.

**Mode Personnaliser.** Grille visible, disposition réduite à gauche, panneau à droite. Case libre en pointillés cyan, widget choisi entouré de clair avec quatre poignées. `Enregistrer` et `Annuler tout` restent visibles.

## Elevation & Depth

Ni ombre ni flou. La profondeur vient du fond, de la tuile et du trait. Pas de halo : le GPU ne sait pas flouter.

## Shapes

Tuiles à deux coins coupés, en haut à gauche et en bas à droite. Traits fins, plus épais sur la tuile active. Anneaux tracés en segments de ligne.

## Do's and Don'ts

### Do:
- **Do** garder les commandes habituelles : boutons, listes, tableaux.
- **Do** relier chaque élément graphique à une donnée ou à un état.
- **Do** limiter les commandes de dessin : graduations et anneaux sont les plus coûteux.

### Don't:
- **Don't** ajouter de faux relevés, de radars ou de textes décoratifs.
- **Don't** signaler un état par la couleur seule.
- **Don't** utiliser un effet que T2 ne sait pas tracer.
