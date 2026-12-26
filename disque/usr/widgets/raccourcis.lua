return {
  nom = "Raccourcis", description = "ouvrir une application", tailles = { "raccourcis" },
  dessiner = function(ui)
    local s = ui.surface
    local w = ui.largeur // 5
    local y = math.max(0, (ui.hauteur - (ui.riche and 4 or 1)) // 2)
    for i, a in ipairs({ { "usine", "Usine" }, { "terminal", "Terminal" }, { "fichiers", "Fichiers" }, { "reseau", "Réseau" }, { "reglages", "Réglages" } }) do
      local x = (i - 1) * w
      local n = systeme.L(a[2])
      if ui.riche then s:icone(x + w // 2 - 2, y, a[1]) end
      local choisi = s:zone(x, 0, w, ui.hauteur, function() systeme.bureau.ouvrir(a[1]) end)
      s:texte(x + math.max(0, (w - #n) // 2), y + (ui.riche and 2 or 0), n, choisi and "encre" or "texte", choisi and "actif" or nil)
    end
  end,
}
