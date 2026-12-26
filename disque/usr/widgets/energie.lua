return {
  nom = "Énergie", description = "consommation et capacité", tailles = { "petit", "moyen" },
  reglages = { { id = "ordinateur", nom = "Ordinateur", type = "ordinateur", defaut = "local" } },
  lire = function(usine)
    local e = usine.energie()
    return { c = e.conso // 1, m = e.capacite // 1, p = e.part // 0.01 / 100, f = e.fusible, n = e.circuits, b = e.batterie_max > 0 and e.batterie / e.batterie_max // 0.01 / 100 or false }
  end,
  dessiner = function(ui, d)
    if d.n == 0 then ui.texte(systeme.L("Aucun circuit relié"), "doux") return end
    if d.f then ui.alerte(systeme.L("Fusible sauté")) elseif d.p > 0.95 then ui.alerte() end
    ui.valeur(d.c, "MW")
    ui.barre(d.p, d.p > 0.95 and "alerte" or "actif")
    ui.ligne(systeme.L("sur %s", systeme.nombre(d.m) .. " MW"), systeme.pct(d.p))
    if d.b and ui.reste() > 0 then ui.ligne(systeme.L("batteries"), systeme.pct(d.b)) end
  end,
}
