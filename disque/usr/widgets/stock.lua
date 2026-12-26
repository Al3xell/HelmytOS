return {
  nom = "Stock", description = "un objet et son seuil", tailles = { "petit", "moyen" },
  reglages = {
    { id = "objet", nom = "Objet", type = "objet" },
    { id = "ordinateur", nom = "Ordinateur", type = "ordinateur", defaut = "local" },
    { id = "seuil", nom = "Alerte sous", type = "nombre", defaut = 500 },
    { id = "maximum", nom = "Maximum affiché", type = "nombre", defaut = 2000 },
    { id = "affichage", nom = "Affichage", type = "choix", choix = { "Barre", "Anneau", "Chiffre" }, defaut = "Barre" },
  },
  lire = function(usine, r) return r.objet and usine.stock(r.objet) or false end,
  dessiner = function(ui, stock, r)
    if not r.objet then ui.texte(systeme.L("Choisissez un objet dans Personnaliser"), "doux") return end
    ui.titre(r.objet)
    if stock < r.seuil then ui.alerte() end
    local part = r.maximum > 0 and stock / r.maximum or 0
    if r.affichage == "Anneau" then
      ui.anneau({ { nom = "", v = part, c = stock < r.seuil and "alerte" or "actif" } }, systeme.nombre(stock), systeme.L("en stock"))
      return
    end
    ui.valeur(stock)
    if r.affichage == "Barre" then ui.barre(part, stock < r.seuil and "alerte" or "actif") end
    ui.texte(systeme.L("alerte sous %s", systeme.nombre(r.seuil)), "doux")
  end,
}
