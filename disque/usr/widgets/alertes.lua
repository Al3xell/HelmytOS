return {
  nom = "Alertes", description = "problèmes de toutes les zones", tailles = { "moyen", "large", "petit" },
  lire = function()
    local r = {}
    for i, a in ipairs(systeme.alertes.liste) do
      if i > 6 then break end
      r[i] = { h = a.heure, z = a.zone, t = a.texte, m = a.machine and not a.noeud and a.machine or nil }
    end
    return { n = #systeme.alertes.liste, l = r }
  end,
  dessiner = function(ui, d)
    if d.n == 0 then ui.valeur(systeme.L("Tout va bien")); ui.texte(systeme.L("Aucune alerte"), "doux"); return end
    ui.alerte()
    for i, a in ipairs(d.l) do
      if ui.reste() < 2 then break end
      ui.texte(a.h .. " ! " .. (a.z or systeme.reglages.nom), "alerte")
      ui.texte(a.t)
      if i == 1 and a.m and ui.reste() >= 3 then
        ui.bouton(systeme.L("Régler"), function() systeme.bureau.ouvrir("usine", { machine = a.m }) end, true)
      end
    end
  end,
}
