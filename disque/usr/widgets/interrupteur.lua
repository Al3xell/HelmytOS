return {
  nom = "Interrupteur", description = "allumer, couper", tailles = { "petit" },
  reglages = { { id = "interrupteur", nom = "Interrupteur", type = "interrupteur" } },
  lire = function(usine, r)
    for _, i in ipairs(usine.interrupteurs()) do if i.id == r.interrupteur then return i end end
    return false
  end,
  dessiner = function(ui, i, r)
    local L = systeme.L
    if not r.interrupteur then ui.texte(L("Choisissez un interrupteur dans Personnaliser"), "doux") return end
    if not i then ui.alerte(L("interrupteur introuvable")) return end
    ui.titre(i.nom)
    ui.valeur(i.allume and L("Allumé") or L("Coupé"), nil, i.allume and "actif" or "doux")
    ui.bouton(i.allume and L("Couper le courant") or L("Rétablir le courant"), function()
      systeme.basculer(i)
    end)
  end,
}
