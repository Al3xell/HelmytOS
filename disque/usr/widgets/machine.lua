return {
  nom = "Machine", description = "état et mise en veille", tailles = { "petit", "moyen" },
  reglages = { { id = "machine", nom = "Machine", type = "machine" } },
  lire = function(usine, r)
    local m = r.machine and usine.machine(r.machine)
    return m and { id = m.id, nom = m.nom, etat = m.etat, p = m.prod // 0.01 / 100, r = m.recette, c = m.cause, q = m.manque } or false
  end,
  dessiner = function(ui, m, r)
    local L = systeme.L
    if not r.machine then ui.texte(L("Choisissez une machine dans Personnaliser"), "doux") return end
    if not m then ui.alerte(L("machine introuvable")) return end
    ui.titre(m.nom)
    if m.etat == "arretee" or m.etat == "ralentie" then ui.alerte() end
    ui.ligne(m.r or L("Aucune recette"), systeme.pct(m.p))
    if m.c then ui.texte("! " .. L(m.c) .. (m.q and " : " .. m.q or ""), "alerte") else ui.texte(L(systeme.etats[m.etat]), "doux") end
    local veille = m.etat == "veille"
    if ui.reste() >= 1 then
      ui.bouton(veille and L("Remettre en marche") or L("Mettre en veille"), function() systeme.usine.ordre(m.id, "veille", not veille) end)
    end
  end,
}
