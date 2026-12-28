# PRD : HelmytOS

Statut : brouillon v0.1, 26 décembre 2026. Contexte produit : [PRODUCT.md](PRODUCT.md).
Référence technique : FicsIt-Networks 1.3.0, dépôt lu le 26 décembre 2026.

## 1. Problème

FicsIt-Networks permet de lire et de commander presque toute l'usine, mais seulement en écrivant du Lua. Un joueur qui ne code pas n'en tire rien. Un joueur qui code réécrit à chaque fois affichage, événements et gestion d'erreurs.

## 2. Objectifs de la v1

| Objectif | Vérification |
|---|---|
| Utilisable sans code | De l'ordinateur assemblé au premier tableau de production, la seule manipulation de code est le collage du script EEPROM |
| Supervision fiable | Les valeurs affichées correspondent à celles du jeu sur une usine de test |
| Stabilité | Une application qui échoue n'arrête ni l'OS ni les autres applications |
| Deux niveaux de GPU | Chaque parcours de la section 4 se termine sur T1 et sur T2 |
| Supervision globale | Depuis un seul écran, voir l'état de zones gérées par au moins trois ordinateurs, et repérer celui qui ne répond plus |

Hors v1 : boutique d'applications, plusieurs utilisateurs avec droits, pilotage des trains et véhicules, répartition d'un même programme sur plusieurs ordinateurs, pilotage depuis l'extérieur du jeu.

## 3. Configuration en jeu

- Requis : Computer Case, Lua Processor, RAM, Drive Holder avec disque verrouillé, EEPROM Lua, GPU T1 ou T2, et un Screen Driver ou un Large Screen.
- Requis pour l'installation automatique et les mises à jour : Internet Card.
- Requis pour relier plusieurs ordinateurs : une Network Card dans chacun. Entre réseaux séparés, un Network Router ; à longue distance, des Wireless Access Points sur des Radar Towers alimentées.
- La quantité de RAM minimale sera mesurée en jeu (voir section 8).

## 4. Parcours principaux

1. **Installer.** Coller le script EEPROM, démarrer, choisir la langue, laisser l'OS se télécharger, arriver sur le bureau.
2. **Découvrir l'usine.** L'OS liste les machines du réseau ; le joueur les nomme et les range par groupes.
3. **Surveiller.** Voir d'un coup d'œil ce qui tourne, ce qui est arrêté et pourquoi.
4. **Commander.** Mettre une machine ou un groupe en veille, changer une recette, régler la cadence, basculer un interrupteur.
5. **Relier ses ordinateurs.** Donner un nom à chaque ordinateur, l'associer aux autres, puis voir toutes ses zones depuis n'importe quel écran associé.
6. **Personnaliser.** Ouvrir le mode Personnaliser, ajouter un widget, le régler, le placer, enregistrer, sans écrire de code.
7. **Programmer.** Ouvrir le terminal, écrire un script, le lancer, l'arrêter.

## 5. Exigences fonctionnelles

P0 = indispensable à la v1. P1 = souhaité, peut suivre.

HelmytOS se comporte comme un vrai système d'exploitation, sur le modèle d'un Linux de bureau : processus, arborescence de fichiers, shell, fenêtres. La supervision et le contrôle de l'usine sont des applications de cet OS, pas son écran unique.

### Système
- **SYS-1 (P0)** Le script EEPROM trouve le disque, le monte et lance l'OS ; sans OS sur le disque, il propose l'installation.
- **SYS-2 (P0)** Installation et mise à jour par Internet Card. Une mise à jour interrompue laisse la version précédente utilisable.
- **SYS-3 (P0)** Installation par copie manuelle, documentée.
- **SYS-4 (P0)** Plusieurs applications actives en même temps, chacune isolée des erreurs des autres.
- **SYS-5 (P0)** Détection du GPU et de l'écran, puis choix du rendu T2 ou T1.
- **SYS-6 (P0)** Réglages conservés sur le disque ; textes en français et en anglais.
- **SYS-7 (P0)** Mémoire utilisée visible, avec alerte avant saturation.
- **SYS-8 (P0)** Processus avec identifiant, liste et arrêt, depuis le terminal comme depuis l'interface.
- **SYS-9 (P0)** Arborescence de type Unix (`/bin`, `/etc`, `/home`, `/var/log`, `/dev`) et journal système.
- **SYS-10 (P1)** Gestionnaire de paquets pour ajouter ou retirer des applications.

