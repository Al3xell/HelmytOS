return {
  nom = "Production", description = "objets par minute", tailles = { "moyen", "large", "petit" },
  reglages = { { id = "ordinateur", nom = "Ordinateur", type = "ordinateur", defaut = "local" } },
  lire = function(usine)
    local r = {}
    for i, p in ipairs(usine.production()) do r[i] = { p.nom, p.parmin // 0.1 / 10, p.alerte or false } end
    table.sort(r, function(a, b) if a[3] ~= b[3] then return a[3] end return a[2] > b[2] end)
    return r
  end,
  dessiner = function(ui, l)
    if #l == 0 then ui.texte(systeme.L("Aucune production sur ce réseau"), "doux") return end
    local pas = ui.reste() >= #l * 2 and 2 or 1
    for i, p in ipairs(l) do
      if ui.reste() < 1 then break end
      if ui.reste() == 1 and i < #l then ui.texte(systeme.L("et %d autres", #l - i + 1), "doux") break end
      ui.ligne(p[1], systeme.nombre(p[2]) .. " / min", p[3])
      if pas == 2 and i < #l then ui.trait() end
    end
  end,
}
