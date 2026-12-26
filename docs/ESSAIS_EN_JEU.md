# Essais à faire en jeu

Tout le code passe les tests du simulateur, qui imite le mod d'après son code source. Seul le jeu peut confirmer ce qui suit. Sauvegardez la partie avant. Les résultats se notent dans les tickets (`.tickets/`).

## 1. Script d'essai (5 minutes)

Collez `eeprom/essai.lua` dans l'EEPROM d'un ordinateur relié à quelques machines. Il ne modifie pas l'usine.

- Aucune ligne « NON », sauf pour ce que vous n'avez pas (disque, grand écran).
- Les accents sont lisibles, sur T2 et sur T1.
- Le clic donne une position juste, à l'écran et dans l'interface de l'ordinateur.
- Alt+1, Tab et AltGr affichent un code. Notez ceux qui ne donnent rien.
- Notez la mémoire, la durée d'une image et la taille de l'écran.

## 2. L'OS

- Il démarre sur T2, puis sur T1. Notez la mémoire affichée en haut.
- Les couleurs T1 ressemblent à celles du T2 (conversion supposée, à confirmer).
- Les chiffres correspondent à ceux du jeu : production, énergie, stocks.
- Planification : un objectif juste au-dessus de la production passe en manque, avec la bonne cause ; en dessous, il est tenu.
- Une foreuse arrêtée est signalée ; pompes et gares ne le sont pas.
- Veille, cadence, recette, interrupteur et fusible agissent sur la bonne machine.
- Personnaliser : ajouter, régler, déplacer, retirer, enregistrer, redémarrer.
- Il tourne 30 minutes sans s'arrêter.

## 3. Réseau et suite

- Trois ordinateurs associés apparaissent ; l'arrêt de l'un est signalé en 20 à 30 secondes.
- Une sauvegarde rechargée relance l'OS correctement.
- En multijoueur, un second joueur voit l'écran (sans garantie en v1).

En cas de problème : une capture de l'écran et le fichier `/var/log/systeme.log` ou `/var/log/arret.log` du disque suffisent.
