return {
  nom = "Planification", description = "objectifs de production", tailles = { "moyen", "large", "petit" },
  lire = function()
    local e = systeme.plan.etat()
    local r = { tenus = e.tenus, total = #e.liste, absents = #e.absents, l = {} }
    for i, x in ipairs(e.liste) do r.l[i] = { x.nom, systeme.nombre(x.net) .. " / " .. systeme.nombre(x.n), x.etat ~= "tenu", x.net / x.n * 100 // 1 / 100 } end
    table.sort(r.l, function(a, b) if a[3] ~= b[3] then return a[3] end return a[1] < b[1] end)
    return r
  end,
  dessiner = function(ui, d)
    local L = systeme.L
    if d.total == 0 then
      ui.texte(L("Aucun objectif"), "doux")
      ui.bouton(L("Planifier"), function() systeme.bureau.ouvrir("planification") end, true)
      return
    end
    if d.tenus < d.total then ui.alerte() end
    if d.absents > 0 then ui.texte("! " .. L("Total incomplet"), "alerte") end
    ui.texte(L("Objectifs tenus : %d sur %d", d.tenus, d.total), "doux")
    local barres = ui.reste() >= #d.l * 2
    for i, x in ipairs(d.l) do
      if ui.reste() < 1 then break end
      if ui.reste() == 1 and i < #d.l then ui.texte(L("et %d autres", #d.l - i + 1), "doux") break end
      ui.ligne(x[1], x[2], x[3])
      if barres then ui.barre(x[4], x[3] and "alerte" or "actif") end
    end
  end,
}
