# FicsitOS

Un système d'exploitation pour les ordinateurs du mod [FicsIt-Networks](https://github.com/Panakotta00/FicsIt-Networks) de Satisfactory : superviser et commander son usine depuis un écran en jeu, sans écrire de code.

![Accueil sur GPU T2, image produite par le simulateur](docs/captures/accueil-T2.png)

**Version 0.1.0 : complète au simulateur, jamais essayée en jeu.** Faites une copie de votre sauvegarde avant de l'installer.

- [Installer](docs/INSTALLATION.md)
- [Écrire un widget, un script ou une application](docs/WIDGETS.md)
- [Essais à faire en jeu](docs/ESSAIS_EN_JEU.md)
- [Plan de travail](docs/PLAN.md), [PRD](docs/PRD.md), [vérité produit](PRODUCT.md), [design](DESIGN.md)

## Développer

`disque/` est copié tel quel sur le disque de l'ordinateur du jeu, `eeprom/` contient les scripts à coller dans l'EEPROM. Les tests demandent Node.js :

```
cd outils
npm install
npm test
```