### Bureau
- **BUR-1 (P0)** Fenêtres en mosaïque sur T2 et T1 : ouvrir, fermer, déplacer d'une tuile à l'autre, redimensionner, passer en plein écran ; espaces de travail, barre système et lanceur. Toutes ces actions sont possibles à la souris comme au clavier. Pas de fenêtres flottantes en v1. Direction artistique : [DESIGN.md](DESIGN.md).
- **BUR-2 (P0)** Mode mural (gros texte, grandes cibles) et mode poste (dense, clavier et souris).
- **BUR-3 (P0)** Gestionnaire de fichiers : ouvrir, créer, renommer, déplacer, supprimer avec confirmation.
- **BUR-4 (P0)** Alertes visibles depuis toutes les applications.

### Accueil et widgets
L'accueil est un espace de travail fait de widgets posés sur une grille de 12 × 8 cases. Les autres espaces gardent les fenêtres en mosaïque.

- **WID-1 (P0)** Widgets sur grille, sans chevauchement. Trois tailles : petit (3 × 2), moyen (3 × 4), large (6 × 4). Deux formats à part : noyau (6 × 6) et raccourcis (6 × 2).
- **WID-2 (P0)** Mode Personnaliser, à la souris comme au clavier : ajouter, déplacer, changer de taille, dupliquer, retirer, défaire, annuler tout.
- **WID-3 (P0)** Un widget ajouté se place seul dans la première case libre. Sans place, l'OS le dit et propose une taille plus petite ou une nouvelle disposition.
- **WID-4 (P0)** Chaque widget déclare ses réglages (objet, ordinateur, seuil, affichage) ; l'OS construit le formulaire.
- **WID-5 (P0)** Widgets de départ : noyau, alertes, production, énergie, mémoire, réseau, stock, machine, interrupteur, horloge, raccourcis. Le graphique suit SUP-6 (P1).
- **WID-6 (P0)** Dispositions enregistrées sur le disque, dans un fichier texte par disposition. Trois sont fournies : accueil, travail, mural.
- **WID-7 (P0)** Un widget est un seul fichier Lua déposé dans `/home/widgets`. Il apparaît dans la liste sans autre installation et s'affiche sur T1 et T2.
- **WID-8 (P0)** Un widget qui échoue affiche l'erreur et le numéro de ligne dans sa case. Les autres continuent.
- **WID-9 (P0)** Une commande lancée depuis un widget suit les mêmes règles que CTL-4 et CTL-5.
- **WID-10 (P1)** Copier une disposition ou un widget vers un autre ordinateur associé.

Forme prévue d'un widget, à confirmer pendant le socle :

```lua
return {
  nom      = "Stock de vis",
  tailles  = { "petit", "moyen" },
  reglages = { { id = "seuil", type = "nombre", defaut = 500 } },
  lire     = function(usine, reglages) return usine.stock("Vis") end,
  dessiner = function(ui, stock, reglages)
    ui.valeur(stock)
    ui.barre(stock / 2000)
    if stock < reglages.seuil then ui.alerte("Stock bas") end
  end,
}
```

### Supervision
- **SUP-1 (P0)** Liste des machines : nom, groupe, recette, état, productivité, cadence.
- **SUP-2 (P0)** Production calculée par objet, en unités par minute.
- **SUP-3 (P0)** Contenu des conteneurs reliés.
- **SUP-4 (P0)** Circuit électrique : production, consommation, capacité, batteries, fusible.
- **SUP-5 (P0)** Alertes : fusible sauté, machine arrêtée, stock sous un seuil choisi.
- **SUP-6 (P1)** Historique court et graphiques.

