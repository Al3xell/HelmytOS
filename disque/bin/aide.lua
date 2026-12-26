local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
local A = {
  { "ls [dossier]", "liste un dossier" }, { "cd dossier", "change de dossier" }, { "pwd", "affiche le dossier" }, { "cat fichier", "affiche un fichier" },
  { "cp de vers", "copie" }, { "mv de vers", "déplace ou renomme" }, { "rm chemin", "supprime, -r pour un dossier" }, { "mkdir dossier", "crée un dossier" },
  { "edit fichier", "ouvre l'éditeur" }, { "echo texte", "affiche un texte" }, { "ps", "liste les processus" }, { "kill pid", "arrête un processus" },
  { "machines [filtre]", "liste les machines" }, { "machine nom", "détaille une machine" }, { "veille nom", "met en veille une machine ou un groupe" }, { "marche nom", "remet en marche" },
  { "recette nom [recette]", "liste ou change la recette" }, { "cadence nom valeur", "règle la cadence en %" }, { "energie", "état des circuits" }, { "stocks [filtre]", "contenu des conteneurs" },
  { "alertes", "problèmes en cours" }, { "noeuds", "ordinateurs associés" }, { "journal [n]", "dernières lignes du journal" }, { "memoire", "mémoire utilisée" },
  { "maj [retour]", "met à jour, ou revient en arrière" }, { "clear", "efface l'écran" }, { "reboot", "redémarre" }, { "exit", "ferme le terminal" },
}
return function(s)
  for _, a in ipairs(A) do s.ecrire(U.remplir(a[1], 24) .. L(a[2])) end
  s.ecrire(L("Un script se lance par son nom : essai.lua"), "doux")
end
