return {
  nom = "Réseau", description = "ordinateurs associés", tailles = { "moyen", "petit" },
  lire = function()
    local r = { { systeme.reglages.nom, (systeme.usine.vue("local").productivite()) // 0.01 / 100 } }
    for _, x in ipairs(systeme.reseau.releves()) do
      r[#r + 1] = { x.nom, (systeme.usine.vue(x.id).productivite()) // 0.01 / 100, x.muet, x.heure or "-" }
    end
    return { l = r, carte = systeme.reseau.carte ~= nil }
  end,
  dessiner = function(ui, d)
    for i, x in ipairs(d.l) do
      if ui.reste() < 1 then break end
      ui.ligne(x[1], x[3] and systeme.L("muet, %s", x[4]) or systeme.pct(x[2]), x[3])
      if i == 1 and ui.reste() > 1 then ui.texte(systeme.L("cet ordinateur"), "doux") end
    end
    if #d.l == 1 and ui.reste() >= 3 then
      ui.espace()
      ui.texte(d.carte and systeme.L("Aucun ordinateur associé") or systeme.L("Pas de Network Card"), "doux")
    end
  end,
}
