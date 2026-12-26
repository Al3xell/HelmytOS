local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s)
  for i, c in ipairs(systeme.usine.vue("local").circuits()) do
    s.ecrire(("%s : %s / %s MW%s"):format(L("Circuit %d", i), U.nombre(c.conso), U.nombre(c.capacite), c.fusible and " ! " .. L("Fusible sauté") or ""), c.fusible and "alerte" or nil)
  end
end
