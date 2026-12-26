-- Exemple de widget : à copier dans /home/widgets/rotors.lua
return {
  nom = "Rotors",
  tailles = { "petit" },
  reglages = { { id = "objectif", nom = "Objectif", type = "nombre", defaut = 100 } },
  lire = function(usine, r)
    return { n = usine.stock("Rotor") }
  end,
  dessiner = function(ui, d, r)
    if d.n < r.objectif then ui.alerte() end
    ui.valeur(d.n)
    ui.barre(d.n / r.objectif)
    ui.texte("sur " .. r.objectif)
  end,
}
