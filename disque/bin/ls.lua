local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local p = C.chemin(s, a[1])
  if not F.dossier(p) then error(L("Dossier introuvable : %s", p), 0) end
  for _, f in ipairs(C.ok(F.liste(p))) do s.ecrire(f.nom .. (f.dossier and "/" or ""), f.dossier and "actif" or nil) end
end