### Planification
- **PLA-1 (P0)** Objectif de production par objet, en unités par minute, pour toute l'usine.
- **PLA-2 (P0)** Comparaison en direct avec toutes les zones : produit, consommé par les machines, net, écart. L'objectif est tenu quand le net l'atteint, à 1 % près.
- **PLA-3 (P0)** Cause du manque : machines ralenties ou arrêtées, machines en veille, ou capacité installée trop faible avec le nombre de machines à ajouter.
- **PLA-4 (P0)** Objectifs partagés entre ordinateurs associés ; la dernière modification l'emporte, un retrait compris.
- **PLA-5 (P0)** Total marqué incomplet si un ordinateur associé est muet.
- **PLA-6 (P0)** Alerte quand un objectif n'est pas tenu pendant une minute, sauf si le total est incomplet. Widget des objectifs.

Limite : une machine sans recette, comme une foreuse, n'entre pas dans le calcul. Le minerai extrait n'est donc pas compté.

### Contrôle
- **CTL-1 (P0)** Veille et reprise d'une machine ou d'un groupe.
- **CTL-2 (P0)** Changement de recette parmi celles de la machine. L'interface prévient de l'effet possible sur le contenu de la machine.
- **CTL-3 (P0)** Réglage de la cadence dans les limites renvoyées par la machine.
- **CTL-4 (P0)** Interrupteurs électriques, avec confirmation, et réarmement du fusible.
- **CTL-5 (P0)** Après une commande, relecture de l'état réel et affichage de l'échec éventuel.
- **CTL-6 (P1)** Règles de tri pour les splitters programmables.

### Réseau d'ordinateurs
Chaque ordinateur, ou nœud, fait tourner un HelmytOS complet et gère sa zone. Il continue seul si les autres s'arrêtent. Tout nœud associé peut afficher la vue globale.

- **NET-1 (P0)** Chaque nœud a un nom et une zone choisis par le joueur, et trouve les autres nœuds sur le réseau.
- **NET-2 (P0)** Association explicite : un nœud n'échange des données qu'avec les nœuds acceptés par le joueur.
- **NET-3 (P0)** Vue globale : état, production, énergie, stocks et alertes de toutes les zones, avec les totaux et le détail par nœud. Une machine ou un circuit vu par plusieurs nœuds n'est compté qu'une fois.
- **NET-4 (P0)** Nœud muet signalé, avec l'heure de ses dernières données. Des données anciennes ne sont jamais présentées comme actuelles.
- **NET-5 (P0)** Les alertes d'un nœud remontent sur tous les nœuds associés.
- **NET-6 (P1)** Commande à distance d'une machine d'une autre zone, avec confirmation du résultat réel par le nœud concerné.
- **NET-7 (P1)** Terminal à distance sur un autre nœud, à la manière de `ssh`.
- **NET-8 (P1)** Mise à jour de tous les nœuds depuis un seul.

### Terminal et éditeur
- **DEV-1 (P0)** Shell de type Unix : `ls`, `cd`, `cat`, `cp`, `mv`, `rm`, `ps`, `kill`, historique et complétion ; commandes pour lire et piloter les machines.
- **DEV-5 (P1)** Enchaînement de commandes (`|`) et redirection vers un fichier (`>`).
- **DEV-2 (P0)** Éditeur Lua : ouvrir, modifier, enregistrer, lancer ; erreurs avec numéro de ligne.
- **DEV-3 (P0)** API documentée pour écrire une application qui s'affiche sur T1 et T2.
- **DEV-4 (P1)** Coloration syntaxique.

## 6. Correspondance avec l'API du mod

| Besoin | API vérifiée |
|---|---|
| Machines | `Factory` : `standby`, `productivity`, `progress`, `potential`, `setPotential`, `cycleTime` |
| Recettes et stocks | `Manufacturer` : `getRecipe(s)`, `setRecipe`, `getInputInv`, `getOutputInv` ; `Inventory` : `itemCount`, `getStack` |
| Électricité | `PowerCircuit` : `production`, `consumption`, `capacity`, `isFuesed`, `resetFuse`, signal `PowerFuseChanged` ; `CircuitSwitch` : `setIsSwitchOn` |
| Affichage T2 | `drawRect`, `drawBox`, `drawLines`, `drawSpline`, `drawText`, `measureTextBatch`, `pushClipRect`, `pushLayout`, `flush` |
| Affichage T1 | `setSize`, `setText`, `fill`, `setBuffer`, `flush` |
| Entrées | Clavier et souris sur T1 et T2 ; molette sur T2 seulement dans la documentation générée |
| Tâches et mémoire | `async`, `future.*`, `event.*`, `computer.getMemory` |
| Réseau d'ordinateurs | `NetworkCard` : `open`, `send`, `broadcast`, signal `NetworkMessage` ; `NetworkRouter` : filtres par port et par adresse |
| Démarrage | `computer.getEEPROM`, `setEEPROM`, `reset`, `filesystem.*` |

