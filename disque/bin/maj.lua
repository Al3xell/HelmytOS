local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local M = require("maj")
  if a[1] == "retour" then C.ok(M.retour()); return end
  local v = C.ok(M.preparer(function(t) s.ecrire(t) end))
  if v == "a jour" then s.ecrire(L("Déjà à jour")) return end
  s.ecrire(L("Version %s prête, redémarrage", v), "actif")
  systeme.noyau.dormir(1)
  C.ok(M.basculer())
end
