return {
  nom = "Horloge", description = "heure et durée", tailles = { "petit" },
  lire = function() return { systeme.heure(), systeme.duree(computer.millis() // 60000 * 60) } end,
  dessiner = function(ui, d)
    ui.valeur(d[1])
    ui.texte(systeme.L("allumé depuis %s", d[2]), "doux")
  end,
}
