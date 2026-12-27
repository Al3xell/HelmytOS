# Écrire un widget, un script ou une application

## Un widget en deux minutes

1. Ouvrez l'éditeur (Alt + D, « éditeur ») et collez [l'exemple](exemples/rotors.lua).
2. Enregistrez sous `/home/widgets/rotors.lua` (Ctrl + S).
3. F5 vérifie le fichier. Une erreur donne son numéro de ligne.
4. Menu, Personnaliser : le widget est dans la liste.

Un widget en erreur affiche le message dans sa case. Le reste de l'écran continue.

### Le fichier

| Champ | Rôle |
|---|---|
| `nom` | titre affiché |
| `description` | texte court dans la liste (facultatif) |
| `tailles` | `petit` 3×2, `moyen` 3×4, `large` 6×4, `noyau` 6×6, `raccourcis` 6×2 (grille de 12×8) |
| `reglages` | liste de `{ id, nom, type, defaut }` (facultatif) |
| `lire(usine, reglages)` | renvoie les données ; appelé chaque seconde (facultatif) |
| `dessiner(ui, donnees, reglages)` | affiche ; appelé seulement si les données changent |

Types de réglages : `texte`, `nombre`, `oui_non`, `objet`, `machine`, `interrupteur`, `ordinateur`, `choix` (avec `choix = { "A", "B" }`). Avec un réglage `ordinateur` nommé `ordinateur`, `usine` contient les données de l'ordinateur choisi, ou de tous.

### Lire : `usine`

| Appel | Résultat |
|---|---|
| `usine.stock("Vis")` | quantité dans les conteneurs |
| `usine.stocks()` | table objet → quantité |
| `usine.production()` | liste de `{ nom, parmin, prevu, alerte }` |
| `usine.flux()` | table objet → `{ produit, consomme, prevu, besoin, veille }`, par minute |
| `usine.energie()` | `{ production, conso, capacite, part, batterie, batterie_max, fusible }` en MW |
| `usine.machines()` | liste de `{ id, nom, groupe, etat, prod, cadence, recette, objet, parmin, cause, manque }` |
| `usine.machine("Vis 2")` | une machine, par nom ou identifiant |
| `usine.productivite()` | de 0 à 1, puis le nombre de machines |
| `usine.interrupteurs()` | liste de `{ id, nom, allume }` |

`etat` vaut `marche`, `ralentie`, `arretee` ou `veille`.

### Dessiner : `ui`

Les éléments se placent les uns sous les autres.

| Appel | Affiche |
|---|---|
| `ui.valeur(412, "MW")` | un gros chiffre |
| `ui.texte("texte", "doux")` | du texte, avec retour à la ligne |
| `ui.ligne("Vis", "40 / min", alerte)` | un nom à gauche, une valeur à droite |
| `ui.barre(0.7)` | une barre, de 0 à 1 |
| `ui.anneau({ { nom = "a", v = 0.7 } }, "70 %")` | un anneau sur T2, une barre sur T1 |
| `ui.bouton("Nom", fonction, principal)` | un bouton |
| `ui.alerte("message")` | passe la case en orange |
| `ui.titre("nom")`, `ui.trait()`, `ui.espace()` | titre, séparation, ligne vide |

`ui.largeur`, `ui.hauteur` et `ui.reste()` donnent la place en caractères. Couleurs : `texte`, `doux`, `actif`, `actif2`, `actif3`, `alerte`.

## Un script

Un fichier de `/home` se lance par son nom dans le terminal, ou avec F5 dans l'éditeur. Toute l'API du mod est disponible, plus `systeme`.

```lua
for i = 1, 3 do
  print("Vis en stock : " .. systeme.usine.vue().stock("Vis"))
  sleep(1)
end
```

Pour attendre, utilisez `sleep(secondes)`. **N'utilisez pas `event.pull`** : il prendrait les clics et les touches de l'OS. Une boucle sans `sleep` fige tout l'ordinateur, il faut alors l'éteindre.

Pour agir depuis un script : `systeme.usine.commander(id, action, valeur)` renvoie `réussite, message` après relecture de l'état réel. Actions : `veille` (vrai ou faux), `cadence` (1 = 100 %), `recette` (nom), `interrupteur` (vrai ou faux).

## Une application

Fichier `/usr/apps/nom.lua`, ajouté à `M.catalogue` dans `/lib/bureau.lua` pour apparaître dans le menu. Attention, une mise à jour remplace `/usr`.

```lua
return function(f, args)
  local app, n = {}, 0
  function app:dessiner(s)            -- s : zone de dessin, en caractères
    s:texte(0, 0, "Compteur : " .. n)
    s:boutons(0, 2, { { "Ajouter", function() n = n + 1 end, "plein" } })
  end
  function app:touche(k) end          -- k = { nom, ctrl, maj, alt } ; vrai si utilisée
  function app:texte(c) end           -- caractère tapé
  return app
end
```

`f.salir()` demande un nouveau dessin, `f.fermer()` ferme la fenêtre. `app.signaux = { usine = true }` redessine à chaque relevé. La même application fonctionne sur T1 et T2.

## Licence de vos créations

Vous choisissez la licence de vos widgets, scripts et applications, tant qu'ils ne reprennent pas de code de FicsitOS. Les exemples de ce guide sont libres de tout usage. Détail : [exception à la GPL](../EXCEPTION-WIDGETS.md).
