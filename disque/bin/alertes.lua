local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s)
  if #systeme.alertes.liste == 0 then s.ecrire(L("Aucune alerte")) end
  for _, x in ipairs(systeme.alertes.liste) do s.ecrire(x.heure .. " ! " .. (x.zone and x.zone .. " : " or "") .. x.texte, "alerte") end
end
