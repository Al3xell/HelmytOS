local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s)
  s.ecrire(U.remplir(systeme.reglages.nom, 24) .. L("cet ordinateur"))
  for _, r in ipairs(systeme.reseau.releves()) do s.ecrire(U.remplir(r.nom, 24) .. (r.muet and L("muet, %s", r.heure or "-") or L("associé")), r.muet and "alerte" or nil) end
end
