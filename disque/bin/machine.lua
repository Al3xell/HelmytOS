local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  for _, m in ipairs(C.machine(s, C.exiger(a[1], "machine nom"))) do
    s.ecrire(m.nom, "actif")
    local function l(k, v) if v then s.ecrire("  " .. U.remplir(L(k), 14) .. v) end end
    l("état", L(systeme.etats[m.etat]))
    l("cause", m.cause and L(m.cause) .. (m.manque and " " .. m.manque or ""))
    l("groupe", m.groupe)
    l("recette", m.recette)
    l("productivité", U.pct(m.prod))
    l("cadence", U.pct(m.cadence))
    l("produit", m.parmin and U.nombre(m.parmin) .. " / min")
  end
end