## 7. Contraintes de conception

- **Rendu T2 :** chaque `flush` remplace toute l'image. On redessine sur changement, pas en continu. Les commandes de dessin sont transmises aux clients par lots, donc leur nombre compte en multijoueur.
- **Rendu T1 :** la documentation annonce 150 × 50 caractères au plus, le code accepte 300 × 100. On conçoit pour 120 × 30, la taille par défaut.
- **Processeur :** un long calcul sans appel d'API fige l'ordinateur ; les traitements sont découpés.
- **Lecture d'usine :** interroger les machines par petits groupes, pas toutes à chaque tick.
- **Réseau :** un message porte au plus 7 valeurs simples (nombre, texte, booléen), sur un port de 0 à 10000. Les données composées sont converties en texte. La file d'un ordinateur garde 1000 signaux et ignore les suivants : on envoie des résumés, à intervalle régulier et sur changement.
- **Zones :** des nœuds sur le même réseau de câbles voient les mêmes composants. Séparer les zones par des Network Routers évite les doublons et allège chaque ordinateur.
- **Architecture :** le service usine fournit les données de la même façon, qu'elles soient locales ou reçues d'un autre nœud. C'est à prévoir dès le socle.
- **Widgets :** `lire` et `dessiner` sont séparés. L'OS choisit le rythme de lecture, partage les mesures entre widgets et ne redessine que si une valeur change. Un widget ne reçoit jamais le GPU, seulement une zone de dessin limitée à sa case.
- **Couches :** noyau, rendu T1/T2 derrière une interface commune, services (usine, alertes, réglages), applications. Aucune application n'appelle le GPU directement.
- **Licence :** `GPL-3.0-only`. Une exception laisse aux auteurs de widgets, scripts et applications le choix de leur licence (`LICENSE`, `EXCEPTION-WIDGETS.md`).
- **Dépôt public :** `Al3xell/HelmytOS`, d'où les versions sont téléchargées (SYS-2).

## 8. Risques et points à vérifier en jeu

| Point | Pourquoi |
|---|---|
| RAM consommée par l'OS et quatre applications | Fixe la configuration minimale |
| Isolation des erreurs avec des coroutines Lua (`async` n'est pas utilisé) | Condition de SYS-4 |
| Accès aux fichiers et caractères accentués, sur T1 et T2 | Condition de SYS-6 |
| Chemin du dossier disque : `%LocalAppData%\FactoryGame\Saved\SaveGames\Computers` selon la documentation du mod | Condition de SYS-3 |
| Couleurs du T1, supposées linéaires | Lisibilité sur T1 |
| Machines sans recette (foreuses, pompes, gares) : seules celles qui ont un cycle de production sont suivies | Fausses alertes de SUP-5 |
| Débits calculés à partir de `productivity`, une moyenne du jeu | Justesse et délai de réaction de PLA-2 |
| Minerai extrait par une foreuse, sans recette lisible | Limite de PLA-2 |
| Effet de `setRecipe` sur les objets déjà dans la machine | Avertissement de CTL-2 |
| Fluidité selon le nombre de machines et de commandes de dessin | Fixe les fréquences de rafraîchissement |
| Débit et perte de messages avec plusieurs nœuds, par câble, routeur et sans fil | Fixe le rythme des échanges de NET-3 et NET-4 |
| Authentification d'un nœud associé (adresse de l'émetteur, code partagé) | Condition de NET-2 et NET-6 |
| Un widget qui boucle sans fin | WID-8 couvre les erreurs, pas ce cas : il fige l'ordinateur entier (code du mod lu, à confirmer en jeu) |
| Coût d'un accueil complet (7 widgets) en dessin et en RAM | Fixe le nombre de widgets conseillé |

