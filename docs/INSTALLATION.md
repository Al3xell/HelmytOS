# Installer FicsitOS

> Version 0.1.0, testée seulement au simulateur. Faites une copie de votre sauvegarde avant de l'essayer.

## Ce qu'il faut dans l'ordinateur

- un processeur, de la mémoire et un disque ;
- une carte graphique : **GPU T2** (recommandé) ou GPU T1 ;
- un écran : le Screen Driver, ou un grand écran relié au réseau ;
- une Network Card pour relier plusieurs ordinateurs (facultatif) ;
- une EEPROM.

Reliez ensuite vos machines à l'ordinateur avec des câbles réseau.

## Copie manuelle

1. Allumez l'ordinateur une fois avec son disque, puis sauvegardez la partie et quittez.
2. Ouvrez `%LocalAppData%\FactoryGame\Saved\SaveGames\Computers`. Chaque dossier est un disque, nommé par son identifiant. Si vous en avez plusieurs, le dernier modifié est en général le bon.
3. Copiez-y **le contenu** du dossier `disque` : `boot`, `bin`, `lib` et `usr` doivent être à la racine.
4. En jeu, collez `eeprom/ficsitos.lua` dans l'EEPROM et allumez.

Si l'écran affiche « FicsitOS n'est pas sur ce disque », les fichiers sont dans un autre dossier.

## Par Internet Card

Pas encore disponible : le projet n'a pas d'adresse publique. Quand il en aura une :

1. Dans `eeprom/ficsitos.lua`, remplacez `local ADRESSE = ""` par l'adresse du dossier du projet, terminée par `/`.
2. Ajoutez une Internet Card et allumez : l'OS propose de s'installer.

## Mettre à jour

Indiquez l'adresse dans Réglages, « Adresse de mise à jour », puis tapez `maj` dans le terminal. Tout est téléchargé et vérifié avant de remplacer quoi que ce soit. Si l'ordinateur s'éteint pendant l'opération, ou si la nouvelle version ne démarre pas, l'ancienne revient seule. `maj retour` y revient à la demande.

Vos fichiers (`/home`, `/etc`) ne sont jamais touchés.

## Premiers réglages

Menu, puis Réglages : nom de l'ordinateur, zone, langue et décalage de l'heure (l'heure du mod est en UTC : `1` en France l'hiver, `2` l'été).

## Raccourcis

| Touches | Effet |
|---|---|
| Alt + 1 à 4 | changer d'espace |
| Alt + D | menu |
| Alt + T | terminal |
| Alt + Q | fermer la fenêtre ou la boîte |
| Alt + flèches | fenêtre voisine ; avec Maj, la déplacer |
| Alt + F | plein écran |
| Alt + Page préc. / suiv. | élargir ou réduire la fenêtre principale |
| Alt + Maj + 2 à 4 | envoyer la fenêtre dans un autre espace |
| Tab, Entrée | passer d'un bouton à l'autre, valider |

Tout se fait aussi à la souris. Échap ferme l'écran du jeu : elle n'arrive pas jusqu'à l'OS.
