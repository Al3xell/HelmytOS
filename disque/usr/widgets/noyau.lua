return {
  nom = "Noyau", description = "productivité, énergie, mémoire", tailles = { "noyau" },
  reglages = { { id = "ordinateur", nom = "Ordinateur", type = "ordinateur", defaut = "local" } },
  lire = function(usine)
    local p, n = usine.productivite()
    local e = usine.energie()
    local u, c = computer.getMemory()
    local t = { marche = 0, ralentie = 0, arretee = 0, veille = 0 }
    for _, m in ipairs(usine.machines()) do t[m.etat] = (t[m.etat] or 0) + 1 end
    return { c = t, p = p // 0.01 / 100, n = n, e = e.part // 0.01 / 100, conso = e.conso // 1, cap = e.capacite // 1, m = u / c // 0.01 / 100, poste = systeme.reglages.nom }
  end,
  dessiner = function(ui, d)
    ui.titre(systeme.L("accueil : %s", d.poste))
    ui.anneau({
      { nom = systeme.L("productivité"), v = d.p, c = "actif" },
      { nom = systeme.L("énergie"), v = d.e, c = "actif2" },
      { nom = systeme.L("mémoire"), v = d.m, c = "actif3" },
    }, systeme.pct(d.p), systeme.L("productivité"), ui.riche and math.max(4, ui.reste() - 5) or 6)
    local s, w, y = ui.surface, ui.largeur // 3, ui.y
    local h = 1
    for i, c in ipairs({
      { systeme.L("productivité"), systeme.pct(d.p), systeme.L("%d machines", d.n) },
      { systeme.L("énergie"), systeme.nombre(d.conso) .. " MW", systeme.L("sur %s", systeme.nombre(d.cap)) },
      { systeme.L("mémoire"), systeme.pct(d.m), "" } }) do
      local x = (i - 1) * w
      s:texte(x, y, c[1], "doux")
      h = s:gros(x, y + 1, c[2], ({ "actif", "actif2", "actif3" })[i])
      s:texte(x, y + 1 + h, c[3])
    end
    ui.y = y + 2 + h
    if ui.reste() >= 6 then
      ui.espace()
      ui.trait()
      for _, e in ipairs({ "marche", "ralentie", "arretee", "veille" }) do
        ui.ligne(systeme.L(systeme.etats[e]), d.c[e], d.c[e] > 0 and (e == "ralentie" or e == "arretee"))
      end
    end
  end,
}
