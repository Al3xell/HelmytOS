local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local q = (a[1] or ""):lower()
  for _, m in ipairs(systeme.usine.vue("local").machines()) do
    if q == "" or m.nom:lower():find(q, 1, true) or (m.groupe or ""):lower():find(q, 1, true) then
      local mal = m.etat == "arretee" or m.etat == "ralentie"
      s.ecrire((mal and "! " or "  ") .. U.remplir(m.nom, 24) .. " " .. U.remplir(L(systeme.etats[m.etat]), 11) .. U.remplir(U.pct(m.prod), 7, true) .. "  " .. (m.recette or ""), mal and "alerte" or nil)
    end
  end
end