### Relevés en jeu du 28 décembre 2026

Script d'essai du lot 0, ordinateur avec GPU T1, écran interne et un Constructor relié.

- Isolation et reprise des coroutines : conformes. Lecture d'une machine par `component.proxy` : conforme.
- Clics, touches, lettres accentuées et AltGr reçus depuis l'écran interne. Alt gauche + 1 et Tab : pas encore essayés.
- Dessin d'une page de texte sur T1 : moins d'une milliseconde.
- `computer.getMemory()` renvoie toujours 0 utilisé (sur 1 000 000), même après la création d'une table de 20 000 valeurs. Le code du mod (branche `master`) ne semble jamais lancer ce calcul. L'alerte de saturation de la mémoire est donc sans effet en jeu.
- `filesystem.move` échoue toujours : fonction non terminée dans le mod. L'OS utilise `filesystem.rename`, qui marche dans un même dossier mais renvoie `true` même en cas de refus.
- `getCircuit()` renvoie `nil` pour une machine sans circuit électrique. L'OS gère ce cas.
- Un disque se lit et s'écrit depuis Windows pendant que le jeu tourne.

Premier lancement de l'OS complet, même ordinateur : `eeprom/helmytos.lua` lancé par le MCP, sans passer par l'EEPROM.

- Démarrage sur T1 en 120 × 30, sans erreur au journal. Journal système écrit sur la disquette.
- Vitesse du Lua : 10 000 tours de boucle vide en 36 ms, 10 000 appels de fonction en 155 ms. C'est elle qui limite l'OS : 1000 appels au GPU T1 prennent 23 ms.
- Le GPU T1 garde l'image précédente après `flush`. L'OS ne redessine donc que les blocs modifiés, et l'accueil garde le dessin de chaque widget.
- Accueil de 8 widgets, avant puis après : changement dans la barre, environ 100 ms puis 20 ms ; image complète, 225 appels puis 105, toujours environ 100 ms.
- Une touche dans Usine, Réglages, Terminal ou Processus : de 17 à 57 ms de traitement et de dessin, hors attente entre deux images (100 ms à l'origine, ramenée à 35 ms sur T1).
- Constructor lu correctement : arrêté, « Pas de courant », comme la lecture directe du composant.
- Recette et cadence envoyées depuis l'écran, puis relues par l'OS. La cadence était déjà à 100 % : son changement réel reste à essayer.
- `computer.magicTime()` donne l'heure UTC : en France, régler le décalage de l'heure à 1 en hiver, 2 en été.
- Mise en veille puis remise en marche depuis l'écran : effet relu par l'OS.
- Après une relance du programme : nom de l'ordinateur, décalage de l'heure, nom de machine et disposition de l'accueil retrouvés.
- `productivity` baisse lentement après un arrêt : 38 %, puis 33 % quinze secondes plus tard, sur une machine sans courant. L'OS affiche bien « arrêtée », mais lui compte encore un débit pendant ce temps (PLA-2).
- Fenêtres sans fermeture à la souris (BUR-1) : bouton [x] ajouté, testé dans le simulateur, à confirmer en jeu.
- Pas encore vérifiés : couleurs, chiffres d'une machine en production, déplacement et réglage d'un widget, redémarrage de l'ordinateur, 30 minutes sans arrêt, écran T2.

## 9. Étapes

1. **Socle :** démarrage, disque, noyau, rendu T1 et T2, mesures de la section 8.
2. **Bureau :** lanceur, réglages, fichiers, langues, accueil et moteur de widgets.
3. **Supervision**, puis **contrôle**, chacun avec ses widgets.
4. **Réseau d'ordinateurs :** association, vue globale, alertes partagées.
5. **Terminal, éditeur, API d'application.**
6. **Installation et mise à jour**, documentation, version publique.

## 10. Décisions ouvertes

- Support du multijoueur en v1.
