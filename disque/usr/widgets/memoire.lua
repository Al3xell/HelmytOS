return {
  nom = "Mémoire", description = "mémoire de l'ordinateur", tailles = { "petit" },
  lire = function()
    local u, c = computer.getMemory()
    local n = 0
    for _ in pairs(systeme.noyau.liste) do n = n + 1 end
    return { p = u / c // 0.01 / 100, n = n }
  end,
  dessiner = function(ui, d)
    if d.p > 0.85 then ui.alerte() end
    ui.valeur(systeme.pct(d.p))
    ui.barre(d.p, d.p > 0.85 and "alerte" or "actif")
    ui.texte(systeme.L("%d processus", d.n), "doux")
  end,
}
